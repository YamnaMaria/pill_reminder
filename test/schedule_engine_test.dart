import 'package:flutter_test/flutter_test.dart';
import 'package:pill_reminder/core/notifications/notification_ids.dart';
import 'package:pill_reminder/core/notifications/schedule_engine.dart';

void main() {
  const engine = ScheduleEngine();

  ScheduleEngineInput baseInput({
    DateTime? now,
    String timezoneName = 'Asia/Karachi',
    bool waterGoalMetToday = false,
    bool canScheduleExactAlarms = true,
    List<MedicineScheduleInput> medicines = const [],
  }) {
    final ts = now ?? DateTime(2026, 12, 20, 8, 0);
    return ScheduleEngineInput(
      now: ts,
      timezoneName: timezoneName,
      medicines: medicines,
      medicineRemindersEnabled: true,
      waterRemindersEnabled: true,
      healthEngagementEnabled: true,
      bmiWeeklyCheckInEnabled: true,
      waterGoalMetToday: waterGoalMetToday,
      waterTargetMl: 2500,
      waterGlassMl: 250,
      waterIntervalMinutes: 60,
      wakeTime: '07:00',
      sleepTime: '22:00',
      firstLaunchAt: ts.subtract(const Duration(days: 10)),
      lastActiveAt: ts,
      lastWeightLogAt: ts.subtract(const Duration(days: 2)),
      missedYesterdayCount: 0,
      missedSummarySentToday: false,
      lowStockSentToday: false,
      canScheduleExactAlarms: canScheduleExactAlarms,
    );
  }

  test('water uses 7-day window, inexactAllowWhileIdle, and skips today when goal met', () {
    final normalPlan = engine.buildPlan(baseInput(waterGoalMetToday: false));
    final normalWater = normalPlan.specs
        .where((s) => NotificationIds.isWaterId(s.id))
        .toList();

    expect(normalWater, isNotEmpty);
    expect(
      normalWater.every(
        (s) => s.deliveryMode == ScheduleDeliveryMode.inexactAllowWhileIdle,
      ),
      isTrue,
    );
    expect(
      normalWater.any((s) => NotificationIds.isTodayWaterId(s.id)),
      isTrue,
    );

    final goalMetPlan = engine.buildPlan(baseInput(waterGoalMetToday: true));
    final goalMetWater = goalMetPlan.specs
        .where((s) => NotificationIds.isWaterId(s.id))
        .toList();

    expect(
      goalMetWater.any((s) => NotificationIds.isTodayWaterId(s.id)),
      isFalse,
    );
    expect(goalMetWater, isNotEmpty); // Days 1-6 remain scheduled
    expect(normalPlan.reconcileHash, isNot(equals(goalMetPlan.reconcileHash)));
  });

  test('pills use 14-day window, permanent blockId, followups, and alarmClock when critical', () {
    final med = const MedicineScheduleInput(
      id: 'med_1',
      blockId: 3,
      name: 'Metformin',
      dosage: '500mg',
      times: [(hour: 9, minute: 0)],
      takenSlotsToday: {},
      skippedSlotsToday: {},
      stock: 4,
      isCritical: true,
    );

    final plan = engine.buildPlan(baseInput(medicines: [med]));
    final primary = plan.specs.where(
      (s) => s.id >= NotificationIds.pillMin && s.id <= NotificationIds.pillMax,
    );
    final followups = plan.specs.where(
      (s) => s.id >= NotificationIds.pillFollowupMin,
    );

    expect(primary.length, 14);
    expect(
      primary.every((s) => s.deliveryMode == ScheduleDeliveryMode.alarmClock),
      isTrue,
    );
    // 2 followups per day (T+15m and T+45m) * 14 days
    expect(followups.length, 28);
    // Low stock alert triggered because stock == 4 <= 5
    expect(
      plan.specs.any((s) => s.id == NotificationIds.lowStockAlert),
      isTrue,
    );
  });

  test('taken or skipped dose today omits today primary and followups', () {
    final med = const MedicineScheduleInput(
      id: 'med_1',
      blockId: 2,
      name: 'Vitamin D3',
      dosage: '1 tab',
      times: [(hour: 9, minute: 0)],
      takenSlotsToday: {0},
      skippedSlotsToday: {},
    );

    final plan = engine.buildPlan(baseInput(medicines: [med]));
    final todayPrimaryId = NotificationIds.pillPrimaryId(
      blockId: 2,
      dayOffset: 0,
      slotIndex: 0,
    );
    final todayFollowup0 = NotificationIds.pillFollowupId(
      blockId: 2,
      dayOffset: 0,
      slotIndex: 0,
      kind: 0,
    );

    expect(plan.specs.any((s) => s.id == todayPrimaryId), isFalse);
    expect(plan.specs.any((s) => s.id == todayFollowup0), isFalse);
  });

  test('exact alarm revoked safely falls back to inexactAllowWhileIdle', () {
    final med = const MedicineScheduleInput(
      id: 'med_1',
      blockId: 1,
      name: 'Aspirin',
      dosage: '81mg',
      times: [(hour: 9, minute: 0)],
      takenSlotsToday: {},
      skippedSlotsToday: {},
      isCritical: true,
    );

    final plan = engine.buildPlan(
      baseInput(medicines: [med], canScheduleExactAlarms: false),
    );
    final pills = plan.specs.where((s) => NotificationIds.isPillId(s.id));
    expect(
      pills.every(
        (s) => s.deliveryMode == ScheduleDeliveryMode.inexactAllowWhileIdle,
      ),
      isTrue,
    );
  });
}
