import 'package:pill_reminder/core/utils/date_keys.dart';

import 'notification_ids.dart';
import 'notification_payload.dart';

enum ScheduleDeliveryMode {
  exactAllowWhileIdle,
  alarmClock,
  inexactAllowWhileIdle
}

class ScheduledNotificationSpec {
  const ScheduledNotificationSpec({
    required this.id,
    required this.channelId,
    required this.scheduledAt,
    required this.title,
    required this.body,
    required this.payload,
    required this.deliveryMode,
    this.actions = const [],
  });

  final int id;
  final String channelId;
  final DateTime scheduledAt;
  final String title;
  final String body;
  final NotificationPayload payload;
  final ScheduleDeliveryMode deliveryMode;
  final List<NotificationActionSpec> actions;
}

class NotificationActionSpec {
  const NotificationActionSpec({required this.id, required this.label});
  final String id;
  final String label;
}

class MedicineScheduleInput {
  const MedicineScheduleInput({
    required this.id,
    required this.blockId,
    required this.name,
    required this.dosage,
    required this.times,
    required this.takenSlotsToday,
    required this.skippedSlotsToday,
    this.stock,
    this.isCritical = false,
  });

  final String id;
  final int blockId;
  final String name;
  final String dosage;
  final List<({int hour, int minute})> times;
  final Set<int> takenSlotsToday;
  final Set<int> skippedSlotsToday;
  final int? stock;
  final bool isCritical;
}

class ScheduleEngineInput {
  const ScheduleEngineInput({
    required this.now,
    required this.timezoneName,
    required this.medicines,
    required this.medicineRemindersEnabled,
    required this.waterRemindersEnabled,
    required this.healthEngagementEnabled,
    required this.bmiWeeklyCheckInEnabled,
    required this.waterGoalMetToday,
    required this.waterTargetMl,
    required this.waterGlassMl,
    required this.waterIntervalMinutes,
    required this.wakeTime,
    required this.sleepTime,
    required this.firstLaunchAt,
    required this.lastActiveAt,
    required this.lastWeightLogAt,
    required this.missedYesterdayCount,
    required this.missedSummarySentToday,
    required this.lowStockSentToday,
    this.canScheduleExactAlarms = true,
  });

  final DateTime now;
  final String timezoneName;
  final List<MedicineScheduleInput> medicines;
  final bool medicineRemindersEnabled;
  final bool waterRemindersEnabled;
  final bool healthEngagementEnabled;
  final bool bmiWeeklyCheckInEnabled;
  final bool waterGoalMetToday;
  final int waterTargetMl;
  final int waterGlassMl;
  final int waterIntervalMinutes;
  final String wakeTime;
  final String sleepTime;
  final DateTime firstLaunchAt;
  final DateTime lastActiveAt;
  final DateTime? lastWeightLogAt;
  final int missedYesterdayCount;
  final bool missedSummarySentToday;
  final bool lowStockSentToday;
  final bool canScheduleExactAlarms;
}

class SchedulePlan {
  const SchedulePlan({required this.specs, required this.reconcileHash});

  final List<ScheduledNotificationSpec> specs;
  final String reconcileHash;
}

/// Pure, unit-testable schedule engine.
/// Computes deterministic IDs for:
/// - Water (7 days, inexactAllowWhileIdle, skipping today if 100% goal met)
/// - Pills (14 days, exactAllowWhileIdle / alarmClock, + T+15m & T+45m follow-ups)
/// - Engagement & BMI (IDs 100–9,999 with strict frequency caps)
class ScheduleEngine {
  const ScheduleEngine();

  static const int waterDaysWindow = 7;
  static const int pillDaysWindow = 14;

  static const pillActions = [
    NotificationActionSpec(id: 'pill_taken', label: 'Mark Taken'),
    NotificationActionSpec(id: 'pill_snooze', label: 'Snooze 10m'),
    NotificationActionSpec(id: 'pill_skip', label: 'Skip'),
  ];

