import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:pill_reminder/core/routing/app_routes.dart';
import 'package:pill_reminder/core/notifications/index.dart';
import 'package:pill_reminder/core/state/app_store.dart';
import 'package:pill_reminder/core/theme/index.dart';
import 'package:pill_reminder/core/widgets/index.dart';
import 'package:pill_reminder/features/water/domain/water_tracker.dart';
import 'package:pill_reminder/features/water/domain/hydration_schedule.dart';
import 'package:pill_reminder/features/water/presentation/widgets/water_settings_dialog.dart';

class _SettingsPage extends StatelessWidget {
  const _SettingsPage({required this.title, required this.child});
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.canvas,
        body: FlowingBackground(
            child: SafeArea(
                child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
                    children: [
              Row(children: [
                IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.arrow_back_rounded)),
                Expanded(child: AppText.title(title, size: 20))
              ]),
              const AppGap.md(),
              child,
            ]))),
      );
}

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});
  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends State<NotificationSettingsScreen>
    with WidgetsBindingObserver {
  AndroidReliabilityStatus _status = AndroidReliabilityStatus.fallback;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _refresh() async {
    final s = await AndroidReliabilityService.instance.getStatus();
    if (mounted) setState(() => _status = s);
  }

  Future<void> _toggle(String key, bool value) async {
    if (value) {
      final allowed = key == 'waterReminders'
          ? await PermissionGate.ensureWaterReminderAccess(context)
          : await PermissionGate.ensureMedicineReminderAccess(context);
      if (!allowed) {
        await _refresh();
        return;
      }
    }
    await AppStore.instance.setPreference(key, value);
    await _refresh();
  }

  @override
  Widget build(BuildContext context) => _SettingsPage(
      title: 'Notifications',
      child: ListenableBuilder(
          listenable: AppStore.instance,
          builder: (context, _) {
            final store = AppStore.instance;
            return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ValueListenableBuilder<AndroidReliabilityStatus>(
                    valueListenable:
                        AndroidReliabilityService.instance.statusNotifier,
                    builder: (_, liveStatus, __) {
                      if (liveStatus.hasIssuesFor(PermissionScope.all)) {
                        return const PermissionDangerZone(
                          scope: PermissionScope.all,
                        );
                      }
                      return AppCard.tinted(
                        color: AppColors.ice,
                        child: Row(children: [
                          const Icon(Icons.check_circle_outline,
                              color: AppColors.waterDeep),
                          const AppGap.horizontal(10),
                          Expanded(
                              child: AppText.bodySmall(
                                  'All reminder permissions are active.')),
                        ]),
                      );
                    },
                  ),
                  const AppGap.md(),
                  _toggleTile('Water reminders', 'waterReminders',
                      store.preferences['waterReminders'] ?? true),
                  _toggleTile('Medication reminders', 'medicineReminders',
                      store.preferences['medicineReminders'] ?? true),
                  const AppGap.md(),
                  ExpansionTile(
                      title: const Text('Troubleshooting'),
                      subtitle: const Text('Advanced Android delivery checks'),
                      initiallyExpanded: false,
                      children: [
                        _statusTile(
                            'Exact alarm access',
                            _status.canScheduleExactAlarms,
                            'Open settings',
                            () => AndroidReliabilityService.instance
                                .openExactAlarmSettings()),
                        _statusTile(
                            'Battery optimization',
                            _status.isIgnoringBatteryOptimizations,
                            'Review',
                            () => AndroidReliabilityService.instance
                                .requestIgnoreBatteryOptimizations()),
                        if (_status.isPillCriticalChannelMuted)
                          _statusTile(
                              'Critical medication channel',
                              false,
                              'Open channel',
                              () => AndroidReliabilityService.instance
                                  .openChannelSettings(
                                      NotificationIds.channelPillCritical)),
                        if (_status.isWaterChannelMuted)
                          _statusTile(
                              'Water reminders channel',
                              false,
                              'Open channel',
                              () => AndroidReliabilityService.instance
                                  .openChannelSettings(
                                      NotificationIds.channelWaterReminders)),
                        Padding(
                            padding: const EdgeInsets.all(12),
                            child: AppButton.secondary(
                                'Send test medication alert',
                                onPressed: () async {
                              final allowed = await PermissionGate
                                  .ensureMedicineReminderAccess(context);
                              if (!allowed) return;
                              await NotificationService.instance
                                  .sendTestPillAlert();
                              if (context.mounted)
                                AppToast.show(context, 'Test alert sent.');
                            })),
                      ]),
                ]);
          }));
  Widget _toggleTile(String title, String key, bool value) => AppTile(
      title: title,
      trailing: AppToggle(value: value, onChanged: (v) => _toggle(key, v)),
      padding: const EdgeInsets.symmetric(vertical: 13));
  Widget _statusTile(
          String title, bool ok, String action, VoidCallback callback) =>
      ListTile(
          dense: true,
          title: Text(title),
          subtitle: Text(ok ? 'Available' : 'Needs attention'),
          trailing: ok
              ? const Icon(Icons.check_circle, color: Colors.green)
              : TextButton(onPressed: callback, child: Text(action)));
}

