import 'package:flutter/material.dart';
import 'package:pill_reminder/core/l10n/app_strings.dart';
import 'package:pill_reminder/core/notifications/index.dart';
import 'package:pill_reminder/core/state/app_store.dart';
import 'package:pill_reminder/core/theme/index.dart';
import 'package:pill_reminder/core/widgets/index.dart';

import '../../domain/water_tracker.dart';

class WaterSettingsDialog extends StatefulWidget {
  const WaterSettingsDialog({super.key, required this.tracker});
  final WaterTracker tracker;

  @override
  State<WaterSettingsDialog> createState() => _WaterSettingsDialogState();
}

class _WaterSettingsDialogState extends State<WaterSettingsDialog> {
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
    final t = widget.tracker;
    _selectedUnit = t.unit;
    _glassSize = t.glassSizeMl;
    _goalGlasses = t.goalGlasses;
    _goalMl = t.goalMl;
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

  int _read(TextEditingController c) => int.tryParse(c.text.trim()) ?? 0;

  Future<void> _save() async {
    if (_isSaving) return;
    final glassSize = _read(_glassController);
    final goalGlasses = _read(_glassesGoalController);
    final goalMl = _read(_mlGoalController);
    final isValid = _selectedUnit == WaterUnit.glasses
        ? glassSize >= 50 &&
            glassSize <= 2000 &&
            goalGlasses >= 1 &&
            goalGlasses <= 30
        : goalMl >= 250 && goalMl <= 10000;

    if (!isValid) {
      AppToast.error(context, 'Enter a valid glass size and daily goal.');
      return;
    }

    if (AppStore.instance.preferences['waterReminders'] ?? true) {
      final allowed = await PermissionGate.ensureNotificationAccess(
        context,
        reason: 'Allow notifications to keep your hydration reminders active.',
      );
      if (!allowed) return;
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
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      AppToast.error(
        context,
        'Could not save water settings. Please try again.',
      );
    }
  }

  Widget _numberField({
    required TextEditingController controller,
    required String label,
    required String suffix,
    required String helper,
    required ValueChanged<String> onChanged,
  }) =>
      AppTextField.number(
        controller: controller,
        label: label,
        suffixText: suffix,
        helperText: helper,
        fillColor: AppColors.canvas,
        radius: 14,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        labelSpacing: 7,
        onChanged: onChanged,
      );

  @override
  Widget build(BuildContext context) {
    final dailyTarget =
        _glassSize > 0 && _goalGlasses > 0 ? _glassSize * _goalGlasses : 0;

    return AlertDialog(
      backgroundColor: AppColors.surface,
      surfaceTintColor: AppColors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      titlePadding: const EdgeInsets.fromLTRB(22, 22, 22, 8),
      contentPadding: const EdgeInsets.fromLTRB(22, 8, 22, 12),
      actionsPadding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
      title: AppText.title.ink('Personalise hydration', size: 19),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppText.bodySmall.muted(
              'Choose how you want to measure your daily water intake.',
              height: 1.45,
            ),
            const AppGap.lg(),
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
                  : (v) => setState(() => _selectedUnit = v.first),
              showSelectedIcon: false,
            ),
            const AppGap.xl(),
            if (_selectedUnit == WaterUnit.glasses) ...[
              _numberField(
                controller: _glassController,
                label: 'Your glass capacity',
                suffix: 'ml',
                helper: 'How much water does your usual glass hold?',
                onChanged: (v) =>
                    setState(() => _glassSize = int.tryParse(v) ?? 0),
              ),
              const AppGap.lg(),
              _numberField(
                controller: _glassesGoalController,
                label: 'Daily glass goal',
                suffix: 'glasses',
                helper: 'Set a realistic number of glasses per day.',
                onChanged: (v) =>
                    setState(() => _goalGlasses = int.tryParse(v) ?? 0),
              ),
              const AppGap.md(),
              AppCard.tinted(
                color: AppColors.lilac,
                padding: const EdgeInsets.all(13),
                radius: 14,
                child: SizedBox(
                  width: double.infinity,
                  child: AppText.subtitle.primaryDeep.bold(
                    'Your daily target: $dailyTarget ml',
                    size: 13,
                  ),
                ),
              ),
            ] else
              _numberField(
                controller: _mlGoalController,
                label: 'Daily water goal',
                suffix: 'ml',
                helper: 'For example, 2000 ml = 2 litres.',
                onChanged: (v) =>
                    setState(() => _goalMl = int.tryParse(v) ?? 0),
              ),
          ],
        ),
      ),
      actions: [
        AppButton.secondary(
          AppStrings.cancel,
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(false),
        ),
        AppButton.primary(
          _isSaving ? 'Saving…' : 'Save settings',
          expand: false,
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          onPressed: _isSaving ? null : _save,
        ),
      ],
    );
  }
}
