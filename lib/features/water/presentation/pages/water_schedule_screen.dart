
import 'package:flutter/material.dart';
import 'package:pill_reminder/core/state/app_store.dart';
import 'package:pill_reminder/core/theme/index.dart';
import 'package:pill_reminder/core/widgets/index.dart';
import 'package:pill_reminder/core/utils/date_keys.dart';
import 'package:pill_reminder/features/water/index.dart';
import 'package:pill_reminder/features/water/presentation/widgets/water_settings_dialog.dart';


class WaterScheduleScreen extends StatelessWidget {
  const WaterScheduleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    Future<void> _showWaterSettings(BuildContext context) async {
      final tracker = WaterTracker.instance;

      final saved = await AppDialog.show<bool>(
        context,
        barrierDismissible: false,
        builder: (_) => WaterSettingsDialog(
          tracker: tracker,
        ),
      );

      if (saved == true) {
        AppStore.instance.notifyUpdated();
      }
    }

    final store = AppStore.instance;

    return Scaffold(
      backgroundColor: AppColors.canvas,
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

          final goalMet =
              store.targetMl > 0 && store.waterMl >= store.targetMl;

          final todayMuted =
              store.muteWaterTodayDate == dateKey(now);

          final futureSlots =
          allSlots.where((slot) => slot.isAfter(now)).toList();

          final permanentlyMutedFuture = futureSlots.where((slot) {
            return store.mutedWaterSlots.contains(
              HydrationSchedule.keyFor(slot),
            );
          }).length;

          final muted = todayMuted
              ? futureSlots.length
              : permanentlyMutedFuture;

          final active = goalMet || todayMuted
              ? 0
              : futureSlots.length - permanentlyMutedFuture;

          final upcomingSlots = (goalMet || todayMuted
              ? <DateTime>[]
              : allSlots)
              .where((slot) =>
          slot.isAfter(now) &&
              !store.mutedWaterSlots.contains(
                HydrationSchedule.keyFor(slot),
              ))
              .toList();

          final upcoming =
          upcomingSlots.isEmpty ? null : upcomingSlots.first;

          final window =
              '${formatDisplayTime(store.wakeTime)} – '
              '${formatDisplayTime(store.sleepTime)}';

          return AppPadding.screen(
            child: ListView(
              children: [
                // PAGE INTRO
                AppPageHeader(
                  title: 'Reminder Schedule',
                  subtitle: 'Manage your hydration reminders.',
                  compact: true,
                  showBackButton: true,
                  actionIcon: Icons.settings,
                  onAction: () => _showWaterSettings(context),
                ),


                const AppGap.lg(),

                // NEXT REMINDER CARD
                _NextReminderCard(
                  upcoming: upcoming,
                  goalMet: goalMet,
                  todayMuted: todayMuted,
                ),

                const AppGap.lg(),

                // SCHEDULE OVERVIEW
                AppCard.luxe(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          AppIcon(
                            Icons.calendar_month_rounded,
                            color: AppColors.primary,
                          ),
                          const AppGap.horizontal(8),
                          Expanded(
                            child: AppText.body.ink.bold(
                              'Today\'s overview',
                            ),
                          ),
                          AppBadge(
                            label: todayMuted
                                ? 'Paused'
                                : goalMet
                                ? 'Completed'
                                : 'Active',
                          ),
                        ],
                      ),

                      const AppGap.lg(),

                      Row(
                        children: [
                          Expanded(
                            child: _Metric(
                              value: '${allSlots.length}',
                              label: 'Total',
                              icon: Icons.notifications_outlined,
                            ),
                          ),
                          Expanded(
                            child: _Metric(
                              value: '$active',
                              label: 'Active',
                              icon: Icons.notifications_active_outlined,
                            ),
                          ),
                          Expanded(
                            child: _Metric(
                              value: '$muted',
                              label: 'Muted',
                              icon: Icons.notifications_off_outlined,
                            ),
                          ),
                        ],
                      ),

                      const AppGap.lg(),
                      const AppDivider(),

                      const AppGap.md(),

                      Row(
                        children: [
                          AppIcon(
                            Icons.wb_sunny_outlined,
                            color: AppColors.primary,
                          ),
                          const AppGap.horizontal(8),
                          Expanded(
                            child: AppText.bodySmall.muted(
                              'Active window',
                            ),
                          ),
                          AppText.bodySmall.ink.bold(window),
                        ],
                      ),

                      const AppGap.sm(),

                      Row(
                        children: [
                          AppIcon(
                            Icons.schedule_rounded,
                            color: AppColors.primary,
                          ),
                          const AppGap.horizontal(8),
                          Expanded(
                            child: AppText.bodySmall.muted(
                              'Reminder interval',
                            ),
                          ),
                          AppText.bodySmall.ink.bold(
                            'Every ${store.waterReminderIntervalMinutes} min',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const AppGap.lg(),

                // ACTIONS
                Row(
                  children: [
                    Expanded(
                      child: AppButton.primary(
                        todayMuted ? 'Resume reminders' : 'Mute today',
                        expand: true,
                        onPressed: () async {
                          await store.muteWaterToday(!todayMuted);

                          if (context.mounted) {
                            AppToast.success(
                              context,
                              todayMuted
                                  ? 'Today\'s reminders resumed.'
                                  : 'Reminders muted for today.',
                            );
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
                          AppToast.success(
                            context,
                            'Default schedule restored.',
                          );
                        }
                      },
                    ),
                  ],
                ),

                const AppGap.xl(),

                // TIMELINE HEADER
                AppSectionHeader(
                  'Reminder timeline',
                  subtitle: '${allSlots.length} reminders generated today',
                ),

                const AppGap.sm(),

                if (allSlots.isEmpty)
                  AppCard.luxe(
                    child: const AppEmptyState(
                      icon: Icons.water_drop_outlined,
                      title: 'No reminders scheduled',
                      message:
                      'Adjust your active window or reminder interval in Water Settings.',
                    ),
                  )
                else
                  AppCard.luxe(
                    child: Column(
                      children: allSlots.asMap().entries.map((entry) {
                        final slot = entry.value;
                        final slotKey = HydrationSchedule.keyFor(slot);

                        final isMuted =
                        store.mutedWaterSlots.contains(slotKey);

                        final isPast = !slot.isAfter(now);

                        final isNext =
                            upcoming != null && slot == upcoming;

                        return Column(
                          children: [
                            _TimelineReminderRow(
                              time: slot,
                              isPast: isPast,
                              isMuted: isMuted,
                              isNext: isNext,
                              goalMet: goalMet,
                              temporarilyMuted: todayMuted,
                              onChanged: (value) async {
                                await store.setMutedWaterSlot(
                                  slotKey,
                                  value,
                                );

                                if (context.mounted) {
                                  AppToast.success(
                                    context,
                                    value
                                        ? 'Reminder muted across your schedule.'
                                        : 'Reminder unmuted across your schedule.',
                                  );
                                }
                              },
                            ),

                            if (entry.key != allSlots.length - 1)
                              const AppDivider(),
                          ],
                        );
                      }).toList(),
                    ),
                  ),

                const AppGap.xl(),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _NextReminderCard extends StatelessWidget {
  const _NextReminderCard({
    required this.upcoming,
    required this.goalMet,
    required this.todayMuted,
  });

  final DateTime? upcoming;
  final bool goalMet;
  final bool todayMuted;

  @override
  Widget build(BuildContext context) {
    final message = goalMet
        ? 'You have completed your daily hydration goal.'
        : todayMuted
        ? 'Your reminders are paused for today.'
        : upcoming == null
        ? 'You have no more reminders today.'
        : 'Your next hydration reminder is coming up.';

    return AppCard.luxe(
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(
              Icons.water_drop_rounded,
              color: AppColors.primary,
              size: 27,
            ),
          ),

          const AppGap.horizontal(14),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText.bodySmall.mauve.heavy(
                  goalMet || todayMuted || upcoming == null
                      ? 'REMINDER STATUS'
                      : 'UP NEXT',
                ),

                const AppGap.xs(),

                AppText.title.ink(
                  upcoming == null
                      ? goalMet
                      ? 'Goal completed'
                      : todayMuted
                      ? 'Reminders paused'
                      : 'All caught up'
                      : TimeOfDay.fromDateTime(upcoming!).format(context),
                  size: 22,
                ),

                const AppGap.xs(),

                AppText.caption(
                  message,
                  color: AppColors.muted,
                ),
              ],
            ),
          ),

          if (upcoming != null && !goalMet && !todayMuted)
            Icon(
              Icons.arrow_forward_ios_rounded,
              size: 15,
              color: AppColors.primary,
            ),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.value,
    required this.label,
    required this.icon,
  });

  final String value;
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          color: AppColors.primary,
          size: 19,
        ),

        const AppGap.sm(),

        AppText.title.primary(
          value,
          size: 25,
        ),

        AppText.caption(
          label,
          color: AppColors.muted,
        ),
      ],
    );
  }
}