  static const waterActions = [
    NotificationActionSpec(id: 'water_add_250', label: '+250ml'),
    NotificationActionSpec(id: 'water_snooze', label: 'Snooze'),
  ];

  SchedulePlan buildPlan(ScheduleEngineInput input) {
    final specs = <ScheduledNotificationSpec>[];
    final today = DateTime(input.now.year, input.now.month, input.now.day);

    if (input.medicineRemindersEnabled) {
      specs.addAll(_buildPillSpecs(input, today));
    }
    if (input.waterRemindersEnabled) {
      specs.addAll(_buildWaterSpecs(input, today));
    }
    if (input.healthEngagementEnabled) {
      specs.addAll(_buildEngagementSpecs(input, today));
    }

    specs.sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    final hash = _computeHash(input, specs);
    return SchedulePlan(specs: specs, reconcileHash: hash);
  }

  List<ScheduledNotificationSpec> _buildPillSpecs(
    ScheduleEngineInput input,
    DateTime today,
  ) {
    final result = <ScheduledNotificationSpec>[];
    for (final med in input.medicines) {
      if (med.times.isEmpty) continue;
      final primaryMode = !input.canScheduleExactAlarms
          ? ScheduleDeliveryMode.inexactAllowWhileIdle
          : (med.isCritical
              ? ScheduleDeliveryMode.alarmClock
              : ScheduleDeliveryMode.exactAllowWhileIdle);
      final followupMode = input.canScheduleExactAlarms
          ? ScheduleDeliveryMode.exactAllowWhileIdle
          : ScheduleDeliveryMode.inexactAllowWhileIdle;

      for (var dayOffset = 0; dayOffset < pillDaysWindow; dayOffset++) {
        final day = today.add(Duration(days: dayOffset));
        final dayStr = dateKey(day);

        for (var slot = 0; slot < med.times.length; slot++) {
          final isResolvedToday = dayOffset == 0 &&
              (med.takenSlotsToday.contains(slot) ||
                  med.skippedSlotsToday.contains(slot));
          if (isResolvedToday) continue;

          final t = med.times[slot];
          final scheduledAt = DateTime(
            day.year,
            day.month,
            day.day,
            t.hour,
            t.minute,
          );

          final payload = NotificationPayload(
            type: 'pill',
            medicineId: med.id,
            blockId: med.blockId,
            slotIndex: slot,
            dayOffset: dayOffset,
            dayKey: dayStr,
            title: med.name,
            isCritical: med.isCritical,
          );

          if (scheduledAt.isAfter(input.now)) {
            result.add(
              ScheduledNotificationSpec(
                id: NotificationIds.pillPrimaryId(
                  blockId: med.blockId,
                  dayOffset: dayOffset,
                  slotIndex: slot,
                ),
                channelId: NotificationIds.channelPillCritical,
                scheduledAt: scheduledAt,
                title: 'Time for ${med.name}',
                body: med.dosage.isNotEmpty
                    ? '${med.dosage} — Tap to mark taken'
                    : 'Tap to mark taken',
                payload: payload,
                deliveryMode: primaryMode,
                actions: pillActions,
              ),
            );
          }

          // T+15m follow-up
          final followup15 = scheduledAt.add(const Duration(minutes: 15));
          if (followup15.isAfter(input.now)) {
            result.add(
              ScheduledNotificationSpec(
                id: NotificationIds.pillFollowupId(
                  blockId: med.blockId,
                  dayOffset: dayOffset,
                  slotIndex: slot,
                  kind: 0,
                ),
                channelId: NotificationIds.channelPillFollowup,
                scheduledAt: followup15,
                title: 'Did you forget your ${med.name}?',
                body: 'Tap to mark taken or snooze.',
                payload: NotificationPayload(
                  type: 'pill_followup',
                  medicineId: med.id,
                  blockId: med.blockId,
                  slotIndex: slot,
                  dayOffset: dayOffset,
                  dayKey: dayStr,
                  title: med.name,
                ),
                deliveryMode: followupMode,
                actions: pillActions,
              ),
            );
          }

          // T+45m final nudge
          final followup45 = scheduledAt.add(const Duration(minutes: 45));
          if (followup45.isAfter(input.now)) {
            result.add(
              ScheduledNotificationSpec(
                id: NotificationIds.pillFollowupId(
                  blockId: med.blockId,
                  dayOffset: dayOffset,
                  slotIndex: slot,
                  kind: 1,
                ),
                channelId: NotificationIds.channelPillFollowup,
                scheduledAt: followup45,
                title: 'Last reminder: ${med.name}',
                body:
                    'Log your ${med.name} dose here before it is marked missed.',
                payload: NotificationPayload(
                  type: 'pill_followup',
                  medicineId: med.id,
                  blockId: med.blockId,
                  slotIndex: slot,
                  dayOffset: dayOffset,
                  dayKey: dayStr,
                  title: med.name,
                ),
                deliveryMode: followupMode,
                actions: pillActions,
              ),
            );
          }
        }
      }
    }
    return result;
  }

