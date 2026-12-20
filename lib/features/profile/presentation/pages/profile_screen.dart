import 'package:flutter/material.dart';
import 'package:pill_reminder/core/l10n/app_strings.dart';
import 'package:pill_reminder/core/notifications/index.dart';
import 'package:pill_reminder/core/state/app_store.dart';
import 'package:pill_reminder/core/theme/index.dart';
import 'package:pill_reminder/core/utils/date_keys.dart';
import 'package:pill_reminder/core/widgets/index.dart';

import '../widgets/profile_controls.dart';

/// Settings & Android reliability surface opened from the top-right header
/// button via the `/settings` route.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with WidgetsBindingObserver {
  AndroidReliabilityStatus _status = AndroidReliabilityStatus.fallback;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshStatus();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshStatus();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _refreshStatus() async {
    final status = await AndroidReliabilityService.instance.getStatus();
    if (!mounted) return;
    setState(() => _status = status);
  }

  Future<void> _toggleReminderPref(
    AppStore store,
    String key,
    bool enabled,
  ) async {
    if (enabled) {
      final allowed = await PermissionGate.ensureNotificationAccess(context);
      await _refreshStatus();
      if (!allowed) return;
    }
    await store.setPreference(key, enabled);
  }

  Future<void> _chooseGoal(BuildContext context, AppStore store) async {
    final controller = TextEditingController(text: '${store.goalMl}');
    final value = await AppDialog.show<int>(
      context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: AppText.title('Custom daily target'),
        content: AppTextField.number(
          controller: controller,
          autofocus: true,
          label: 'Target in millilitres',
          suffixText: 'ml',
          fillColor: AppColors.canvas,
          radius: 14,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 13,
          ),
        ),
        actions: [
          AppButton.secondary(
            AppStrings.cancel,
            onPressed: () => Navigator.pop(dialogContext),
          ),
          AppButton.primary(
            'Save target',
            expand: false,
            height: 40,
            onPressed: () {
              final parsed = int.tryParse(controller.text.trim());
              if (parsed != null && parsed >= 250 && parsed <= 10000) {
                Navigator.pop(dialogContext, parsed);
              }
            },
          ),
        ],
      ),
    );
    controller.dispose();
    if (value != null) {
      await store.configureWater(goalMilliliters: value, unit: 'milliliters');
    }
  }

  Future<void> _pickTime(
    BuildContext context,
    AppStore store, {
    required bool wake,
  }) async {
    final raw = wake ? store.wakeTime : store.sleepTime;
    final picked = await showTimePicker(
      context: context,
      initialTime: parseTimeOfDay(raw, fallbackHour: wake ? 7 : 22),
      helpText: wake ? 'Choose wake-up time' : 'Choose sleep time',
    );
    if (picked == null) return;
    final formatted = formatTimeOfDay24(picked);
    await store.updateReminderSettings(
      wake: wake ? formatted : null,
      sleep: wake ? null : formatted,
    );
  }

  Future<void> _resetToday(BuildContext context, AppStore store) async {
    final confirmed = await AppDialog.confirm(
      context,
      title: 'Reset today’s progress?',
      message:
          'Today’s water entries and medication taken marks will be cleared. Your medicines, goals and previous days will stay safe.',
      confirm: 'Reset today',
      destructive: true,
    );
    if (!confirmed) return;
    await store.resetTodayProgress();
    if (context.mounted) {
      AppToast.show(context, 'Today’s progress was reset.');
    }
  }

  Future<void> _clearAll(BuildContext context, AppStore store) async {
    final confirmed = await AppDialog.confirm(
      context,
      title: 'Clear all app data?',
      message:
          'This permanently removes your medicines, water logs, progress history and saved preferences from this device. This cannot be undone.',
      confirm: 'Clear all data',
      destructive: true,
    );
    if (!confirmed) return;
    await store.clearAllData();
    if (context.mounted) AppToast.show(context, 'Local app data cleared.');
  }

  Widget _tile({
    required IconData icon,
    required Color tint,
    required Color iconColor,
    required String title,
    required String subtitle,
    Widget? trailing,
    VoidCallback? onTap,
    Color titleColor = AppColors.ink,
  }) => AppTile(
    leading: AppIcon.box(icon, color: iconColor, background: tint),
    title: title,
    subtitle: subtitle,
    titleColor: titleColor,
    trailing: trailing,
    onTap: onTap,
    showChevronWhenNoTrailing: true,
  );

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;
    final canPop = Navigator.of(context).canPop();

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: FlowingBackground(
        child: SafeArea(
          child: ListenableBuilder(
            listenable: store,
            builder: (context, _) {
              final isMl = store.waterUnit == 'milliliters';

              return ListView(
                padding: const EdgeInsets.fromLTRB(22, 16, 22, 48),
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      if (canPop) ...[
                        IconButton(
                          icon: const Icon(
                            Icons.arrow_back_rounded,
                            color: AppColors.ink,
                          ),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                        const AppGap.horizontal(4),
                      ],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppText.h1('Your settings'),
                            const AppGap.vertical(4),
                            AppText.caption(
                              'Preferences, reminders & Android delivery.',
                            ),
                          ],
                        ),
                      ),
                      const AppIcon(
                        Icons.tune_rounded,
                        size: 22,
                        color: AppColors.mauve,
                        background: AppColors.lilac,
                        padding: 12,
                        radius: 17,
                      ),
                    ],
                  ),
                  const AppGap.vertical(22),
                  SettingsSection(
                    title: 'DEVICE RELIABILITY',
                    subtitle: 'Android 14–17+ alarm & channel checks.',
                    child: Column(
                      children: [
                        _ReliabilityRow(
                          icon: Icons.notifications_active_rounded,
                          ok: _status.notificationsEnabled,
                          title: 'Notifications Permission',
                          subtitle: _status.notificationsEnabled
                              ? 'Enabled — reminders can display'
                              : (_status.permanentlyDenied
                                    ? 'Blocked — open Android settings to enable'
                                    : 'Required before activating reminders'),
                          actionLabel: _status.notificationsEnabled
                              ? 'OK'
                              : (_status.permanentlyDenied
                                    ? 'Settings'
                                    : 'Allow'),
                          onAction: _status.notificationsEnabled
                              ? null
                              : () async {
                                  await PermissionGate.ensureNotificationAccess(
                                    context,
                                  );
                                  await _refreshStatus();
                                },
                        ),
                        if (_status.isPillCriticalChannelMuted) ...[
                          const AppDivider.soft(),
                          _ReliabilityRow(
                            icon: Icons.volume_off_rounded,
                            ok: false,
                            title: 'Critical Pill Channel Muted',
                            subtitle:
                                'pill_critical channel is silenced in Android settings.',
                            actionLabel: 'Unmute',
                            onAction: () => AndroidReliabilityService.instance
                                .openChannelSettings(
                                  NotificationIds.channelPillCritical,
                                ),
                          ),
                        ],
                        const AppDivider.soft(),
                        _ReliabilityRow(
                          icon: Icons.alarm_on_rounded,
                          ok: _status.canScheduleExactAlarms,
                          title: 'Exact Alarm Access',
                          subtitle: _status.canScheduleExactAlarms
                              ? 'Granted — critical pills fire on the dot'
                              : 'Denied — using inexact fallback until fixed',
                          actionLabel: _status.canScheduleExactAlarms
                              ? 'OK'
                              : 'Fix',
                          onAction: _status.canScheduleExactAlarms
                              ? null
                              : () => AndroidReliabilityService.instance
                                    .openExactAlarmSettings(),
                        ),
                        const AppDivider.soft(),
                        _ReliabilityRow(
                          icon: Icons.battery_saver_rounded,
                          ok: _status.isIgnoringBatteryOptimizations,
                          title: 'Battery Optimization',
                          subtitle: _status.isIgnoringBatteryOptimizations
                              ? 'Unrestricted — Doze bypass active'
                              : 'Recommended for Xiaomi, Samsung, Oppo & Vivo',
                          actionLabel: _status.isIgnoringBatteryOptimizations
                              ? 'OK'
                              : 'Allow',
                          onAction: _status.isIgnoringBatteryOptimizations
                              ? null
                              : () => AndroidReliabilityService.instance
                                    .requestIgnoreBatteryOptimizations(),
                        ),
                        const AppDivider.soft(),
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: AppButton.secondary(
                            'Send Test Pill Alarm',
                            onPressed: () async {
                              final allowed =
                                  await PermissionGate.ensureNotificationAccess(
                                    context,
                                  );
                              if (!allowed) return;
                              await NotificationService.instance
                                  .sendTestPillAlert();
                              if (context.mounted) {
                                AppToast.show(
                                  context,
                                  'Test pill alarm sent.',
                                );
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  const AppGap.vertical(22),
                  SettingsSection(
                    title: 'DAILY GOALS',
                    subtitle: 'Keep your hydration target in sync.',
                    child: Column(
                      children: [
                        _tile(
                          icon: Icons.water_drop_rounded,
                          tint: AppColors.ice,
                          iconColor: AppColors.waterDeep,
                          title: 'Daily water target',
                          subtitle: 'Your dashboard goal',
                          trailing: AppText.bodySmall.ink.bold(
                            '${store.targetMl} ml',
                          ),
                          onTap: () => _chooseGoal(context, store),
                        ),
                        const AppDivider.soft(),
                        _tile(
                          icon: Icons.straighten_rounded,
                          tint: AppColors.lilac,
                          iconColor: AppColors.mauve,
                          title: 'Water display unit',
                          subtitle: 'Choose how amounts are shown',
                          trailing: ChoicePill(
                            value: isMl ? 'ml' : 'glasses',
                            options: const ['glasses', 'ml'],
                            onChanged: (v) => store.configureWater(
                              unit: v == 'ml' ? 'milliliters' : 'glasses',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const AppGap.vertical(22),
                  SettingsSection(
                    title: 'YOUR DAILY RHYTHM',
                    subtitle: 'Quiet hours follow your sleep schedule.',
                    child: Column(
                      children: [
                        _tile(
                          icon: Icons.wb_sunny_outlined,
                          tint: AppColors.warmTint,
                          iconColor: AppColors.warm,
                          title: 'Wake-up time',
                          subtitle: 'Start of your active day',
                          trailing: TimePill(formatDisplayTime(store.wakeTime)),
                          onTap: () => _pickTime(context, store, wake: true),
                        ),
                        const AppDivider.soft(),
                        _tile(
                          icon: Icons.nights_stay_outlined,
                          tint: AppColors.lilac,
                          iconColor: AppColors.mauve,
                          title: 'Sleep time',
                          subtitle: 'End of your active day',
                          trailing: TimePill(
                            formatDisplayTime(store.sleepTime),
                          ),
                          onTap: () => _pickTime(context, store, wake: false),
                        ),
                      ],
                    ),
                  ),
                  const AppGap.vertical(22),
                  SettingsSection(
                    title: 'REMINDERS',
                    subtitle: 'Choose which nudges you want enabled.',
                    child: Column(
                      children: [
                        _tile(
                          icon: Icons.water_drop_outlined,
                          tint: AppColors.ice,
                          iconColor: AppColors.waterDeep,
                          title: 'Water reminders',
                          subtitle: 'Gentle hydration check-ins',
                          trailing: AppToggle(
                            value: store.preferences['waterReminders'] ?? true,
                            activeColor: AppColors.waterDeep,
                            onChanged: (v) => _toggleReminderPref(
                              store,
                              'waterReminders',
                              v,
                            ),
                          ),
                        ),
                        const AppDivider.soft(),
                        _tile(
                          icon: Icons.timelapse_rounded,
                          tint: AppColors.ice,
                          iconColor: AppColors.waterDeep,
                          title: 'Reminder interval',
                          subtitle:
                              'Every ${store.waterReminderIntervalMinutes} minutes',
                          trailing: CompactDropdown<int>(
                            value: store.waterReminderIntervalMinutes,
                            items: const [45, 60, 90, 120],
                            label: (v) => switch (v) {
                              60 => '1 hour',
                              90 => '1.5 hr',
                              120 => '2 hr',
                              _ => '45 min',
                            },
                            onChanged: (v) => store.updateReminderSettings(
                              waterIntervalMinutes: v,
                            ),
                          ),
                        ),
                        const AppDivider.soft(),
                        _tile(
                          icon: Icons.medication_outlined,
                          tint: AppColors.lilac,
                          iconColor: AppColors.mauve,
                          title: 'Medication reminders',
                          subtitle: 'Scheduled dose notifications',
                          trailing: AppToggle(
                            value:
                                store.preferences['medicineReminders'] ?? true,
                            activeColor: AppColors.mauve,
                            onChanged: (v) => _toggleReminderPref(
                              store,
                              'medicineReminders',
                              v,
                            ),
                          ),
                        ),
                        const AppDivider.soft(),
                        _tile(
                          icon: Icons.monitor_heart_outlined,
                          tint: AppColors.ice,
                          iconColor: AppColors.teal,
                          title: 'Health & BMI insights',
                          subtitle:
                              'Weekly BMI check-in, low-stock & daily summary',
                          trailing: AppToggle(
                            value:
                                store.preferences['healthEngagementReminders'] ??
                                true,
                            activeColor: AppColors.teal,
                            onChanged: (v) => store.setPreference(
                              'healthEngagementReminders',
                              v,
                            ),
                          ),
                        ),
                        const AppDivider.soft(),
                        _tile(
                          icon: Icons.snooze_rounded,
                          tint: AppColors.lilac,
                          iconColor: AppColors.mauve,
                          title: 'Default snooze',
                          subtitle: 'Delay for a reminder',
                          trailing: CompactDropdown<int>(
                            value: store.medicineSnoozeMinutes,
                            items: const [5, 10, 15],
                            label: (v) => '${v}m',
                            onChanged: (v) =>
                                store.updateReminderSettings(snoozeMinutes: v),
                          ),
                        ),
                        const AppDivider.soft(),
                        _tile(
                          icon: Icons.volume_up_outlined,
                          tint: AppColors.lilac,
                          iconColor: AppColors.mauve,
                          title: 'Sound',
                          subtitle: 'Play a reminder sound',
                          trailing: AppToggle(
                            value: store.preferences['sound'] ?? true,
                            onChanged: (v) => store.setPreference('sound', v),
                          ),
                        ),
                        const AppDivider.soft(),
                        _tile(
                          icon: Icons.vibration_rounded,
                          tint: AppColors.lilac,
                          iconColor: AppColors.mauve,
                          title: 'Vibration',
                          subtitle: 'Vibrate with reminders',
                          trailing: AppToggle(
                            value: store.preferences['vibration'] ?? false,
                            onChanged: (v) =>
                                store.setPreference('vibration', v),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const AppGap.vertical(22),
                  SettingsSection(
                    title: 'LOCAL DATA',
                    subtitle: 'Your information stays on this device.',
                    child: Column(
                      children: [
                        _tile(
                          icon: Icons.restart_alt_rounded,
                          tint: AppColors.warmTint,
                          iconColor: AppColors.warm,
                          title: 'Reset today’s progress',
                          subtitle: 'Clear today’s water and taken-dose logs',
                          onTap: () => _resetToday(context, store),
                        ),
                        const AppDivider.soft(),
                        _tile(
                          icon: Icons.delete_forever_outlined,
                          tint: AppColors.dangerTint,
                          iconColor: AppColors.danger,
                          title: 'Clear all app data',
                          subtitle: 'Remove all local records and preferences',
                          titleColor: AppColors.danger,
                          onTap: () => _clearAll(context, store),
                        ),
                      ],
                    ),
                  ),
                  const AppGap.xxl(),
                  Center(
                    child: Column(
                      children: [
                        AppText.overline('HYDRODOSE'),
                        const AppGap.vertical(5),
                        AppText.caption('Version 1.0.0'),
                        const AppGap.vertical(6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.lock_outline_rounded,
                              size: 12,
                              color: AppColors.muted,
                            ),
                            const AppGap.horizontal(5),
                            AppText.caption(
                              '100% Offline  •  Stored locally on device',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ReliabilityRow extends StatelessWidget {
  const _ReliabilityRow({
    required this.icon,
    required this.ok,
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final bool ok;
  final String title;
  final String subtitle;
  final String actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final color = ok ? AppColors.teal : AppColors.warm;
    final tint = ok ? AppColors.ice : AppColors.warmTint;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          AppIcon.box(icon, color: color, background: tint),
          const AppGap.horizontal(12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText.cardTitle(title),
                const AppGap.xs(),
                AppText.caption(subtitle),
              ],
            ),
          ),
          const AppGap.horizontal(8),
          if (onAction != null)
            TextButton(
              onPressed: onAction,
              child: Text(
                actionLabel,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            )
          else
            Icon(Icons.check_circle_rounded, color: color, size: 22),
        ],
      ),
    );
  }
}
