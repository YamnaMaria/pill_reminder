/// Deterministic notification ID ranges and channel constants for HydroDose.
///
/// Ranges:
/// - System / Engagement / BMI: 100 – 9,999
/// - Water rolling window (7 days): 100,000 – 189,999
/// - Water snoozes: 195,000 – 199,999
/// - Pill primary alarms (14 days): 200,000 + (blockId * 1,000) + (dayOffset * 20) + slotIndex
/// - Pill follow-ups / snoozes: 900,000+ keyed per dose occurrence
abstract final class NotificationIds {
  // Android Notification Channels
  static const String channelPillCritical = 'pill_critical';
  static const String channelPillFollowup = 'pill_followup';
  static const String channelWaterReminders = 'water_reminders';
  static const String channelHealthEngagement = 'health_engagement';

  // Fixed System / Engagement / BMI IDs (100 - 9,999)
  static const int engagementMin = 100;
  static const int engagementMax = 9999;
  static const int onboardingNudge24h = 101;
  static const int onboardingNudgeDay3 = 102;
  static const int onboardingNudgeDay7 = 103;
  static const int inactivityDay3 = 201;
  static const int inactivityDay7 = 202;
  static const int inactivityDay14 = 203;
  static const int missedSummaryMorning = 301;
  static const int bmiWeeklyCheckIn = 401;
  static const int lowStockAlert = 501;
  static const int morningDailyOverview = 601;
  static const int testPillAlert = 999;

  // Water IDs
  static const int waterMin = 100000;
  static const int waterMax = 199999;
  static const int waterSnoozeMin = 190000;
  static const int waterSnoozeMax = 190099;

  // Pill IDs
  static const int pillMin = 200000;
  static const int pillMax = 899999;
  static const int pillFollowupMin = 900000;
  static const int pillFollowupMax = 2000000000;

  static int waterSlotId({required int dayOffset, required int slotIndex}) {
    if (dayOffset < 0 || dayOffset > 6 || slotIndex < 0 || slotIndex > 99) {
      throw RangeError('Invalid hydration notification slot.');
    }
    return waterMin + (dayOffset * 100) + slotIndex;
  }

  static int waterSnoozeId(int index) {
    if (index < 0 || index > 99) {
      throw RangeError.range(index, 0, 99, 'index');
    }
    return waterSnoozeMin + index;
  }

  static int pillPrimaryId({
    required int blockId,
    required int dayOffset,
    required int slotIndex,
  }) {
    final safeBlock = blockId.clamp(1, 699).toInt();
    final safeDay = dayOffset.clamp(0, 13).toInt();
    final safeSlot = slotIndex.clamp(0, 19).toInt();
    return pillMin + (safeBlock * 1000) + (safeDay * 20) + safeSlot;
  }

  /// Follow-up kind: 0 = T+15m, 1 = T+45m, 2 = Snooze.
  static int pillFollowupId({
    required int blockId,
    required int dayOffset,
    required int slotIndex,
    required int kind,
  }) {
    final safeBlock = blockId.clamp(1, 699).toInt();
    final safeDay = dayOffset.clamp(0, 13).toInt();
    final safeSlot = slotIndex.clamp(0, 19).toInt();
    final safeKind = kind.clamp(0, 2).toInt();
    return pillFollowupMin +
        (safeBlock * 1000) +
        (safeDay * 60) +
        (safeSlot * 3) +
        safeKind;
  }

  static bool isWaterId(int id) =>
      (id >= waterMin && id <= waterMax) ||
      (id >= waterSnoozeMin && id <= waterSnoozeMax);

  static bool isTodayWaterId(int id) => id >= waterMin && id < waterMin + 100;

  static bool isPillId(int id) =>
      (id >= pillMin && id <= pillMax) ||
      (id >= pillFollowupMin && id <= pillFollowupMax);

  static bool isEngagementId(int id) =>
      id >= engagementMin && id <= engagementMax;

  static bool isManagedId(int id) =>
      isWaterId(id) || isPillId(id) || isEngagementId(id);
}