  List<ScheduledNotificationSpec> _buildWaterSpecs(
    ScheduleEngineInput input,
    DateTime today,
  ) {
    final result = <ScheduledNotificationSpec>[];
    final wake = _parseHm(input.wakeTime, fallbackHour: 7);
    final sleep = _parseHm(input.sleepTime, fallbackHour: 22);
    final interval = input.waterIntervalMinutes.clamp(30, 240);

    for (var dayOffset = 0; dayOffset < waterDaysWindow; dayOffset++) {
      // Early goal reached: cancel today's remaining slots, keep Days 1-6.
      if (dayOffset == 0 && input.waterGoalMetToday) continue;

      final day = today.add(Duration(days: dayOffset));
      final start = DateTime(day.year, day.month, day.day, wake.$1, wake.$2);
      var end = DateTime(day.year, day.month, day.day, sleep.$1, sleep.$2);
      if (end.isBefore(start)) {
        // Sleep time is after midnight (e.g. wake 07:00, sleep 01:00).
        end = end.add(const Duration(days: 1));
      } else if (end.isAtSameMomentAs(start)) {
        end = start.add(const Duration(hours: 15));
      }

      final dynamicWaterActions = [
        NotificationActionSpec(
          id: 'water_add_250',
          label: '+${input.waterGlassMl} ml',
        ),
        const NotificationActionSpec(id: 'water_snooze', label: 'Snooze'),
      ];

      // First reminder one interval after wake time, up to sleep time.
      var cursor = start.add(Duration(minutes: interval));
      var slotIndex = 0;
      while (!cursor.isAfter(end) && slotIndex < 99) {
        if (cursor.isAfter(input.now)) {
          result.add(
            ScheduledNotificationSpec(
              id: NotificationIds.waterSlotId(
                dayOffset: dayOffset,
                slotIndex: slotIndex,
              ),
              channelId: NotificationIds.channelWaterReminders,
              scheduledAt: cursor,
              title: 'Hydration check-in',
              body: 'Time for a glass of water (+${input.waterGlassMl} ml).',
              payload: NotificationPayload(
                type: 'water',
                dayOffset: dayOffset,
                dayKey: dateKey(day),
                amountMl: input.waterGlassMl,
              ),
              // Always inexactAllowWhileIdle so water never wastes exact-alarm quota.
              deliveryMode: ScheduleDeliveryMode.inexactAllowWhileIdle,
              actions: dynamicWaterActions,
            ),
          );
        }
        cursor = cursor.add(Duration(minutes: interval));
        slotIndex++;
      }
    }
    return result;
  }

