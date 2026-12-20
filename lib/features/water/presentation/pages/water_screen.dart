import 'package:flutter/material.dart';
import 'package:pill_reminder/core/l10n/app_strings.dart';
import 'package:pill_reminder/core/theme/app_gradients.dart';
import 'package:pill_reminder/core/theme/app_colors.dart';

import 'package:pill_reminder/core/water_tracker.dart';
import 'package:pill_reminder/core/state/app_store.dart';
import 'package:pill_reminder/core/widgets/luxe_card.dart';
import 'package:pill_reminder/core/widgets/animated_orb.dart';
import 'package:pill_reminder/core/widgets/section_title.dart';

import 'package:pill_reminder/core/widgets/app_text.dart';

class WaterScreen extends StatefulWidget {
  const WaterScreen({super.key});

  @override
  State<WaterScreen> createState() => _WaterScreenState();
}

class _WaterScreenState extends State<WaterScreen> {
  final waterTracker = WaterTracker.instance;
  final store = AppStore.instance;

  int serving = 2; // Glass mode uses half-glass units; ml mode stores ml.

  String _formatGlassAmount(double value) {
    return waterTracker.formatGlasses(value);
  }

  String _glassLabel(double value) {
    final formatted = _formatGlassAmount(value);
    return '$formatted ${value == 1 ? 'glass' : 'glasses'}';
  }

  @override
  void initState() {
    super.initState();
    store.addListener(_onWaterChanged);
  }

  void _onWaterChanged() {
    if (!mounted) return;
    setState(() {
      if (waterTracker.unit == WaterUnit.glasses) {
        if (![1, 2, 3, 4].contains(serving)) serving = 2;
      } else if (![150, 250, 350, 500].contains(serving)) {
        serving = 250;
      }
    });
  }

  @override
  void dispose() {
    store.removeListener(_onWaterChanged);
    super.dispose();
  }

