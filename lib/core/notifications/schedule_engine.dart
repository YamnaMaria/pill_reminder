import 'package:pill_reminder/core/utils/date_keys.dart';

import 'notification_ids.dart';
import 'notification_payload.dart';
import 'package:pill_reminder/features/water/domain/hydration_schedule.dart';

enum ScheduleDeliveryMode {
  exactAllowWhileIdle,
  alarmClock,
  inexactAllowWhileIdle,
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
  const NotificationActionSpec({
    required this.id,
    required this.label,
    this.showsUserInterface = false,
  });

  final String id;
  final String label;
  final bool showsUserInterface;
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
    this.mutedWaterSlots = const {},
    this.waterMutedToday = false,
    this.waterUnit = 'glasses',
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
  final Set<String> mutedWaterSlots;
  final bool waterMutedToday;
  final String waterUnit;
}

class SchedulePlan {
  const SchedulePlan({
    required this.specs,
    required this.reconcileHash,
  });

  final List<ScheduledNotificationSpec> specs;
  final String reconcileHash;
}

/// Pure, unit-testable schedule engine.
///
/// Computes deterministic IDs for:
/// - Water: 7 days, inexactAllowWhileIdle.
/// - Pills: 14 days, exactAllowWhileIdle / alarmClock, with follow-ups.
/// - Engagement and BMI reminders.
class ScheduleEngine {
  const ScheduleEngine();

  static const int waterDaysWindow = 7;
  static const int pillDaysWindow = 14;

  static const pillActions = [
    NotificationActionSpec(
      id: 'pill_taken',
      label: 'Mark Taken',
    ),
    NotificationActionSpec(
      id: 'pill_snooze',
      label: 'Snooze 10m',
    ),
    NotificationActionSpec(
      id: 'pill_skip',
      label: 'Skip',
    ),
  ];

  // Kept for compatibility with any existing references.
  // Water reminders created by the engine use unit-aware actions instead.
  static const waterActions = [
    NotificationActionSpec(
      id: 'water_add_250',
      label: '+250ml',
    ),
    NotificationActionSpec(
      id: 'water_snooze',
      label: 'Snooze',
    ),
  ];

  static const lowStockActions = [
    NotificationActionSpec(
      id: 'open_low_stock',
      label: 'View Medicine',
      showsUserInterface: true,
    ),
  ];

  static const bmiActions = [
    NotificationActionSpec(
      id: 'open_bmi',
      label: 'Log Weight',
      showsUserInterface: true,
    ),
  ];

  static const missedSummaryActions = [
    NotificationActionSpec(
      id: 'open_missed_summary',
      label: 'Review Doses',
      showsUserInterface: true,
    ),
  ];

  static const dailyOverviewActions = [
    NotificationActionSpec(
      id: 'open_today',
      label: 'View Today',
      showsUserInterface: true,
    ),
  ];

  static const engagementActions = [
    NotificationActionSpec(
      id: 'open_engagement',
      label: 'Open App',
      showsUserInterface: true,
    ),
  ];