  List<ScheduledNotificationSpec> _buildEngagementSpecs(
    ScheduleEngineInput input,
    DateTime today,
  ) {
    final result = <ScheduledNotificationSpec>[];
    final wake = _parseHm(input.wakeTime, fallbackHour: 8);

    // 1. Starter onboarding nudges if no medicines and water reminders not yet used
    final hasAnyMedicines = input.medicines.isNotEmpty;
    if (!hasAnyMedicines && !input.waterRemindersEnabled) {
      final nudgeOffsets = [
        (id: NotificationIds.onboardingNudge24h, hours: 24),
        (id: NotificationIds.onboardingNudgeDay3, hours: 72),
        (id: NotificationIds.onboardingNudgeDay7, hours: 168),
      ];
      for (final nudge in nudgeOffsets) {
        final at = input.firstLaunchAt.add(Duration(hours: nudge.hours));
        if (at.isAfter(input.now)) {
          result.add(
            ScheduledNotificationSpec(
              id: nudge.id,
              channelId: NotificationIds.channelHealthEngagement,
              scheduledAt: at,
              title: 'Set up your daily care routine',
              body:
                  'Set your first pill or water reminder so you never miss a dose.',
              payload: const NotificationPayload(type: 'engagement'),
              deliveryMode: ScheduleDeliveryMode.inexactAllowWhileIdle,
            ),
          );
        }
      }
    }

    // 2. Inactivity nudges (3d, 7d, 14d from lastActiveAt, then auto-pause)
    final inactivitySteps = [
      (id: NotificationIds.inactivityDay3, days: 3),
      (id: NotificationIds.inactivityDay7, days: 7),
      (id: NotificationIds.inactivityDay14, days: 14),
    ];
    for (final step in inactivitySteps) {
      final at = input.lastActiveAt.add(Duration(days: step.days));
      final atMorning = DateTime(at.year, at.month, at.day, 10, 0);
      if (atMorning.isAfter(input.now)) {
        result.add(
          ScheduledNotificationSpec(
            id: step.id,
            channelId: NotificationIds.channelHealthEngagement,
            scheduledAt: atMorning,
            title: 'Check your health routine',
            body:
                "Haven't seen you in ${step.days} days—check your medicine & water progress.",
            payload: const NotificationPayload(type: 'engagement'),
            deliveryMode: ScheduleDeliveryMode.inexactAllowWhileIdle,
          ),
        );
      }
    }

    // 3. Missed multiple doses summary (next morning once/day)
    if (input.missedYesterdayCount >= 2 && !input.missedSummarySentToday) {
      final morning = DateTime(
        today.year,
        today.month,
        today.day,
        wake.$1,
        wake.$2,
      ).add(const Duration(minutes: 15));
      if (morning.isAfter(input.now)) {
        result.add(
          ScheduledNotificationSpec(
            id: NotificationIds.missedSummaryMorning,
            channelId: NotificationIds.channelHealthEngagement,
            scheduledAt: morning,
            title: 'Yesterday’s dose summary',
            body:
                'You missed ${input.missedYesterdayCount} doses yesterday. Review and adjust your schedule.',
            payload: const NotificationPayload(type: 'missed_summary'),
            deliveryMode: ScheduleDeliveryMode.inexactAllowWhileIdle,
          ),
        );
      }
    }

    // 4. Weekly BMI / Weight Check-In (never daily!)
    if (input.bmiWeeklyCheckInEnabled) {
      final anchor = input.lastWeightLogAt ?? input.firstLaunchAt;
      var nextBmi = DateTime(
        anchor.year,
        anchor.month,
        anchor.day,
        10,
        0,
      ).add(const Duration(days: 7));
      if (!nextBmi.isAfter(input.now)) {
        nextBmi = DateTime(
          today.year,
          today.month,
          today.day,
          10,
          0,
        ).add(const Duration(days: 7));
      }
      result.add(
        ScheduledNotificationSpec(
          id: NotificationIds.bmiWeeklyCheckIn,
          channelId: NotificationIds.channelHealthEngagement,
          scheduledAt: nextBmi,
          title: 'Weekly health check-in',
          body: 'Update your weight to keep your BMI & water goal accurate.',
          payload: const NotificationPayload(type: 'bmi_checkin'),
          deliveryMode: ScheduleDeliveryMode.inexactAllowWhileIdle,
        ),
      );
    }

    // 5. Low-stock pill alert (<= 5 pills/days left, max once/day)
    if (!input.lowStockSentToday) {
      final lowMeds = input.medicines
          .where((m) => m.stock != null && m.stock! > 0 && m.stock! <= 5)
          .toList();
      if (lowMeds.isNotEmpty) {
        final first = lowMeds.first;
        final at = DateTime(
          today.year,
          today.month,
          today.day,
          wake.$1,
          wake.$2,
        ).add(const Duration(minutes: 30));
        final fireAt = at.isAfter(input.now)
            ? at
            : input.now.add(const Duration(minutes: 2));
        result.add(
          ScheduledNotificationSpec(
            id: NotificationIds.lowStockAlert,
            channelId: NotificationIds.channelHealthEngagement,
            scheduledAt: fireAt,
            title: 'Running low on ${first.name}',
            body: '${first.stock} left. Time to refill!',
            payload: NotificationPayload(
              type: 'low_stock',
              medicineId: first.id,
            ),
            deliveryMode: ScheduleDeliveryMode.inexactAllowWhileIdle,
          ),
        );
      }
    }

    // 6. Morning Daily Overview (next wakeTime)
    final totalDoses = input.medicines.fold<int>(
      0,
      (sum, m) => sum + m.times.length,
    );
    if (totalDoses > 0 || input.waterRemindersEnabled) {
      var nextMorning = DateTime(
        today.year,
        today.month,
        today.day,
        wake.$1,
        wake.$2,
      );
      if (!nextMorning.isAfter(input.now)) {
        nextMorning = nextMorning.add(const Duration(days: 1));
      }
      final liters = (input.waterTargetMl / 1000).toStringAsFixed(1);
      result.add(
        ScheduledNotificationSpec(
          id: NotificationIds.morningDailyOverview,
          channelId: NotificationIds.channelHealthEngagement,
          scheduledAt: nextMorning,
          title: 'Good morning — Today’s plan',
          body:
              '$totalDoses ${totalDoses == 1 ? 'pill' : 'pills'} scheduled • Water goal ${liters}L.',
          payload: const NotificationPayload(type: 'daily_overview'),
          deliveryMode: ScheduleDeliveryMode.inexactAllowWhileIdle,
        ),
      );
    }

    return result;
  }

