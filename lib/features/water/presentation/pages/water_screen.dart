import 'package:flutter/material.dart';
import 'package:pill_reminder/core/formatters/water_format.dart';
import 'package:pill_reminder/core/notifications/index.dart';
import 'package:pill_reminder/core/state/app_store.dart';
import 'package:pill_reminder/core/theme/index.dart';
import 'package:pill_reminder/core/utils/date_keys.dart';
import 'package:pill_reminder/core/widgets/index.dart';

import '../../domain/water_tracker.dart';
import '../widgets/water_settings_dialog.dart';

class WaterScreen extends StatefulWidget {
  const WaterScreen({super.key});

  @override
  State<WaterScreen> createState() => _WaterScreenState();
}

class _WaterScreenState extends State<WaterScreen> {
  final _tracker = WaterTracker.instance;
  final _store = AppStore.instance;
  int _serving = 2; // Glass mode stores half-glass units; ml mode stores ml.

  int _normalizedServing() {
    if (_tracker.unit == WaterUnit.glasses) {
      return const [1, 2, 3, 4].contains(_serving) ? _serving : 2;
    }
    return const [150, 250, 350, 500].contains(_serving) ? _serving : 250;
  }

  Future<void> _showWaterSettings() async {
    final saved = await AppDialog.show<bool>(
      context,
      barrierDismissible: false,
      builder: (_) => WaterSettingsDialog(tracker: _tracker),
    );
    // Notify only after the dialog route and its controllers are disposed.
    if (saved == true && mounted) {
      _store.notifyUpdated();
    }
  }

  Future<void> _confirmUndo() async {
    final entries = _tracker.entries;
    if (entries.isEmpty) return;
    final amount = _tracker.entryMl(entries.first);
    final confirmed = await AppDialog.confirm(
      context,
      title: 'Undo last water intake?',
      message: 'Remove the most recent intake ($amount ml) from today?',
      cancel: 'Keep it',
      confirm: 'Undo intake',
    );
    if (confirmed) await _tracker.undoLastWater();
  }

