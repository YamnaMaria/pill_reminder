import 'package:flutter/material.dart';
import 'package:pill_reminder/core/l10n/app_strings.dart';
import 'package:pill_reminder/core/state/app_store.dart';
import 'package:pill_reminder/core/theme/index.dart';
import 'package:pill_reminder/core/utils/date_keys.dart';
import 'package:pill_reminder/core/widgets/index.dart';

import '../widgets/profile_controls.dart';

/// Settings surface shared by MainShell tab 4 and the `/settings` route.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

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
      message: 'Today’s water entries and medication taken marks will be cleared. Your medicines, goals and previous days will stay safe.',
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
      message: 'This permanently removes your medicines, water logs, progress history and saved preferences from this device. This cannot be undone.',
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

    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final isMl = store.waterUnit == 'milliliters';

        return ListView(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 132),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText.h1('Your settings'),
                      const AppGap.vertical(5),
                      AppText.caption(
                        'A few thoughtful controls for your daily care.',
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
            const AppGap.vertical(25),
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
                    trailing: TimePill(formatDisplayTime(store.sleepTime)),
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
                      onChanged: (v) =>
                          store.setPreference('waterReminders', v),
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
                      onChanged: (v) =>
                          store.updateReminderSettings(waterIntervalMinutes: v),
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
                      value: store.preferences['medicineReminders'] ?? true,
                      activeColor: AppColors.mauve,
                      onChanged: (v) =>
                          store.setPreference('medicineReminders', v),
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
                      onChanged: (v) => store.setPreference('vibration', v),
                    ),
                  ),
                ],
              ),
            ),
            const AppGap.vertical(22),
            SettingsSection(
              title: 'DEVICE RELIABILITY',
              subtitle: 'Android delivery checks.',
              child: AppCard.soft(
                color: AppColors.ice.withValues(alpha: .55),
                radius: 18,
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.info_outline_rounded,
                      color: AppColors.waterDeep,
                      size: 21,
                    ),
                    const AppGap.horizontal(11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppText.cardTitle('Permission checks not connected'),
                          const AppGap.xs(),
                          AppText.caption(
                            'This project currently has no notification-permission or exact-alarm platform integration. Reminder preferences are saved locally, but this screen cannot verify Android delivery access or open the required system settings yet.',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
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
                  AppText.overline('WELLNEST'),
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
    );
  }
}