class _TimelineReminderRow extends StatelessWidget {
  const _TimelineReminderRow({
    required this.time,
    required this.isPast,
    required this.isMuted,
    required this.isNext,
    required this.goalMet,
    required this.temporarilyMuted,
    required this.onChanged,
  });

  final DateTime time;
  final bool isPast;
  final bool isMuted;
  final bool isNext;
  final bool goalMet;
  final bool temporarilyMuted;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final canToggle =
        !isPast &&
            !goalMet &&
            !temporarilyMuted;

    final status = isPast
        ? 'Sent'
        : goalMet
        ? 'Goal met'
        : temporarilyMuted
        ? 'Muted today'
        : isMuted
        ? 'Muted'
        : isNext
        ? 'Next reminder'
        : 'Scheduled';

    final statusColor = isNext
        ? AppColors.primary
        : isMuted || temporarilyMuted
        ? AppColors.muted
        : isPast
        ? AppColors.muted
        : AppColors.primary;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: isNext
                  ? AppColors.primary.withValues(alpha: 0.12)
                  : AppColors.canvas,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              isPast
                  ? Icons.check_rounded
                  : Icons.water_drop_outlined,
              size: 19,
              color: statusColor,
            ),
          ),

          const AppGap.horizontal(12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText.body.ink.bold(
                  TimeOfDay.fromDateTime(time).format(context),
                ),

                const AppGap.xs(),

                AppText.caption(
                  status,
                  color: statusColor,
                ),
              ],
            ),
          ),

          AppToggle(
            value: !isMuted,
            onChanged: canToggle
                ? (value) => onChanged(!value)
                : null,
          ),
        ],
      ),
    );
  }
}
