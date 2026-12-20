import 'package:flutter/material.dart';
import 'package:pill_reminder/core/state/app_store.dart';
import 'package:pill_reminder/core/theme/index.dart';
import 'package:pill_reminder/core/widgets/index.dart';
import 'package:pill_reminder/core/utils/date_keys.dart';

import '../../domain/hydration_schedule.dart';

class WaterScheduleScreen extends StatelessWidget {
  const WaterScheduleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        backgroundColor: AppColors.canvas,
        surfaceTintColor: AppColors.transparent,
        title: AppText.title('Scheduled Reminders'),
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final now = DateTime.now();
          final allSlots = HydrationSchedule.todaySlots(
            now: now,
            wakeTime: store.wakeTime,
            sleepTime: store.sleepTime,
            intervalMinutes: store.waterReminderIntervalMinutes,
          );
          final goalMet = store.targetMl > 0 && store.waterMl >= store.targetMl;
          final todayMuted = store.muteWaterTodayDate == dateKey(now);
          final futureSlots = allSlots.where((slot) => slot.isAfter(now)).toList();
          final permanentlyMutedFuture = futureSlots.where((slot) =>
              store.mutedWaterSlots.contains(
                '${slot.hour.toString().padLeft(2, '0')}:${slot.minute.toString().padLeft(2, '0')}',
              )).length;
          final muted = todayMuted
              ? futureSlots.length
              : permanentlyMutedFuture;
          final active = goalMet || todayMuted
              ? 0
              : futureSlots.length - permanentlyMutedFuture;
          final upcomingSlots = (goalMet || todayMuted ? <DateTime>[] : allSlots).where((slot) =>
              slot.isAfter(now) &&
              !store.mutedWaterSlots.contains(
                '${slot.hour.toString().padLeft(2, '0')}:${slot.minute.toString().padLeft(2, '0')}',
              )).toList();
          final upcoming = upcomingSlots.isEmpty ? null : upcomingSlots.first;
          final window = '${formatDisplayTime(store.wakeTime)} – ${formatDisplayTime(store.sleepTime)}';
          return AppPadding.screen(
            child: ListView(
              children: [
                AppText.bodySmall.muted('Active window: $window · Every ${store.waterReminderIntervalMinutes} minutes'),
                const AppGap.lg(),
                AppCard.luxe(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText.label.mauve.heavy('TODAY’S SCHEDULE'),
                      const AppGap.md(),
                      Row(
                        children: [
                          Expanded(child: _Metric(value: '${allSlots.length}', label: 'Total slots')),
                          Expanded(child: _Metric(value: '$active', label: 'Active')),
                          Expanded(child: _Metric(value: '$muted', label: 'Muted')),
                        ],
                      ),
                      const AppGap.md(),
                      AppText.bodySmall.ink(
                        goalMet
                            ? 'Daily goal completed. All remaining reminders for today have stopped.'
                            : todayMuted
                                ? 'Reminders are temporarily muted for today.'
                                : upcoming == null
                                    ? 'No more reminders are scheduled for today.'
                                    : 'Next reminder: ${TimeOfDay.fromDateTime(upcoming!).format(context)}',
                      ),
                    ],
                  ),
                ),
                const AppGap.lg(),
                Row(
                  children: [
                    Expanded(
                      child: AppButton.outline(
                        todayMuted ? 'Unmute Today' : 'Mute Today',
                        expand: true,
                        onPressed: () async {
                          await store.muteWaterToday(!todayMuted);
                          if (context.mounted) {
                            AppToast.success(context, todayMuted
                                ? 'Today’s reminders resumed.'
                                : 'Reminders muted for today.');
                          }
                        },
                      ),
                    ),
                    const AppGap.horizontal(10),
                    AppButton.icon(
                      Icons.restart_alt_rounded,
                      tooltip: 'Restore default schedule',
                      onPressed: () async {
                        await store.restoreWaterScheduleDefaults();
                        if (context.mounted) {
                          AppToast.success(context, 'Default schedule restored.');
                        }
                      },
                    ),
                  ],
                ),
                const AppGap.xl(),
                const AppSectionHeader('Generated reminder slots'),
                AppCard.luxe(
                  child: allSlots.isEmpty
                      ? const AppEmptyState(
                          icon: Icons.notifications_off_outlined,
                          title: 'No reminder slots',
                          message: 'Adjust your active window or interval in Water Settings.',
                        )
                      : Column(
                          children: allSlots.asMap().entries.map((entry) {
                            final slot = entry.value;
                            final slotKey = HydrationSchedule.keyFor(slot);
                            return Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (entry.key > 0)
                                  const AppDivider(height: 16),
                                _ReminderRow(
                                  time: slot,
                                  muted: store.mutedWaterSlots.contains(slotKey),
                                  goalMet: goalMet,
                                  temporarilyMuted: todayMuted,
                                  onChanged: (value) async {
                                    await store.setMutedWaterSlot(slotKey, value);
                                    if (context.mounted) {
                                      AppToast.success(context, value
                                          ? 'Reminder muted across your schedule.'
                                          : 'Reminder unmuted across your schedule.');
                                    }
                                  },
                                ),
                              ],
                            );
                          }).toList(),
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.value, required this.label});
  final String value;
  final String label;
  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText.title.primary(value, size: 22),
          AppText.caption(label, color: AppColors.muted),
        ],
      );
}

class _ReminderRow extends StatelessWidget {
  const _ReminderRow({
    required this.time,
    required this.muted,
    required this.goalMet,
    required this.temporarilyMuted,
    required this.onChanged,
  });
  final DateTime time;
  final bool muted;
  final bool goalMet;
  final bool temporarilyMuted;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final status = time.isBefore(now)
        ? 'Sent'
        : goalMet
            ? 'Goal Met'
            : muted
                ? 'Muted'
                : temporarilyMuted
                    ? 'Muted Today'
                    : 'Scheduled';
    final canToggle = !goalMet && !temporarilyMuted && time.isAfter(now);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText.body.ink.bold(TimeOfDay.fromDateTime(time).format(context)),
              AppText.caption(status, color: muted ? AppColors.muted : AppColors.primary),
            ],
          ),
        ),
        AppToggle(
          value: !muted,
          onChanged: canToggle ? (value) => onChanged(!value) : null,
        ),
      ],
    );
  }
}
