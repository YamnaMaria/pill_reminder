import 'dart:convert';

import 'package:pill_reminder/data/repositories/app_data_repository.dart';

/// Medicine-specific persistence boundary. Writes related dose state atomically.
class MedicineRepository {
  const MedicineRepository(this._dataSource);
  final AppDataRepository _dataSource;

  Future<void> saveMedicines(List<Map<String, dynamic>> medicines) =>
      _dataSource.writeAll({'medicines': jsonEncode(medicines)});

  Future<void> saveScheduleHistory(List<Map<String, dynamic>> history) =>
      _dataSource.writeAll({'medicineScheduleHistory': jsonEncode(history)});

  Future<void> saveDoseState({
    required List<Map<String, dynamic>> medicines,
    required List<Map<String, dynamic>> doseLogs,
  }) =>
      _dataSource.writeAll({
        'medicines': jsonEncode(medicines),
        'medicineDoseLogs': jsonEncode(doseLogs),
      });

  Future<void> saveLegacyDoseLogs(List<Map<String, dynamic>> logs) =>
      _dataSource.writeAll({'medicineDoseLogs': jsonEncode(logs)});
}
