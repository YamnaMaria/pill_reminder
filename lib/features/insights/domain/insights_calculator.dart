import 'package:flutter/material.dart';
import 'package:pill_reminder/core/formatters/water_format.dart';
import 'package:pill_reminder/core/state/app_store.dart';
import 'package:pill_reminder/core/theme/app_colors.dart';
import 'package:pill_reminder/core/utils/date_keys.dart';

class InsightDay {
  const InsightDay({
    required this.label,
    required this.medicineProgress,
    required this.waterProgress,
    required this.hasMedicineData,
    required this.hasWaterData,
    required this.isToday,
  });

  final String label;
  final double medicineProgress;
  final double waterProgress;
  final bool hasMedicineData;
  final bool hasWaterData;
  final bool isToday;
}

class InsightActivity {
  const InsightActivity({
    required this.time,
    required this.title,
    required this.detail,
    required this.icon,
    required this.color,
    required this.iconColor,
  });

  final DateTime time;
  final String title;
  final String detail;
  final IconData icon;
  final Color color;
  final Color iconColor;
}

/// Pure analytics aggregator decoupled from presentation widgets.
abstract final class InsightsCalculator {
  static int scheduledDosesToday(AppStore store) {
    final today = dateKey(DateTime.now());
    final snapshot = store.medicineScheduleHistory.where(
      (item) => item['date'] == today,
    );
    if (snapshot.isEmpty) {
      return store.medicines.fold<int>(
        0,
        (total, m) => total + ((m['times'] as List?)?.length ?? 0),
      );
    }
    return (snapshot.first['scheduledDoses'] as num?)?.toInt() ?? 0;
  }

  static int takenDosesToday(AppStore store) {
    final today = dateKey(DateTime.now());
    return store.medicineDoseLogs
        .where((log) => log['day'] == today && log['status'] == 'taken')
        .length;
  }

  static int doseConsistency(AppStore store) {
    final scheduled = scheduledDosesToday(store);
    if (scheduled == 0) return 0;
    return (takenDosesToday(store) / scheduled * 100)
        .round()
        .clamp(0, 100)
        .toInt();
  }

  static List<InsightDay> weeklyRhythm(AppStore store) {
    final waterByDate = {
      for (final e in store.waterHistory) e['date'].toString(): e,
    };
    final scheduledByDate = {
      for (final item in store.medicineScheduleHistory)
        item['date'].toString(): (item['scheduledDoses'] as num?)?.toInt() ?? 0,
    };
    final takenByDate = <String, int>{};
    for (final log in store.medicineDoseLogs) {
      if (log['status'] != 'taken') continue;
      final date = log['day']?.toString();
      if (date != null) {
        takenByDate.update(date, (v) => v + 1, ifAbsent: () => 1);
      }
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return List.generate(7, (index) {
      final date = today.subtract(Duration(days: 6 - index));
      final key = dateKey(date);
      final water = waterByDate[key];
      final consumed = (water?['ml'] as num?)?.toInt() ?? 0;
      final waterGoal = (water?['goalMl'] as num?)?.toInt() ?? store.targetMl;
      final taken = takenByDate[key] ?? 0;
      final scheduled = scheduledByDate[key] ?? 0;
      return InsightDay(
        label: weekdayInitial(date.weekday),
        medicineProgress: scheduled <= 0
            ? 0.0
            : (taken / scheduled).clamp(0.0, 1.0).toDouble(),
        waterProgress: waterGoal <= 0
            ? 0.0
            : (consumed / waterGoal).clamp(0.0, 1.0).toDouble(),
        hasMedicineData: scheduledByDate.containsKey(key),
        hasWaterData: water != null,
        isToday: index == 6,
      );
    });
  }

  static List<InsightActivity> recentActivities(
    BuildContext context,
    AppStore store, {
    int limit = 8,
  }) {
    final activities = <InsightActivity>[];

    for (final entry in store.waterActivityLogs) {
      final time = DateTime.tryParse(entry['time']?.toString() ?? '');
      if (time == null) continue;
      final glasses = store.entryGlasses(entry);
      final amount = glasses == null
          ? WaterFormat.milliliters(store.entryMl(entry))
          : '${WaterFormat.glasses(glasses)} · ${WaterFormat.milliliters(store.entryMl(entry))}';
      activities.add(
        InsightActivity(
          time: time,
          title: 'Water logged',
          detail: '$amount · ${formatEntryTime(context, entry['time'])}',
          icon: Icons.water_drop_rounded,
          color: AppColors.ice,
          iconColor: AppColors.blue,
        ),
      );
    }

    for (final log in store.medicineDoseLogs) {
      final time = DateTime.tryParse(log['time']?.toString() ?? '');
      if (time == null) continue;
      activities.add(
        InsightActivity(
          time: time,
          title: '${log['medicineName'] ?? 'Medicine'} taken',
          detail: 'Dose completed · ${formatEntryTime(context, log['time'])}',
          icon: Icons.medication_rounded,
          color: AppColors.lilac,
          iconColor: AppColors.primary,
        ),
      );
    }

    activities.sort((a, b) => b.time.compareTo(a.time));
    return activities.take(limit).toList();
  }
}
