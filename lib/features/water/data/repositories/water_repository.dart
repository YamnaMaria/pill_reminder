import 'dart:convert';

import 'package:pill_reminder/data/repositories/app_data_repository.dart';

/// Water-specific persistence boundary for settings, daily totals and history.
class WaterRepository {
  const WaterRepository(this._dataSource);
  final AppDataRepository _dataSource;

  Future<void> saveSettings({
    required int glassMl,
    required int goalGlasses,
    required int goalMl,
    required String unit,
  }) =>
      _dataSource.writeAll({
        'glassMl': '$glassMl',
        'goalGlasses': '$goalGlasses',
        'goalMl': '$goalMl',
        'waterUnit': unit,
      });

  Future<void> saveDailyState({
    required int waterMl,
    required List<Map<String, dynamic>> entries,
    required List<Map<String, dynamic>> activityLogs,
    required String day,
    required List<Map<String, dynamic>> history,
  }) =>
      _dataSource.writeAll({
        'waterMl': '$waterMl',
        'waterEntries': jsonEncode(entries),
        'waterActivityLogs': jsonEncode(activityLogs),
        'waterDay': day,
        'waterHistory': jsonEncode(history),
      });
}