  SchedulePlan buildPlan(ScheduleEngineInput input) {
    final specs = <ScheduledNotificationSpec>[];
    final today = DateTime(
      input.now.year,
      input.now.month,
      input.now.day,
    );

    if (input.medicineRemindersEnabled) {
      specs.addAll(_buildPillSpecs(input, today));
    }

    if (input.waterRemindersEnabled) {
      specs.addAll(_buildWaterSpecs(input));
    }

    if (input.healthEngagementEnabled) {
      specs.addAll(_buildEngagementSpecs(input, today));
    }

    specs.sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));

    final hash = _computeHash(input, specs);

    return SchedulePlan(
      specs: specs,
      reconcileHash: hash,
    );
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

          final time = med.times[slot];

          final scheduledAt = DateTime(
            day.year,
            day.month,
            day.day,
            time.hour,
            time.minute,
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
                title: 'Time for your medicine',
                body: med.dosage.isNotEmpty
                    ? '${med.name} • ${med.dosage}. Tap to record your dose.'
                    : '${med.name}. Tap to record your dose.',
                payload: payload,
                deliveryMode: primaryMode,
                actions: pillActions,
              ),
            );
          }

          // T+15m follow-up.
          final followup15 = scheduledAt.add(
            const Duration(minutes: 15),
          );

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
                title: 'Did you take ${med.name}?',
                body:
                    'Your dose is still waiting to be logged. Update your medicine record when ready.',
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

          // T+45m final nudge.
          final followup45 = scheduledAt.add(
            const Duration(minutes: 45),
          );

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
                title: 'Reminder: ${med.name}',
                body:
                    'Your scheduled dose has not been recorded yet. Please update your dose status.',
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

  String _waterAmountLabel(ScheduleEngineInput input) {
    return input.waterUnit == 'glasses'
        ? '1 glass'
        : '${input.waterGlassMl} ml';
  }

  List<ScheduledNotificationSpec> _buildWaterSpecs(
    ScheduleEngineInput input,
  ) {
    final result = <ScheduledNotificationSpec>[];

    final slots = HydrationSchedule.generate(
      now: input.now,
      wakeTime: input.wakeTime,
      sleepTime: input.sleepTime,
      intervalMinutes: input.waterIntervalMinutes,
      mutedSlots: input.mutedWaterSlots,
      goalMetToday: input.waterGoalMetToday || input.waterMutedToday,
    );

    for (final slot in slots) {
      result.add(
        ScheduledNotificationSpec(
          id: slot.id,
          channelId: NotificationIds.channelWaterReminders,
          scheduledAt: slot.time,
          title: 'Time for a little hydration',
          body:
              'Add ${_waterAmountLabel(input)} to keep your daily goal on track.',
          payload: NotificationPayload(
            type: 'water',
            dayOffset: slot.dayOffset,
            dayKey: dateKey(slot.time),
            amountMl: input.waterGlassMl,
          ),
          deliveryMode: ScheduleDeliveryMode.inexactAllowWhileIdle,
          actions: [
            NotificationActionSpec(
              id: 'water_add_250',
              label: input.waterUnit == 'glasses'
                  ? '+1 Glass'
                  : '+${input.waterGlassMl} ml',
            ),
            const NotificationActionSpec(
              id: 'water_snooze',
              label: 'Snooze 20m',
            ),
          ],
        ),
      );
    }

    return result;
  }

  List<ScheduledNotificationSpec> _buildEngagementSpecs(
    ScheduleEngineInput input,
    DateTime today,
  ) {
    final result = <ScheduledNotificationSpec>[];
    final wake = _parseHm(input.wakeTime, fallbackHour: 8);

    // 1. Starter onboarding nudges.
    final hasAnyMedicines = input.medicines.isNotEmpty;

    if (!hasAnyMedicines && !input.waterRemindersEnabled) {
      final nudgeOffsets = [
        (id: NotificationIds.onboardingNudge24h, hours: 24),
        (id: NotificationIds.onboardingNudgeDay3, hours: 72),
        (id: NotificationIds.onboardingNudgeDay7, hours: 168),
      ];

      for (final nudge in nudgeOffsets) {
        final at = input.firstLaunchAt.add(
          Duration(hours: nudge.hours),
        );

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
              actions: engagementActions,
            ),
          );
        }
      }
    }

    // 2. Inactivity nudges.
    final inactivitySteps = [
      (id: NotificationIds.inactivityDay3, days: 3),
      (id: NotificationIds.inactivityDay7, days: 7),
      (id: NotificationIds.inactivityDay14, days: 14),
    ];

    for (final step in inactivitySteps) {
      final at = input.lastActiveAt.add(
        Duration(days: step.days),
      );

      final atMorning = DateTime(
        at.year,
        at.month,
        at.day,
        10,
        0,
      );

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
            actions: engagementActions,
          ),
        );
      }
    }

    // 3. Missed multiple doses summary.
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
            payload: const NotificationPayload(
              type: 'missed_summary',
            ),
            deliveryMode: ScheduleDeliveryMode.inexactAllowWhileIdle,
            actions: missedSummaryActions,
          ),
        );
      }
    }

    // 4. Weekly BMI / Weight Check-In.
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
          title: 'Your weekly health check-in',
          body:
              'Ready to update your weight? Keep your health records up to date.',
          payload: const NotificationPayload(type: 'bmi_checkin'),
          deliveryMode: ScheduleDeliveryMode.inexactAllowWhileIdle,
          actions: bmiActions,
        ),
      );
    }

    // 5. Low-stock pill alert.
    if (!input.lowStockSentToday) {
      final lowMeds = input.medicines
          .where(
            (medicine) =>
                medicine.stock != null &&
                medicine.stock! > 0 &&
                medicine.stock! <= 5,
          )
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
            body:
                '${first.stock} remaining. Check your medicine stock before your next refill.',
            payload: NotificationPayload(
              type: 'low_stock',
              medicineId: first.id,
            ),
            deliveryMode: ScheduleDeliveryMode.inexactAllowWhileIdle,
            actions: lowStockActions,
          ),
        );
      }
    }

    // 6. Morning Daily Overview.
    final totalDoses = input.medicines.fold<int>(
      0,
      (sum, medicine) => sum + medicine.times.length,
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
        nextMorning = nextMorning.add(
          const Duration(days: 1),
        );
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
          payload: const NotificationPayload(
            type: 'daily_overview',
          ),
          deliveryMode: ScheduleDeliveryMode.inexactAllowWhileIdle,
          actions: dailyOverviewActions,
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
      ..write(input.mutedWaterSlots.toList()..sort())
      ..write(input.waterMutedToday)
      ..write('|')
      ..write(input.waterUnit)
      ..write('|')
      ..write(input.healthEngagementEnabled)
      ..write('|')
      ..write(input.bmiWeeklyCheckInEnabled)
      ..write('|')
      ..write(specs.length);

    for (final spec in specs) {
      buf
        ..write(';')
        ..write(spec.id)
        ..write('@')
        ..write(spec.scheduledAt.millisecondsSinceEpoch)
        ..write(':')
        ..write(spec.deliveryMode.index)
        ..write(':')
        ..write(spec.title)
        ..write(':')
        ..write(spec.body)
        ..write(':')
        ..write(spec.payload.encode())
        ..write(':')
        ..write(
          spec.actions
              .map(
                (action) =>
                    '${action.id}=${action.label}:${action.showsUserInterface}',
              )
              .join(','),
        );
    }

    return buf.toString();
  }

  (int, int) _parseHm(
    String raw, {
    required int fallbackHour,
  }) {
    final parts = raw.split(':');
    final hour = int.tryParse(parts.first) ?? fallbackHour;
    final minute = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;

    return (
      hour.clamp(0, 23),
      minute.clamp(0, 59),
    );
  }
}