class MedicationSettingsScreen extends StatefulWidget {
  const MedicationSettingsScreen({super.key});

  @override
  State<MedicationSettingsScreen> createState() =>
      _MedicationSettingsScreenState();
}

class _MedicationSettingsScreenState extends State<MedicationSettingsScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    AndroidReliabilityService.instance.getStatus();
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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _SettingsPage(
      title: 'Medication',
      child: ListenableBuilder(
          listenable: AppStore.instance,
          builder: (context, _) {
            final s = AppStore.instance;
            final snoozeValue =
                const [5, 10, 15, 30].contains(s.medicineSnoozeMinutes)
                    ? s.medicineSnoozeMinutes
                    : 10;
            return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ValueListenableBuilder<AndroidReliabilityStatus>(
                    valueListenable:
                        AndroidReliabilityService.instance.statusNotifier,
                    builder: (_, status, __) {
                      if (!status.hasIssuesFor(PermissionScope.medicine)) {
                        return const SizedBox.shrink();
                      }
                      return const Padding(
                        padding: EdgeInsets.only(bottom: 14),
                        child: PermissionDangerZone(
                          scope: PermissionScope.medicine,
                        ),
                      );
                    },
                  ),
                  AppTile(
                      title: 'Medication reminders',
                      subtitle: 'Enable scheduled medication alerts',
                      trailing: AppToggle(
                          value: s.preferences['medicineReminders'] ?? true,
                          onChanged: (v) async {
                            if (v &&
                                !await PermissionGate
                                    .ensureMedicineReminderAccess(context)) {
                              return;
                            }
                            await s.setPreference('medicineReminders', v);
                          }),
                      padding: const EdgeInsets.symmetric(vertical: 13)),
                  AppTile(
                      title: 'Default snooze',
                      subtitle: 'Minutes to delay a reminder',
                      trailing: DropdownButton<int>(
                          value: snoozeValue,
                          items: const [5, 10, 15, 30]
                              .map((v) => DropdownMenuItem(
                                  value: v, child: Text('$v min')))
                              .toList(),
                          onChanged: (v) {
                            if (v != null)
                              s.updateReminderSettings(snoozeMinutes: v);
                          }),
                      padding: const EdgeInsets.symmetric(vertical: 13)),
                  AppTile(
                      title: 'Reminder sound',
                      trailing: AppToggle(
                          value: s.preferences['sound'] ?? true,
                          onChanged: (v) => s.setPreference('sound', v)),
                      padding: const EdgeInsets.symmetric(vertical: 13)),
                  AppTile(
                      title: 'Vibration',
                      trailing: AppToggle(
                          value: s.preferences['vibration'] ?? false,
                          onChanged: (v) => s.setPreference('vibration', v)),
                      padding: const EdgeInsets.symmetric(vertical: 13)),
                ]);
          }));
}