  Future<void> _showWaterSettings() async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _WaterSettingsDialog(tracker: waterTracker),
    );

    // The dialog route (and its TextFields/controllers) is fully removed
    // before notifying the rest of the app.
    if (saved == true && mounted) {
      // AppStore notifies listeners after settings are persisted.
    }
  }

  Future<void> _confirmUndo() async {
    final entries = waterTracker.entries;
    if (entries.isEmpty) return;
    final last = entries.first;
    final amount = waterTracker.entryMl(last);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const AppText('Undo last water intake?'),
        content:
            AppText('Remove the most recent intake ($amount ml) from today?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const AppText('Keep it'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            child: const AppText('Undo intake'),
          ),
        ],
      ),
    );
    if (confirmed == true) await waterTracker.undoLastWater();
  }

  Future<void> _confirmReset() async {
    if (waterTracker.entries.isEmpty && waterTracker.amountMl == 0) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const AppText('Reset today’s water?'),
        content: const AppText(
          'This will clear today’s total and all water entries. This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const AppText(AppStrings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            child: const AppText('Reset today'),
          ),
        ],
      ),
    );
    if (confirmed == true) await waterTracker.resetToday();
  }

  String _entryTime(dynamic raw) {
    final date = DateTime.tryParse(raw?.toString() ?? '');
    if (date == null) return 'Time unavailable';
    return TimeOfDay.fromDateTime(date).format(context);
  }

  @override
  Widget build(BuildContext context) {
    final p = waterTracker.progress;

    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 120),
      children: [
        AppText(
          'The art of\nstaying hydrated.',
          style: Theme.of(context).textTheme.headlineLarge,
        ),
        const SizedBox(height: 7),
        const AppText(
          'A mindful moment, one sip at a time.',
          style: TextStyle(
            color: AppColors.muted,
            fontSize: 12,
            fontFamily: 'sans-serif',
          ),
        ),
        const SizedBox(height: 24),
        LuxeCard(
          gradient: AppGradients.waterHero,
          child: Column(
            children: [
              const AppText(
                'TODAY’S FLOW',
                style: TextStyle(
                  letterSpacing: 2,
                  fontSize: 11,
                  color: AppColors.mauve,
                  fontWeight: FontWeight.w900,
                  fontFamily: 'sans-serif',
                ),
              ),
              const SizedBox(height: 17),
              AnimatedOrb(
                size: 205,
                progress: p,
              ),
              const SizedBox(height: 15),
              AppText(
                waterTracker.consumedText,
                style: const TextStyle(
                  fontSize: 30,
                  color: AppColors.ink,
                  fontWeight: FontWeight.w800,
                ),
              ),
              AppText(
                'of ${waterTracker.goalText} intention',
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 11,
                  fontFamily: 'sans-serif',
                ),
              ),
              const SizedBox(height: 17),
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: LinearProgressIndicator(
                        value: p,
                        minHeight: 6,
                        backgroundColor: AppColors.white70,
                        color: AppColors.mauve,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  AppText(
                    '${(p * 100).round()}%',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w900,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              AppText(
                '${waterTracker.remainingText} to go — you’re doing beautifully.',
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 11,
                  fontFamily: 'sans-serif',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        LuxeCard(
          padding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 13,
          ),
          child: Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      'Water counting',
                      style: TextStyle(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                    SizedBox(height: 4),
                    AppText(
                      'Choose how you track your hydration',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: _showWaterSettings,
                child: AppText(
                  waterTracker.unit == WaterUnit.glasses
                      ? 'Glasses'
                      : 'Milliliters',
                  style: const TextStyle(
                    color: AppColors.mauve,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              IconButton(
                onPressed: _showWaterSettings,
                icon: const Icon(
                  Icons.tune_rounded,
                  color: AppColors.mauve,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 25),
        SectionTitle(
          waterTracker.unit == WaterUnit.glasses
              ? 'Choose your glass'
              : 'Choose your pour',
        ),
        LuxeCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText(
                waterTracker.unit == WaterUnit.glasses
                    ? '${waterTracker.glassSizeText}  ·  Daily goal: ${waterTracker.dailyGoalMl} ml'
                    : 'Daily goal: ${waterTracker.dailyGoalMl} ml',
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 9,
                runSpacing: 9,
                children: (waterTracker.unit == WaterUnit.glasses
                        ? [1, 2, 3, 4]
                        : [150, 250, 350, 500])
                    .map((v) {
                  final selected = serving == v;
                  final glassAmount = v / 2;
                  final milliliters = waterTracker.unit == WaterUnit.glasses
                      ? (glassAmount * waterTracker.glassSizeMl).round()
                      : v;

                  return ChoiceChip(
                    label: AppText(
                      waterTracker.unit == WaterUnit.glasses
                          ? '${_glassLabel(glassAmount)} · $milliliters ml'
                          : '$v ml',
                    ),
                    selected: selected,
                    onSelected: (_) {
                      setState(() {
                        serving = v;
                      });
                    },
                    selectedColor: AppColors.lilac,
                    backgroundColor: AppColors.canvas,
                    side: BorderSide(
                      color: selected ? AppColors.mauve : AppColors.line,
                    ),
                    labelStyle: TextStyle(
                      color: selected ? AppColors.primary : AppColors.muted,
                      fontWeight: FontWeight.w800,
                      fontSize: 11,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 17),
              SizedBox(
                width: double.infinity,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: AppGradients.waterAction,
                    borderRadius: BorderRadius.circular(17),
                  ),
                  child: FilledButton(
                    onPressed: () {
                      if (waterTracker.unit == WaterUnit.glasses) {
                        waterTracker.addGlasses(serving / 2);
                      } else {
                        waterTracker.addMilliliters(serving);
                      }
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.transparent,
                      foregroundColor: AppColors.white,
                      shadowColor: AppColors.transparent,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(17),
                      ),
                    ),
                    child: AppText(
                      waterTracker.unit == WaterUnit.glasses
                          ? 'Add ${_glassLabel(serving / 2)}'
                          : 'Add $serving ml to today',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        fontFamily: 'sans-serif',
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 25),
        Row(
          children: [
            const Expanded(child: SectionTitle('Your sips today')),
            TextButton.icon(
              onPressed: waterTracker.entries.isEmpty ? null : _confirmUndo,
              icon: const Icon(Icons.undo_rounded, size: 16),
              label: const AppText('Undo last'),
            ),
            PopupMenuButton<String>(
              tooltip: 'More water actions',
              onSelected: (value) {
                if (value == 'reset') _confirmReset();
              },
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: 'reset',
                  child: Row(
                    children: [
                      Icon(Icons.restart_alt_rounded, size: 18),
                      SizedBox(width: 9),
                      AppText('Reset today'),
                    ],
                  ),
                ),
              ],
              icon:
                  const Icon(Icons.more_horiz_rounded, color: AppColors.muted),
            ),
          ],
        ),
        LuxeCard(
          child: waterTracker.entries.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 18),
                  child: Column(
                    children: [
                      Icon(Icons.water_drop_outlined,
                          color: AppColors.mauve, size: 30),
                      SizedBox(height: 9),
                      AppText(
                        'No water logged yet',
                        style: TextStyle(
                          color: AppColors.ink,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 4),
                      AppText(
                        'Your water entries will appear here as you add them.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.muted, fontSize: 11),
                      ),
                    ],
                  ),
                )
              : Column(
                  children: [
                    for (var index = 0;
                        index < waterTracker.entries.length;
                        index++) ...[
                      if (index > 0)
                        const Divider(height: 20, color: AppColors.line),
                      _Sip(
                        time: _entryTime(waterTracker.entries[index]['time']),
                        label: 'Water intake',
                        value: waterTracker.entryGlasses(
                                    waterTracker.entries[index]) !=
                                null
                            ? '${_glassLabel(waterTracker.entryGlasses(waterTracker.entries[index])!)} · ${waterTracker.entryMl(waterTracker.entries[index])} ml'
                            : '${waterTracker.entryMl(waterTracker.entries[index])} ml',
                      ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}

class _WaterSettingsDialog extends StatefulWidget {
  const _WaterSettingsDialog({required this.tracker});

  final WaterTracker tracker;

  @override
  State<_WaterSettingsDialog> createState() => _WaterSettingsDialogState();
}

class _WaterSettingsDialogState extends State<_WaterSettingsDialog> {
  late final TextEditingController _glassController;
  late final TextEditingController _glassesGoalController;
  late final TextEditingController _mlGoalController;

  late WaterUnit _selectedUnit;
  late int _glassSize;
  late int _goalGlasses;
  late int _goalMl;

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final tracker = widget.tracker;
    _selectedUnit = tracker.unit;
    _glassSize = tracker.glassSizeMl;
    _goalGlasses = tracker.goalGlasses;
    _goalMl = tracker.goalMl;

    _glassController = TextEditingController(text: '$_glassSize');
    _glassesGoalController = TextEditingController(text: '$_goalGlasses');
    _mlGoalController = TextEditingController(text: '$_goalMl');
  }

  @override
  void dispose() {
    _glassController.dispose();
    _glassesGoalController.dispose();
    _mlGoalController.dispose();
    super.dispose();
  }

  int _readValue(TextEditingController controller) {
    return int.tryParse(controller.text.trim()) ?? 0;
  }

  Future<void> _save() async {
    if (_isSaving) return;

    final glassSize = _readValue(_glassController);
    final goalGlasses = _readValue(_glassesGoalController);
    final goalMl = _readValue(_mlGoalController);

    final isValid = _selectedUnit == WaterUnit.glasses
        ? glassSize >= 50 &&
            glassSize <= 2000 &&
            goalGlasses >= 1 &&
            goalGlasses <= 30
        : goalMl >= 250 && goalMl <= 10000;

    if (!isValid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: AppText('Enter a valid glass size and daily goal.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      await widget.tracker.configureSettings(
        unit: _selectedUnit,
        glassSizeMl: _selectedUnit == WaterUnit.glasses ? glassSize : null,
        goalGlasses: _selectedUnit == WaterUnit.glasses ? goalGlasses : null,
        goalMl: _selectedUnit == WaterUnit.milliliters ? goalMl : null,
        notify: false,
      );

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: AppText('Could not save water settings. Please try again.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Widget _settingsField({
    required TextEditingController controller,
    required String title,
    required String suffix,
    required String helper,
    required ValueChanged<String> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText(
          title,
          style: const TextStyle(
            color: AppColors.ink,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 7),
        TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(
            decimal: false,
            signed: false,
          ),
          onChanged: onChanged,
          decoration: InputDecoration(
            suffixText: suffix,
            helperText: helper,
            filled: true,
            fillColor: AppColors.canvas,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: AppColors.line),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: AppColors.line),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: AppColors.primary, width: 1.4),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      surfaceTintColor: AppColors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(26),
      ),
      titlePadding: const EdgeInsets.fromLTRB(22, 22, 22, 8),
      contentPadding: const EdgeInsets.fromLTRB(22, 8, 22, 12),
      actionsPadding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
      title: const AppText(
        'Personalise hydration',
        style: TextStyle(
          color: AppColors.ink,
          fontSize: 19,
          fontWeight: FontWeight.w800,
        ),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AppText(
              'Choose how you want to measure your daily water intake.',
              style:
                  TextStyle(color: AppColors.muted, fontSize: 12, height: 1.45),
            ),
            const SizedBox(height: 16),
            SegmentedButton<WaterUnit>(
              segments: const [
                ButtonSegment(
                  value: WaterUnit.glasses,
                  label: AppText('Glasses'),
                  icon: Icon(Icons.local_drink_outlined),
                ),
                ButtonSegment(
                  value: WaterUnit.milliliters,
                  label: AppText('Milliliters'),
                  icon: Icon(Icons.water_drop_outlined),
                ),
              ],
              selected: {_selectedUnit},
              onSelectionChanged: _isSaving
                  ? null
                  : (value) {
                      setState(() => _selectedUnit = value.first);
                    },
              showSelectedIcon: false,
            ),
            const SizedBox(height: 20),
            if (_selectedUnit == WaterUnit.glasses) ...[
              _settingsField(
                controller: _glassController,
                title: 'Your glass capacity',
                suffix: 'ml',
                helper: 'How much water does your usual glass hold?',
                onChanged: (value) {
                  _glassSize = int.tryParse(value) ?? 0;
                  setState(() {});
                },
              ),
              const SizedBox(height: 16),
              _settingsField(
                controller: _glassesGoalController,
                title: 'Daily glass goal',
                suffix: 'glasses',
                helper: 'Set a realistic number of glasses per day.',
                onChanged: (value) {
                  _goalGlasses = int.tryParse(value) ?? 0;
                  setState(() {});
                },
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: AppColors.lilac,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: AppText(
                  'Your daily target: ${_glassSize > 0 && _goalGlasses > 0 ? _glassSize * _goalGlasses : 0} ml',
                  style: const TextStyle(
                    color: AppColors.primaryDeep,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
              ),
            ] else
              _settingsField(
                controller: _mlGoalController,
                title: 'Daily water goal',
                suffix: 'ml',
                helper: 'For example, 2000 ml = 2 litres.',
                onChanged: (value) {
                  _goalMl = int.tryParse(value) ?? 0;
                  setState(() {});
                },
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(false),
          child: const AppText(AppStrings.cancel),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _save,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.white,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          ),
          child: AppText(_isSaving ? 'Saving…' : 'Save settings'),
        ),
      ],
    );
  }
}

class _Sip extends StatelessWidget {
  final String time;
  final String label;
  final String value;

  const _Sip({
    required this.time,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: AppColors.lilac,
            borderRadius: BorderRadius.circular(13),
          ),
          child: const Icon(
            Icons.water_drop_rounded,
            color: AppColors.mauve,
            size: 18,
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText(
                label,
                style: const TextStyle(
                  color: AppColors.ink,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  fontFamily: 'sans-serif',
                ),
              ),
              AppText(
                time,
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 11,
                  fontFamily: 'sans-serif',
                ),
              ),
            ],
          ),
        ),
        AppText(
          value,
          style: const TextStyle(
            color: AppColors.primary,
            fontSize: 11,
            fontWeight: FontWeight.w900,
            fontFamily: 'sans-serif',
          ),
        ),
      ],
    );
  }
}
