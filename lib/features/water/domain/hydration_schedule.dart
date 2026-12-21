import 'package:pill_reminder/core/notifications/notification_ids.dart';

/// A reminder generated from the user's wake-up time and interval.
class HydrationSlot {
  const HydrationSlot({
    required this.dayOffset,
    required this.index,
    required this.time,
    required this.id,
  });

  final int dayOffset;
  final int index;
  final DateTime time;
  final int id;

  String get key => HydrationSchedule.keyFor(time);
}

/// Shared, deterministic slot generation used by notifications and the UI.
abstract final class HydrationSchedule {
  static List<HydrationSlot> generate({
    required DateTime now,
    required String wakeTime,
    required String sleepTime,
    required int intervalMinutes,
    Set<String> mutedSlots = const {},
    bool goalMetToday = false,
  }) {
    final start = _clockMinutes(wakeTime);
    final end = _clockMinutes(sleepTime);
    _validateWindow(start, end, intervalMinutes);

    final today = DateTime(now.year, now.month, now.day);
    final result = <HydrationSlot>[];
    for (var dayOffset = 0; dayOffset < 7; dayOffset++) {
      if (dayOffset == 0 && goalMetToday) continue;
      final date = today.add(Duration(days: dayOffset));
      for (final slot in _slotsForDay(
        date: date,
        dayOffset: dayOffset,
        startMinute: start!,
        endMinute: end!,
        intervalMinutes: intervalMinutes,
      )) {
        if (!slot.time.isAfter(now) || mutedSlots.contains(slot.key)) {
          continue;
        }
        result.add(slot);
      }
    }
    return result;
  }

  /// Includes today's past slots so the screen can label them as Sent.
  static List<DateTime> todaySlots({
    required DateTime now,
    required String wakeTime,
    required String sleepTime,
    required int intervalMinutes,
  }) {
    final start = _clockMinutes(wakeTime);
    final end = _clockMinutes(sleepTime);
    if (start == null ||
        end == null ||
        end - start < 120 ||
        intervalMinutes < 15 ||
        intervalMinutes > 240) {
      return const [];
    }
    final day = DateTime(now.year, now.month, now.day);
    return _slotsForDay(
      date: day,
      dayOffset: 0,
      startMinute: start,
      endMinute: end,
      intervalMinutes: intervalMinutes,
    ).map((slot) => slot.time).toList(growable: false);
  }

  static List<HydrationSlot> _slotsForDay({
    required DateTime date,
    required int dayOffset,
    required int startMinute,
    required int endMinute,
    required int intervalMinutes,
  }) {
    final slots = <HydrationSlot>[];
    var index = 0;
    for (var minute = startMinute;
        minute < endMinute && index < 100;
        minute += intervalMinutes, index++) {
      final at = DateTime(
        date.year,
        date.month,
        date.day,
        minute ~/ 60,
        minute % 60,
      );
      slots.add(HydrationSlot(
        dayOffset: dayOffset,
        index: index,
        time: at,
        id: NotificationIds.waterSlotId(
          dayOffset: dayOffset,
          slotIndex: index,
        ),
      ));
    }
    return slots;
  }

  static String keyFor(DateTime time) =>
      '${time.hour.toString().padLeft(2, '0')}:'
      '${time.minute.toString().padLeft(2, '0')}';

  static void _validateWindow(int? start, int? end, int interval) {
    if (start == null || end == null || end - start < 120) {
      throw ArgumentError(
        'Sleep time must be later than wake-up time with at least a 2-hour window.',
      );
    }
    if (interval < 15 || interval > 240) {
      throw ArgumentError.value(interval, 'intervalMinutes');
    }
  }

  static int? _clockMinutes(String value) {
    final parts = value.split(':');
    if (parts.length != 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null ||
        minute == null ||
        hour < 0 ||
        hour > 23 ||
        minute < 0 ||
        minute > 59) {
      return null;
    }
    return hour * 60 + minute;
  }
}