class WaterSettingsScreen extends StatefulWidget {
  const WaterSettingsScreen({super.key});

  @override
  State<WaterSettingsScreen> createState() => _WaterSettingsScreenState();
}

class _WaterSettingsScreenState extends State<WaterSettingsScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    AndroidReliabilityService.instance.getStatus();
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
    super.dispose();
  }

  TimeOfDay _parseHm(String raw, {required int fallbackHour}) {
    final parts = raw.split(':');
    final h = (int.tryParse(parts.first) ?? fallbackHour).clamp(0, 23).toInt();
    final m = (parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0)
        .clamp(0, 59)
        .toInt();
    return TimeOfDay(hour: h, minute: m);
  }

  int _estimatedReminders(AppStore s) => HydrationSchedule.todaySlots(
        now: DateTime.now(),
        wakeTime: s.wakeTime,
        sleepTime: s.sleepTime,
        intervalMinutes: s.waterReminderIntervalMinutes,
      ).length;

  Future<bool> _ensureWaterPermissionIfActive(BuildContext context) async {
    if (!(AppStore.instance.preferences['waterReminders'] ?? true)) {
      return true;
    }
    return PermissionGate.ensureWaterReminderAccess(
      context,
      reason: 'Allow notifications to keep your hydration schedule active.',
    );
  }

  Future<void> _edit(BuildContext context) async {
    await AppDialog.show<bool>(
      context,
      barrierDismissible: false,
      builder: (_) => WaterSettingsDialog(tracker: WaterTracker.instance),
    );
  }

  Future<void> _saveScheduleChange(
    BuildContext context, {
    int? interval,
    String? wake,
    String? sleep,
  }) async {
    final store = AppStore.instance;
    final nextWake = wake ?? store.wakeTime;
    final nextSleep = sleep ?? store.sleepTime;
    final nextInterval = interval ?? store.waterReminderIntervalMinutes;
    final start = _parseHm(nextWake, fallbackHour: 7);
    final end = _parseHm(nextSleep, fallbackHour: 22);
    final minutes =
        (end.hour * 60 + end.minute) - (start.hour * 60 + start.minute);
    if (minutes < 120) {
      AppToast.error(context,
          'Sleep time must be later than wake-up time with at least a 2-hour window.');
      return;
    }
    try {
      await store.updateReminderSettings(
        waterIntervalMinutes: nextInterval,
        wake: wake,
        sleep: sleep,
      );
    } catch (_) {
      if (context.mounted) {
        AppToast.error(context, 'Could not update the hydration schedule.');
      }
    }
  }

  Future<void> _time(BuildContext context, bool wake) async {
    final s = AppStore.instance;
    final raw = wake ? s.wakeTime : s.sleepTime;
    final initial = _parseHm(raw, fallbackHour: wake ? 7 : 22);
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null || !context.mounted) return;
    if (!await _ensureWaterPermissionIfActive(context)) return;

    final formatted =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    await _saveScheduleChange(
      context,
      wake: wake ? formatted : null,
      sleep: wake ? null : formatted,
    );
  }

  @override
  Widget build(BuildContext context) => _SettingsPage(
      title: 'Water',
      child: ListenableBuilder(
          listenable: AppStore.instance,
          builder: (context, _) {
            final s = AppStore.instance;
            final wakeTod = _parseHm(s.wakeTime, fallbackHour: 7);
            final sleepTod = _parseHm(s.sleepTime, fallbackHour: 22);
            final intervalValue = const [15, 30, 45, 60, 90, 120, 180, 240]
                    .contains(s.waterReminderIntervalMinutes)
                ? s.waterReminderIntervalMinutes
                : 60;
            final remindersCount = _estimatedReminders(s);
            final glassesCount = s.glassMl > 0
                ? (s.targetMl / s.glassMl).round()
                : s.goalGlasses;

            return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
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
                        ),
                      );
                    },
                  ),
                  AppTile(
                      title: 'Daily target & display unit',
                      subtitle:
                          '${s.targetMl} ml ($glassesCount ${glassesCount == 1 ? 'glass' : 'glasses'}) · ${s.waterUnit}',
                      onTap: () => _edit(context),
                      showChevronWhenNoTrailing: true,
                      padding: const EdgeInsets.symmetric(vertical: 14)),
                  AppTile(
                      title: 'Reminder interval',
                      trailing: DropdownButton<int>(
                          value: intervalValue,
                          items: const [15, 30, 45, 60, 90, 120, 180, 240]
                              .map((v) => DropdownMenuItem(
                                  value: v, child: Text('$v min')))
                              .toList(),
                          onChanged: (v) async {
                            if (v == null) return;
                            if (!await _ensureWaterPermissionIfActive(context))
                              return;
                            await _saveScheduleChange(context, interval: v);
                          }),
                      padding: const EdgeInsets.symmetric(vertical: 14)),
                  AppTile(
                      title: 'Wake-up time',
                      subtitle: wakeTod.format(context),
                      onTap: () => _time(context, true),
                      showChevronWhenNoTrailing: true,
                      padding: const EdgeInsets.symmetric(vertical: 14)),
                  AppTile(
                      title: 'Sleep time',
                      subtitle: sleepTod.format(context),
                      onTap: () => _time(context, false),
                      showChevronWhenNoTrailing: true,
                      padding: const EdgeInsets.symmetric(vertical: 14)),
                  const AppGap.lg(),
                  Material(
                    color: AppColors.transparent,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => context.push(AppRoutes.waterSchedule),
                      child: AppCard.tinted(
                        color: AppColors.ice,
                        padding: const EdgeInsets.all(14),
                        radius: 16,
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  AppText.label.water
                                      .bold('HYDRATION PLAN SUMMARY'),
                                  const AppGap.xs(),
                                  AppText.bodySmall.ink(
                                    'Goal: ${s.targetMl} ml ($glassesCount × ${s.glassMl} ml)',
                                  ),
                                  const AppGap.xs(),
                                  AppText.caption(
                                    'Active window: ${wakeTod.format(context)} – ${sleepTod.format(context)} · $remindersCount reminders/day (every $intervalValue min)',
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.chevron_right_rounded,
                                color: AppColors.muted, size: 20),
                          ],
                        ),
                      ),
                    ),
                  ),
                ]);
          }));
}

