import 'package:flutter/material.dart';

/// Canonical local-calendar date key used by persistence and analytics.
String dateKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

/// Uppercase full date heading, e.g. `SUNDAY, 20 DECEMBER`.
String formatLongUpperDate([DateTime? date]) {
  const weekdays = [
    'MONDAY',
    'TUESDAY',
    'WEDNESDAY',
    'THURSDAY',
    'FRIDAY',
    'SATURDAY',
    'SUNDAY',
  ];
  const months = [
    'JANUARY',
    'FEBRUARY',
    'MARCH',
    'APRIL',
    'MAY',
    'JUNE',
    'JULY',
    'AUGUST',
    'SEPTEMBER',
    'OCTOBER',
    'NOVEMBER',
    'DECEMBER',
  ];
  final now = date ?? DateTime.now();
  return '${weekdays[now.weekday - 1]}, ${now.day} ${months[now.month - 1]}';
}

/// Single-letter weekday label (`M`..`S`) for weekly charts.
String weekdayInitial(int weekday) =>
    const ['M', 'T', 'W', 'T', 'F', 'S', 'S'][weekday - 1];

/// Formats an ISO-8601 timestamp string into a localized clock label.
String formatEntryTime(BuildContext context, dynamic raw) {
  final date = DateTime.tryParse(raw?.toString() ?? '');
  if (date == null) return 'Time unavailable';
  return TimeOfDay.fromDateTime(date).format(context);
}

/// Parses an `HH:mm` string into a [TimeOfDay], falling back to [fallbackHour]:00.
TimeOfDay parseTimeOfDay(String raw, {required int fallbackHour}) {
  final parts = raw.split(':');
  return TimeOfDay(
    hour: (int.tryParse(parts.first) ?? fallbackHour).clamp(0, 23),
    minute: (parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0).clamp(0, 59),
  );
}

/// Formats a [TimeOfDay] as zero-padded 24-hour `HH:mm`.
String formatTimeOfDay24(TimeOfDay time) =>
    '${time.hour.toString().padLeft(2, '0')}:'
    '${time.minute.toString().padLeft(2, '0')}';

/// Formats a stored `HH:mm` string as 12-hour `h:mm AM/PM`.
String formatDisplayTime(String raw) {
  final time = parseTimeOfDay(raw, fallbackHour: 0);
  final suffix = time.hour >= 12 ? 'PM' : 'AM';
  final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
  return '$hour:${time.minute.toString().padLeft(2, '0')} $suffix';
}