  String _computeHash(
    ScheduleEngineInput input,
    List<ScheduledNotificationSpec> specs,
  ) {
    final buf = StringBuffer()
      ..write(dateKey(input.now))
      ..write('|')
      ..write(input.timezoneName)
      ..write('|')
      ..write(input.waterGoalMetToday)
      ..write('|')
      ..write(input.canScheduleExactAlarms)
      ..write('|')
      ..write(input.medicineRemindersEnabled)
      ..write('|')
      ..write(input.waterRemindersEnabled)
      ..write('|')
      ..write(input.waterTargetMl)
      ..write('|')
      ..write(input.waterGlassMl)
      ..write('|')
      ..write(input.waterIntervalMinutes)
      ..write('|')
      ..write(input.wakeTime)
      ..write('|')
      ..write(input.sleepTime)
      ..write('|')
      ..write(input.healthEngagementEnabled)
      ..write('|')
      ..write(input.bmiWeeklyCheckInEnabled)
      ..write('|')
      ..write(specs.length);

    for (final s in specs) {
      buf
        ..write(';')
        ..write(s.id)
        ..write('@')
        ..write(s.scheduledAt.millisecondsSinceEpoch)
        ..write(':')
        ..write(s.deliveryMode.index);
    }
    return buf.toString();
  }

  (int, int) _parseHm(String raw, {required int fallbackHour}) {
    final parts = raw.split(':');
    final h = int.tryParse(parts.first) ?? fallbackHour;
    final m = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    return (h.clamp(0, 23), m.clamp(0, 59));
  }
}