class AppDataSettingsScreen extends StatelessWidget {
  const AppDataSettingsScreen({super.key});
  Future<void> _reset(BuildContext context) async {
    final ok = await AppDialog.confirm(context,
        title: 'Reset today’s progress?',
        message:
            'Today’s water entries and medication taken marks will be cleared. Medicines, goals and previous history will remain.',
        confirm: 'Reset today',
        destructive: true);
    if (!ok) return;
    await AppStore.instance.resetTodayProgress();
    if (context.mounted) AppToast.show(context, 'Today’s progress was reset.');
  }

  Future<void> _clear(BuildContext context) async {
    final ok = await AppDialog.confirm(context,
        title: 'Clear all app data?',
        message:
            'This permanently deletes medicines, water logs, history and saved preferences from this device.',
        confirm: 'Clear all data',
        destructive: true);
    if (!ok) return;
    await AppStore.instance.clearAllData();
    if (context.mounted) AppToast.show(context, 'App data cleared.');
  }

  @override
  Widget build(BuildContext context) => _SettingsPage(
      title: 'App & Data',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        AppText.label('DATA'),
        AppTile(
            title: 'Reset today’s progress',
            subtitle: 'Clear today’s water and dose marks only',
            onTap: () => _reset(context),
            showChevronWhenNoTrailing: true,
            padding: const EdgeInsets.symmetric(vertical: 15)),
        const AppGap.lg(),
        AppText.label('DANGER ZONE'),
        AppTile(
            title: 'Clear all app data',
            subtitle: 'Delete all locally stored app information',
            titleColor: AppColors.danger,
            onTap: () => _clear(context),
            showChevronWhenNoTrailing: true,
            padding: const EdgeInsets.symmetric(vertical: 15)),
      ]));
}
