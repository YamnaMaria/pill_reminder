import 'package:flutter/material.dart';

/// Visual and scheduling state of a single medicine dose slot for today.
enum DoseStatus {
  taken,
  skipped,
  missed,
  due,
  upcoming,
}

DateTime scheduledDateTimeForToday(TimeOfDay time, DateTime now) =>
    DateTime(now.year, now.month, now.day, time.hour, time.minute);

/// Evaluates the current [DoseStatus] for a slot at [now].
///
/// - [DoseStatus.taken] / [DoseStatus.skipped] take precedence.
/// - Past `scheduledAt + 45m` (after final follow-up) -> [DoseStatus.missed].
/// - Within `[scheduledAt - 15m, scheduledAt + 45m]` -> [DoseStatus.due].
/// - More than 15 minutes in the future -> [DoseStatus.upcoming].
DoseStatus evaluateDoseStatus(
  TimeOfDay time, {
  required bool isTaken,
  required bool isSkipped,
  DateTime? now,
}) {
  if (isTaken) return DoseStatus.taken;
  if (isSkipped) return DoseStatus.skipped;

  final current = now ?? DateTime.now();
  final scheduledAt = scheduledDateTimeForToday(time, current);
  final missedAt = scheduledAt.add(const Duration(minutes: 45));
  final dueStart = scheduledAt.subtract(const Duration(minutes: 15));

  if (current.isAfter(missedAt)) return DoseStatus.missed;
  if (!current.isBefore(dueStart)) return DoseStatus.due;
  return DoseStatus.upcoming;
}

/// Returns true when [time] is strictly in the future relative to [now].
bool isFutureDoseTime(TimeOfDay time, {DateTime? now}) {
  final current = now ?? DateTime.now();
  return scheduledDateTimeForToday(time, current).isAfter(current);
}