  Future<void> _confirmReset() async {
    if (_tracker.entries.isEmpty && _tracker.amountMl == 0) return;
    final confirmed = await AppDialog.confirm(
      context,
      title: 'Reset today’s water?',
      message:
          'This will clear today’s total and all water entries. This action cannot be undone.',
      confirm: 'Reset today',
    );
    if (confirmed) await _tracker.resetToday();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _store,
        builder: (context, _) {
          final isGlasses = _tracker.unit == WaterUnit.glasses;
          final serving = _normalizedServing();
          final progress = _tracker.progress;
          final entries = _tracker.entries;
          final options =
              isGlasses ? const [1, 2, 3, 4] : const [150, 250, 350, 500];

          return AppPadding.screen(
            child: ListView(
              children: [
                AppPageHeader(
                  title: 'The art of\nstaying hydrated.',
                  subtitle: 'A mindful moment, one sip at a time.',
                  onAction: _showWaterSettings,
                ),
                const AppGap.xxl(),
                if (_store.preferences['waterReminders'] ?? true)
                  ValueListenableBuilder<AndroidReliabilityStatus>(
                    valueListenable:
                        AndroidReliabilityService.instance.statusNotifier,
                    builder: (_, status, __) {
                      if (!status.hasIssuesFor(PermissionScope.water)) {
                        return const SizedBox.shrink();
                      }
                      return const Padding(
                        padding: EdgeInsets.only(bottom: 18),
                        child: PermissionDangerZone(
                          scope: PermissionScope.water,
                          compact: true,
                        ),
                      );
                    },
                  ),
                AppCard.luxe(
                  gradient: AppGradients.waterHero,
                  child: Column(
                    children: [
                      AppText.label.mauve
                          .heavy('TODAY’S FLOW', letterSpacing: 2),
                      const AppGap.vertical(17),
                      AnimatedOrb(size: 205, progress: progress),
                      const AppGap.vertical(15),
                      AppText.display.ink(_tracker.consumedText),
                      AppText.helper.muted('of ${_tracker.goalText} intention'),
                      const AppGap.vertical(17),
                      Row(
                        children: [
                          Expanded(
                            child: AppProgress.linear(
                              value: progress,
                              height: 6,
                              borderRadius: 12,
                              backgroundColor: AppColors.white70,
                              color: AppColors.mauve,
                            ),
                          ),
                          const AppGap.horizontal(10),
                          AppText.label.primary
                              .heavy('${(progress * 100).round()}%'),
                        ],
                      ),
                      const AppGap.vertical(10),
                      AppText.helper.muted(
                        '${_tracker.remainingText} to go — you’re doing beautifully.',
                      ),
                    ],
                  ),
                ),
                const AppGap.vertical(18),
                AppCard.luxe(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppText.cardTitle('Water counting', size: 12),
                            const AppGap.xs(),
                            AppText.helper.muted(
                              'Choose how you track your hydration',
                            ),
                          ],
                        ),
                      ),
                      AppButton.secondary(
                        isGlasses ? 'Glasses' : 'Milliliters',
                        foregroundColor: AppColors.mauve,
                        onPressed: _showWaterSettings,
                      ),
                      AppButton.icon(
                        Icons.tune_rounded,
                        color: AppColors.mauve,
                        size: 22,
                        onPressed: _showWaterSettings,
                      ),
                    ],
                  ),
                ),
                const AppGap.vertical(25),
                AppSectionHeader(
                  isGlasses ? 'Choose your glass' : 'Choose your pour',
                ),
                AppCard.luxe(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText.label.muted(
                        isGlasses
                            ? '${_tracker.glassSizeText}  ·  Daily goal: ${_tracker.dailyGoalMl} ml'
                            : 'Daily goal: ${_tracker.dailyGoalMl} ml',
                      ),
                      const AppGap.md(),
                      Wrap(
                        spacing: 9,
                        runSpacing: 9,
                        children: options.map((v) {
                          return AppChip(
                            label: isGlasses
                                ? WaterFormat.glasses(v / 2)
                                : '$v ml',
                            selected: serving == v,
                            onSelected: (_) => setState(() => _serving = v),
                            selectedColor: AppColors.lilac,
                            backgroundColor: AppColors.canvas,
                            selectedBorderColor: AppColors.mauve,
                            selectedTextColor: AppColors.primary,
                            textColor: AppColors.muted,
                            fontSize: 11,
                            unselectedWeight: FontWeight.w800,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                          );
                        }).toList(),
                      ),
                      const AppGap.vertical(17),
                      AppButton.primary(
                        isGlasses
                            ? 'Add ${WaterFormat.glasses(serving / 2)}'
                            : 'Add $serving ml to today',
                        gradient: AppGradients.waterAction,
                        radius: 17,
                        fontSize: 12,
                        onPressed: () {
                          if (isGlasses) {
                            _tracker.addGlasses(serving / 2);
                          } else {
                            _tracker.addMilliliters(serving);
                          }
                        },
                      ),
                    ],
                  ),
                ),
                const AppGap.vertical(25),
                Row(
                  children: [
                    const Expanded(child: AppSectionHeader('Your sips today')),
                    AppButton.secondary(
                      'Undo last',
                      icon: Icons.undo_rounded,
                      iconSize: 16,
                      onPressed: entries.isEmpty ? null : _confirmUndo,
                    ),
                    PopupMenuButton<String>(
                      tooltip: 'More water actions',
                      onSelected: (value) {
                        if (value == 'reset') _confirmReset();
                      },
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: 'reset',
                          child: Row(
                            children: [
                              const Icon(Icons.restart_alt_rounded, size: 18),
                              const AppGap.horizontal(9),
                              AppText.body('Reset today'),
                            ],
                          ),
                        ),
                      ],
                      icon: const Icon(
                        Icons.more_horiz_rounded,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
                AppCard.luxe(
                  child: entries.isEmpty
                      ? const AppEmptyState(
                          icon: Icons.water_drop_outlined,
                          title: 'No water logged yet',
                          message:
                              'Your water entries will appear here as you add them.',
                        )
                      : Column(
                          children: [
                            for (var i = 0; i < entries.length; i++) ...[
                              if (i > 0) const AppDivider(height: 20),
                              _SipRow(
                                time: formatEntryTime(
                                    context, entries[i]['time']),
                                value: _tracker.entryGlasses(entries[i]) != null
                                    ? '${WaterFormat.glasses(_tracker.entryGlasses(entries[i])!)} · ${_tracker.entryMl(entries[i])} ml'
                                    : '${_tracker.entryMl(entries[i])} ml',
                              ),
                            ],
                          ],
                        ),
                ),
              ],
            ),
          );
        },
      );
}

class _SipRow extends StatelessWidget {
  const _SipRow({required this.time, required this.value});
  final String time;
  final String value;

  @override
  Widget build(BuildContext context) => AppTile(
        padding: EdgeInsets.zero,
        title: 'Water intake',
        titleSize: 11,
        subtitle: time,
        subtitleSize: 11,
        leading: AppIcon.box(
          Icons.water_drop_rounded,
          boxSize: 38,
          size: 18,
          color: AppColors.mauve,
          background: AppColors.lilac,
          radius: 13,
        ),
        trailing: AppText.label.primary.heavy(value),
      );
}
