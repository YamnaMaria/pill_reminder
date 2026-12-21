import 'package:flutter/material.dart';
import 'package:pill_reminder/core/l10n/app_strings.dart';
import 'package:pill_reminder/core/notifications/index.dart';
import 'package:pill_reminder/core/state/app_store.dart';
import 'package:pill_reminder/core/theme/index.dart';
import 'package:pill_reminder/core/widgets/index.dart';

import '../../domain/water_tracker.dart';
import '../../domain/hydration_schedule.dart';

class WaterSettingsDialog extends StatefulWidget {
  const WaterSettingsDialog({super.key, required this.tracker});
  final WaterTracker tracker;

  @override
  State<WaterSettingsDialog> createState() => _WaterSettingsDialogState();
}

class _WaterSettingsDialogState extends State<WaterSettingsDialog>
    with WidgetsBindingObserver {
  late final TextEditingController _glassController;
  late final TextEditingController _glassesGoalController;
  late final TextEditingController _mlGoalController;
  late WaterUnit _selectedUnit;
  late int _glassSize;
  late int _goalGlasses;
  late int _goalMl;
  late TimeOfDay _wakeTime;
  late TimeOfDay _sleepTime;
  late int _intervalMinutes;
  bool _isSaving = false;

  static const _intervalOptions = [15, 30, 45, 60, 90, 120, 180, 240];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    AndroidReliabilityService.instance.getStatus();

    final t = widget.tracker;
    final store = AppStore.instance;
    _selectedUnit = t.unit;
    _glassSize = t.glassSizeMl;
    _goalGlasses = t.goalGlasses;
    _goalMl = t.dailyGoalMl;
    _wakeTime = _parseTime(store.wakeTime, fallbackHour: 7);
    _sleepTime = _parseTime(store.sleepTime, fallbackHour: 22);
    _intervalMinutes =
        _intervalOptions.contains(store.waterReminderIntervalMinutes)
            ? store.waterReminderIntervalMinutes
            : 60;

    _glassController = TextEditingController(text: '$_glassSize');
    _glassesGoalController = TextEditingController(text: '$_goalGlasses');
    _mlGoalController = TextEditingController(text: '$_goalMl');
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      AndroidReliabilityService.instance.getStatus();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _glassController.dispose();
    _glassesGoalController.dispose();
    _mlGoalController.dispose();
    super.dispose();
  }

  TimeOfDay _parseTime(String raw, {required int fallbackHour}) {
    final parts = raw.split(':');
    final h = (int.tryParse(parts.first) ?? fallbackHour).clamp(0, 23).toInt();
    final m = (parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0)
        .clamp(0, 59)
        .toInt();
    return TimeOfDay(hour: h, minute: m);
  }

  String _formatHm(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  int _read(TextEditingController c) => int.tryParse(c.text.trim()) ?? 0;

  void _onUnitChanged(WaterUnit nextUnit) {
    if (nextUnit == _selectedUnit) return;
    setState(() {
      if (nextUnit == WaterUnit.milliliters) {
        final gSize = _read(_glassController);
        final gCount = _read(_glassesGoalController);
        final alignedMl = (gSize > 0 && gCount > 0)
            ? (gSize * gCount).clamp(250, 10000).toInt()
            : _goalMl.clamp(250, 10000).toInt();
        _goalMl = alignedMl;
        _mlGoalController.text = '$alignedMl';
      } else {
        final currentMl = _read(_mlGoalController);
        final safeGlass = _glassSize > 0 ? _glassSize : 250;
        final alignedGlasses = currentMl > 0
            ? (currentMl / safeGlass).round().clamp(1, 30).toInt()
            : _goalGlasses.clamp(1, 30).toInt();
        _goalGlasses = alignedGlasses;
        _glassesGoalController.text = '$alignedGlasses';
      }
      _selectedUnit = nextUnit;
    });
  }

  Future<void> _pickTime({required bool isWake}) async {
    final initial = isWake ? _wakeTime : _sleepTime;
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: AppColors.primary,
            onPrimary: AppColors.white,
            surface: AppColors.surface,
            onSurface: AppColors.ink,
          ),
        ),
        child: child!,
      ),
    );
    if (!mounted || picked == null) return;
    setState(() {
      if (isWake) {
        _wakeTime = picked;
      } else {
        _sleepTime = picked;
      }
    });
  }

  int _estimatedRemindersPerDay() => HydrationSchedule.todaySlots(
        now: DateTime.now(),
        wakeTime: _formatHm(_wakeTime),
        sleepTime: _formatHm(_sleepTime),
        intervalMinutes: _intervalMinutes,
      ).length;

  Future<void> _save() async {
    if (_isSaving) return;
    final glassSize = _read(_glassController);
    final goalGlasses = _read(_glassesGoalController);
    final goalMl = _read(_mlGoalController);
    final start = _wakeTime.hour * 60 + _wakeTime.minute;
    final end = _sleepTime.hour * 60 + _sleepTime.minute;
    final targetMl =
        _selectedUnit == WaterUnit.glasses ? glassSize * goalGlasses : goalMl;
    final valid = glassSize >= 50 &&
        glassSize <= 1000 &&
        goalGlasses >= 1 &&
        goalGlasses <= 30 &&
        (_selectedUnit == WaterUnit.glasses ||
            (goalMl >= 250 && goalMl <= 10000)) &&
        targetMl >= 250 &&
        targetMl <= 10000 &&
        _intervalMinutes >= 15 &&
        _intervalMinutes <= 240 &&
        end > start &&
        end - start >= 120;
    if (!valid) {
      AppToast.error(
        context,
        end <= start
            ? 'Sleep time must be later than wake-up time. Overnight schedules are not supported.'
            : end - start < 120
                ? 'Your active reminder window must be at least 2 hours.'
                : 'Check glass capacity (50–1000 ml) and daily goal (250–10,000 ml).',
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      if (AppStore.instance.preferences['waterReminders'] ?? true) {
        final allowed = await PermissionGate.ensureWaterReminderAccess(
          context,
          reason:
              'Allow notifications to keep your hydration reminders active.',
        );
        if (!allowed) return;
      }
      await AppStore.instance.updateHydrationSettings(
        glass: glassSize,
        glassesGoal: goalGlasses,
        mlGoal: goalMl,
        unit: _selectedUnit.name,
        interval: _intervalMinutes,
        wake: _formatHm(_wakeTime),
        sleep: _formatHm(_sleepTime),
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) {
        AppToast.error(
          context,
          error is ArgumentError
              ? error.message.toString()
              : 'Could not save hydration settings. Please try again.',
        );
      }
    } finally {
      if (mounted && Navigator.of(context).canPop()) {
        setState(() => _isSaving = false);
      }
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

  Widget _timeChip({
    required String label,
    required TimeOfDay time,
    required VoidCallback onTap,
  }) =>
      InkWell(
        onTap: _isSaving ? null : onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.canvas,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText.caption(label, color: AppColors.muted),
              const AppGap.xs(),
              Row(
                children: [
                  const Icon(
                    Icons.access_time_rounded,
                    size: 16,
                    color: AppColors.primary,
                  ),
                  const AppGap.horizontal(6),
                  Expanded(
                    child: AppText.body.ink.bold(
                      time.format(context),
                      size: 13,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final safeGlass = _glassSize > 0 ? _glassSize : 250;
    final dailyTargetMl = _selectedUnit == WaterUnit.glasses
        ? (_glassSize > 0 && _goalGlasses > 0 ? _glassSize * _goalGlasses : 0)
        : _goalMl;
    final alignedGlasses =
        dailyTargetMl > 0 ? (dailyTargetMl / safeGlass).round() : 0;
    final reminderCount = _estimatedRemindersPerDay();
    final showWaterDanger =
        AppStore.instance.preferences['waterReminders'] ?? true;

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
            if (showWaterDanger)
              ValueListenableBuilder<AndroidReliabilityStatus>(
                valueListenable:
                    AndroidReliabilityService.instance.statusNotifier,
                builder: (_, status, __) {
                  if (!status.hasIssuesFor(PermissionScope.water)) {
                    return const SizedBox.shrink();
                  }
                  return const Padding(
                    padding: EdgeInsets.only(bottom: 14),
                    child: PermissionDangerZone(
                      scope: PermissionScope.water,
                      compact: true,
                    ),
                  );
                },
              ),
            AppText.bodySmall.muted(
              'Align your daily goal, glass size, and active reminder window.',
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
              onSelectionChanged:
                  _isSaving ? null : (v) => _onUnitChanged(v.first),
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
            ] else
              _numberField(
                controller: _mlGoalController,
                label: 'Daily water goal',
                suffix: 'ml',
                helper: 'For example, 2250 ml ≈ 9 glasses of $safeGlass ml.',
                onChanged: (v) =>
                    setState(() => _goalMl = int.tryParse(v) ?? 0),
              ),
            const AppGap.lg(),
            AppText.label.muted('REMINDER WINDOW'),
            const AppGap.sm(),
            Row(
              children: [
                Expanded(
                  child: _timeChip(
                    label: 'Wake-up',
                    time: _wakeTime,
                    onTap: () => _pickTime(isWake: true),
                  ),
                ),
                const AppGap.horizontal(10),
                Expanded(
                  child: _timeChip(
                    label: 'Sleep',
                    time: _sleepTime,
                    onTap: () => _pickTime(isWake: false),
                  ),
                ),
              ],
            ),
            const AppGap.md(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.canvas,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.line),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: AppText.bodySmall.ink('Reminder interval'),
                  ),
                  DropdownButton<int>(
                    value: _intervalMinutes,
                    underline: const SizedBox.shrink(),
                    items: _intervalOptions
                        .map(
                          (v) => DropdownMenuItem(
                            value: v,
                            child: Text('Every $v min'),
                          ),
                        )
                        .toList(),
                    onChanged: _isSaving
                        ? null
                        : (v) {
                            if (v != null) {
                              setState(() => _intervalMinutes = v);
                            }
                          },
                  ),
                ],
              ),
            ),
            const AppGap.md(),
            AppCard.tinted(
              color: AppColors.lilac,
              padding: const EdgeInsets.all(13),
              radius: 14,
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText.subtitle.primaryDeep.bold(
                      'Daily target: $dailyTargetMl ml ($alignedGlasses ${alignedGlasses == 1 ? 'glass' : 'glasses'})',
                      size: 13,
                    ),
                    const AppGap.xs(),
                    AppText.caption(
                      '$reminderCount reminders/day between ${_wakeTime.format(context)} and ${_sleepTime.format(context)}',
                      color: AppColors.primaryDeep,
                    ),
                  ],
                ),
              ),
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
