import 'package:flutter/material.dart';
import 'package:pill_reminder/core/notifications/index.dart';
import 'package:pill_reminder/core/state/app_store.dart';
import 'package:pill_reminder/core/theme/index.dart';
import 'package:pill_reminder/core/widgets/index.dart';
import 'package:pill_reminder/features/water/domain/water_tracker.dart';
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
    if (value && !await PermissionGate.ensureNotificationAccess(context)) {
      await _refresh();
      return;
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
                  AppCard.tinted(
                      color: _status.notificationsEnabled
                          ? AppColors.ice
                          : AppColors.warmTint,
                      child: Row(children: [
                        Icon(
                            _status.notificationsEnabled
                                ? Icons.check_circle_outline
                                : Icons.warning_amber_rounded,
                            color: _status.notificationsEnabled
                                ? AppColors.waterDeep
                                : AppColors.warm),
                        const AppGap.horizontal(10),
                        Expanded(
                            child: AppText.bodySmall(_status
                                    .notificationsEnabled
                                ? 'Notifications are allowed.'
                                : 'Notifications are currently blocked. Enable permission to receive reminders.')),
                        if (!_status.notificationsEnabled)
                          TextButton(
                              onPressed: () async {
                                await PermissionGate.ensureNotificationAccess(
                                    context);
                                await _refresh();
                              },
                              child: const Text('Allow'))
                      ])),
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
                        Padding(
                            padding: const EdgeInsets.all(12),
                            child: AppButton.secondary(
                                'Send test medication alert',
                                onPressed: () async {
                              final allowed =
                                  await PermissionGate.ensureNotificationAccess(
                                      context);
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

class MedicationSettingsScreen extends StatelessWidget {
  const MedicationSettingsScreen({super.key});
  @override
  Widget build(BuildContext context) => _SettingsPage(
      title: 'Medication',
      child: ListenableBuilder(
          listenable: AppStore.instance,
          builder: (context, _) {
            final s = AppStore.instance;
            return Column(children: [
              AppTile(
                  title: 'Medication reminders',
                  subtitle: 'Enable scheduled medication alerts',
                  trailing: AppToggle(
                      value: s.preferences['medicineReminders'] ?? true,
                      onChanged: (v) async {
                        if (v &&
                            !await PermissionGate.ensureNotificationAccess(
                                context)) return;
                        await s.setPreference('medicineReminders', v);
                      }),
                  padding: const EdgeInsets.symmetric(vertical: 13)),
              AppTile(
                  title: 'Default snooze',
                  subtitle: 'Minutes to delay a reminder',
                  trailing: DropdownButton<int>(
                      value: s.medicineSnoozeMinutes,
                      items: const [5, 10, 15, 30]
                          .map((v) =>
                              DropdownMenuItem(value: v, child: Text('$v min')))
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

class WaterSettingsScreen extends StatelessWidget {
  const WaterSettingsScreen({super.key});
  Future<void> _edit(BuildContext context) async {
    await showDialog<bool>(
        context: context,
        builder: (_) => WaterSettingsDialog(tracker: WaterTracker.instance));
  }

  Future<void> _time(BuildContext context, bool wake) async {
    final s = AppStore.instance;
    final raw = wake ? s.wakeTime : s.sleepTime;
    final parts = raw.split(':');
    final picked = await showTimePicker(
        context: context,
        initialTime: TimeOfDay(
            hour: int.tryParse(parts.first) ?? (wake ? 7 : 22),
            minute: int.tryParse(parts.last) ?? 0));
    if (picked != null)
      await s.updateReminderSettings(
          wake: wake
              ? '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}'
              : null,
          sleep: wake
              ? null
              : '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}');
  }

  @override
  Widget build(BuildContext context) => _SettingsPage(
      title: 'Water',
      child: ListenableBuilder(
          listenable: AppStore.instance,
          builder: (context, _) {
            final s = AppStore.instance;
            return Column(children: [
              AppTile(
                  title: 'Daily target & display unit',
                  subtitle: '${s.targetMl} ml · ${s.waterUnit}',
                  onTap: () => _edit(context),
                  showChevronWhenNoTrailing: true,
                  padding: const EdgeInsets.symmetric(vertical: 14)),
              AppTile(
                  title: 'Reminder interval',
                  trailing: DropdownButton<int>(
                      value: s.waterReminderIntervalMinutes,
                      items: const [30, 45, 60, 90, 120]
                          .map((v) =>
                              DropdownMenuItem(value: v, child: Text('$v min')))
                          .toList(),
                      onChanged: (v) {
                        if (v != null)
                          s.updateReminderSettings(waterIntervalMinutes: v);
                      }),
                  padding: const EdgeInsets.symmetric(vertical: 14)),
              AppTile(
                  title: 'Wake-up time',
                  subtitle: s.wakeTime,
                  onTap: () => _time(context, true),
                  showChevronWhenNoTrailing: true,
                  padding: const EdgeInsets.symmetric(vertical: 14)),
              AppTile(
                  title: 'Sleep time',
                  subtitle: s.sleepTime,
                  onTap: () => _time(context, false),
                  showChevronWhenNoTrailing: true,
                  padding: const EdgeInsets.symmetric(vertical: 14)),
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
