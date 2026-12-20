
import 'package:flutter/material.dart';
import 'package:pill_reminder/core/state/app_store.dart';
import 'package:pill_reminder/core/theme/index.dart';
import 'package:pill_reminder/core/widgets/index.dart';

import '../../domain/bmi_calculator.dart';

class HealthScreen extends StatelessWidget {
  const HealthScreen({super.key});

  Future<void> _editMetrics(
      BuildContext context,
      AppStore store, {
        bool editHeight = true,
        bool editWeight = true,
      }) async {
    final weight = TextEditingController(
      text: store.healthProfileCompleted
          ? store.weightKg.toStringAsFixed(1)
          : '',
    );

    final height = TextEditingController(
      text: store.healthProfileCompleted
          ? store.heightCm.toStringAsFixed(0)
          : '',
    );

    final target = TextEditingController(
      text: store.targetWeightKg?.toStringAsFixed(1) ?? '',
    );

    try {
      final saved = await AppDialog.show<bool>(
        context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: AppText.title(
            !store.healthProfileCompleted
                ? 'Add your measurements'
                : 'Update measurements',
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (editWeight) ...[
                  AppTextField.number(
                    controller: weight,
                    label: 'Current weight',
                    suffixText: 'kg',
                    fillColor: AppColors.canvas,
                    radius: 14,
                  ),
                  const AppGap.md(),
                ],
                if (editHeight) ...[
                  AppTextField.number(
                    controller: height,
                    label: 'Height',
                    suffixText: 'cm',
                    fillColor: AppColors.canvas,
                    radius: 14,
                  ),
                  const AppGap.md(),
                ],
                if (editWeight)
                  AppTextField.number(
                    controller: target,
                    label: 'Target weight (optional)',
                    suffixText: 'kg',
                    fillColor: AppColors.canvas,
                    radius: 14,
                  ),
              ],
            ),
          ),
          actions: [
            AppButton.secondary(
              'Cancel',
              onPressed: () => Navigator.pop(dialogContext, false),
            ),
            AppButton.primary(
              'Save',
              expand: false,
              height: 42,
              onPressed: () {
                final w = editWeight
                    ? double.tryParse(weight.text.trim())
                    : store.weightKg;

                final h = editHeight
                    ? double.tryParse(height.text.trim())
                    : store.heightCm;

                final t = double.tryParse(target.text.trim());

                if ((editWeight &&
                    (w == null || w < 25 || w > 300)) ||
                    (editHeight &&
                        (h == null || h < 90 || h > 250)) ||
                    (editWeight &&
                        target.text.trim().isNotEmpty &&
                        (t == null || t < 25 || t > 300))) {
                  AppToast.show(
                    context,
                    'Please enter valid measurements.',
                  );
                  return;
                }

                Navigator.pop(dialogContext, true);
              },
            ),
          ],
        ),
      );

      if (saved != true) return;

      final w = editWeight
          ? double.parse(weight.text.trim())
          : store.weightKg;

      final h = editHeight
          ? double.parse(height.text.trim())
          : store.heightCm;

      final t = double.tryParse(target.text.trim());

      await store.updateHealthProfile(
        newWeightKg: editWeight ? w : null,
        newHeightCm: editHeight ? h : null,
        newTargetWeightKg: editWeight ? t : null,
        clearTargetWeight:
        editWeight && target.text.trim().isEmpty,
        recordWeightEntry: editWeight,
      );

      if (context.mounted) {
        AppToast.show(context, 'Measurements updated.');
      }
    } finally {
      weight.dispose();
      height.dispose();
      target.dispose();
    }
  }

  Future<void> _logWeight(
      BuildContext context,
      AppStore store,
      ) async {
    final controller = TextEditingController(
      text: store.healthProfileCompleted
          ? store.weightKg.toStringAsFixed(1)
          : '',
    );

    try {
      final saved = await AppDialog.show<bool>(
        context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: AppText.title('Log your weight'),
          content: AppTextField.number(
            controller: controller,
            label: 'Current weight',
            suffixText: 'kg',
            fillColor: AppColors.canvas,
            radius: 14,
          ),
          actions: [
            AppButton.secondary(
              'Cancel',
              onPressed: () => Navigator.pop(dialogContext, false),
            ),
            AppButton.primary(
              'Save weight',
              expand: false,
              height: 42,
              onPressed: () {
                final value =
                double.tryParse(controller.text.trim());

                if (value == null || value < 25 || value > 300) {
                  AppToast.show(
                    context,
                    'Enter a weight between 25 and 300 kg.',
                  );
                  return;
                }

                Navigator.pop(dialogContext, true);
              },
            ),
          ],
        ),
      );

      if (saved != true) return;

      await store.updateHealthProfile(
        newWeightKg: double.parse(controller.text.trim()),
        recordWeightEntry: true,
      );

      if (context.mounted) {
        AppToast.show(context, 'Weight logged successfully.');
      }
    } finally {
      controller.dispose();
    }
  }

  Future<void> _syncWater(
      BuildContext context,
      AppStore store,
      int amount,
      ) async {
    await store.configureWater(
      goalMilliliters: amount,
      goal: (amount / store.glassMl).round().clamp(1, 30),
    );

    if (context.mounted) {
      AppToast.show(context, 'Water goal updated.');
    }
  }

  Widget _addMeasurementCard(
      BuildContext context,
      AppStore store,
      ) {
    final hasHeight = store.healthProfileCompleted;
    final hasWeight = store.healthProfileCompleted;

    return AppCard.luxe(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppIcon.box(
            Icons.monitor_heart_rounded,
            color: AppColors.waterDeep,
            background: AppColors.ice,
          ),
          const AppGap.md(),
          AppText.cardTitle('Let’s set up your health profile'),
          const AppGap.xs(),
          AppText.bodySmall.muted(
            'Add your height and current weight to calculate '
                'your BMI and get a personalized water recommendation.',
          ),
          const AppGap.lg(),
          Row(
            children: [
              Expanded(
                child: AppButton.primary(
                  'Add height',
                  onPressed: () => _editMetrics(
                    context,
                    store,
                    editHeight: true,
                    editWeight: false,
                  ),
                ),
              ),
            ],
          ),
          const AppGap.sm(),
          AppButton.secondary(
            'Add weight',
            onPressed: () => _editMetrics(
              context,
              store,
              editHeight: false,
              editWeight: true,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;

    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final completed = store.healthProfileCompleted;

        final metrics = completed
            ? BmiCalculator.compute(
          weightKg: store.weightKg,
          heightCm: store.heightCm,
          age: store.age,
          gender: store.gender,
          activityLevel: store.activityLevel,
        )
            : null;

        final history =
        store.weightHistory.reversed.take(5).toList();

        final target = store.targetWeightKg;
        final water = metrics?.recommendedWaterMl;

        return ListView(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 126),
          children: [
            Padding(
              padding: const EdgeInsets.only(right: 54),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText.display('Your Health.'),
                  const AppGap.xs(),
                  AppText.bodySmall.muted(
                    'A simple overview of your body metrics.',
                  ),
                ],
              ),
            ),
            const AppGap.xl(),

            if (!completed) ...[
              _addMeasurementCard(context, store),
              const AppGap.lg(),
              AppCard.luxe(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText.cardTitle('Your health information'),
                    const AppGap.sm(),
                    AppText.bodySmall.muted(
                      'Your measurements are not set yet. '
                          'Add your height and weight to get started.',
                    ),
                  ],
                ),
              ),
            ] else ...[
              // BMI overview
              AppCard.luxe(
                gradient: AppGradients.insightsHero,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment:
                      MainAxisAlignment.spaceBetween,
                      children: [
                        AppText.label.water.heavy('YOUR BMI'),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: metrics!.zoneColor.withValues(
                              alpha: 0.25,
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: AppText.caption.white.bold(
                            metrics.zoneLabel,
                          ),
                        ),
                      ],
                    ),
                    const AppGap.md(),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        AppText.display.white(
                          metrics.bmi.toStringAsFixed(1),
                          size: 42,
                        ),
                        const AppGap.horizontal(10),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: AppText.caption.white70('BMI'),
                        ),
                      ],
                    ),
                    const AppGap.sm(),
                    AppText.caption.white70(
                      '${store.weightKg.toStringAsFixed(1)} kg  ·  '
                          '${store.heightCm.toStringAsFixed(0)} cm',
                    ),
                    const AppGap.md(),
                    const AppDivider.soft(),
                    Row(
                      children: [
                        Expanded(
                          child: AppText.caption.white70(
                            'Healthy weight: '
                                '${metrics.minHealthyKg.toStringAsFixed(1)}–'
                                '${metrics.maxHealthyKg.toStringAsFixed(1)} kg',
                          ),
                        ),
                        GestureDetector(
                          onTap: () => _editMetrics(context, store),
                          child: AppText.caption.white.bold('Edit →'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const AppGap.lg(),

              // Body measurements
              AppCard.luxe(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText.cardTitle('Body measurements'),
                    const AppGap.md(),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,
                            children: [
                              AppText.caption.muted('Height'),
                              const AppGap.xs(),
                              AppText.title.bold(
                                '${store.heightCm.toStringAsFixed(0)} cm',
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,
                            children: [
                              AppText.caption.muted('Weight'),
                              const AppGap.xs(),
                              AppText.title.bold(
                                '${store.weightKg.toStringAsFixed(1)} kg',
                              ),
                            ],
                          ),
                        ),
                        GestureDetector(
                          onTap: () => _editMetrics(context, store),
                          child: AppText.caption.water.bold('Edit'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const AppGap.lg(),

              // Water goal
              AppCard.luxe(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        AppIcon.box(
                          Icons.water_drop_rounded,
                          color: AppColors.waterDeep,
                          background: AppColors.ice,
                        ),
                        const AppGap.horizontal(12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,
                            children: [
                              AppText.cardTitle('Daily water goal'),
                              AppText.caption(
                                '$water ml recommended',
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: store.autoWaterFromWeight,
                          activeColor: AppColors.waterDeep,
                          onChanged: (value) =>
                              store.updateHealthProfile(
                                newAutoWaterFromWeight: value,
                              ),
                        ),
                      ],
                    ),
                    if (store.autoWaterFromWeight) ...[
                      const AppGap.sm(),
                      AppText.caption.muted(
                        'Your water goal adjusts automatically with your weight.',
                      ),
                    ] else if (store.targetMl != water) ...[
                      const AppGap.md(),
                      AppButton.secondary(
                        'Sync water goal',
                        onPressed: () => _syncWater(
                          context,
                          store,
                          water!,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],

            const AppGap.xl(),

            // Weight tracking
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const AppSectionHeader('Weight tracking'),
                GestureDetector(
                  onTap: () => completed
                      ? _logWeight(context, store)
                      : _editMetrics(
                    context,
                    store,
                    editHeight: false,
                    editWeight: true,
                  ),
                  child: AppText.caption.water.bold('+ Log weight'),
                ),
              ],
            ),
            const AppGap.sm(),

            AppCard.luxe(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (completed) ...[
                    Row(
                      mainAxisAlignment:
                      MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment:
                          CrossAxisAlignment.start,
                          children: [
                            AppText.caption('Current weight'),
                            const AppGap.xs(),
                            AppText.title.bold(
                              '${store.weightKg.toStringAsFixed(1)} kg',
                            ),
                          ],
                        ),
                        if (target != null)
                          Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.end,
                            children: [
                              AppText.caption('Your goal'),
                              const AppGap.xs(),
                              AppText.title.bold(
                                '${target.toStringAsFixed(1)} kg',
                              ),
                            ],
                          ),
                      ],
                    ),
                    if (target != null) ...[
                      const AppGap.md(),
                      AppText.caption.muted(
                        (store.weightKg - target).abs() < 0.05
                            ? 'You reached your target weight.'
                            : '${(store.weightKg - target).abs().toStringAsFixed(1)} kg '
                            '${store.weightKg > target ? 'to lose' : 'to gain'}',
                      ),
                    ],
                  ] else
                    AppText.caption.muted(
                      'Add your first weight measurement to start tracking.',
                    ),

                  const AppDivider.soft(),

                  if (history.isEmpty)
                    AppText.caption.muted(
                      'Your weight history will appear here after your first check-in.',
                    )
                  else
                    for (final entry in history)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 6,
                        ),
                        child: Row(
                          mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                          children: [
                            AppText.bodySmall(
                              entry['date'].toString(),
                            ),
                            AppText.bodySmall.bold(
                              '${entry['weightKg']} kg',
                            ),
                          ],
                        ),
                      ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
