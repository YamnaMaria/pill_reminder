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
    required String day,
    required List<Map<String, dynamic>> history,
  }) =>
      _dataSource.writeAll({
        'waterMl': '$waterMl',
        'waterEntries': jsonEncode(entries),
        'waterDay': day,
        'waterHistory': jsonEncode(history),
      });

  Future<List<Map<String, dynamic>>> loadActivityLogs() async {
    return _dataSource.readWaterActivityLogs(limit: 5000);
    final values = await _dataSource.readAll();
    try {
      return (jsonDecode(values['waterActivityLogs'] ?? '[]') as List)
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> addActivityLog(Map<String, dynamic> entry) async {
    await _dataSource.insertWaterActivityLog(entry);
  }

  Future<void> removeActivityLog(String time) async {
    await _dataSource.deleteWaterActivityLog(time);
  }

  Future<void> clearActivityLogsForDay(String day) async {
    await _dataSource.deleteWaterActivityLogsForDay(day);
  }
}
