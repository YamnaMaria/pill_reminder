import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pill_reminder/core/utils/date_keys.dart';
import 'package:pill_reminder/data/repositories/app_data_repository.dart';
import 'package:pill_reminder/data/repositories/sqlite_app_data_repository.dart';
import 'package:pill_reminder/features/medicine/data/repositories/medicine_repository.dart';
import 'package:pill_reminder/features/medicine/domain/services/medicine_service.dart';
import 'package:pill_reminder/features/water/data/repositories/water_repository.dart';
import 'package:pill_reminder/features/water/domain/water_service.dart';

/// One small SQLite-backed source of truth for app data.
/// UI screens observe this store; screens do not access SQLite directly.
class AppStore extends ChangeNotifier {
  AppStore._() : _repository = SqliteAppDataRepository() {
    _medicineRepository = MedicineRepository(_repository);
    _waterRepository = WaterRepository(_repository);
  }
  static final AppStore instance = AppStore._();

  final AppDataRepository _repository;
  late final MedicineRepository _medicineRepository;
  late final WaterRepository _waterRepository;
  static const _medicineService = MedicineService();
  static const _waterService = WaterService();
  bool ready = false;
  String? _activeWaterDay;
  int waterMl = 0; // Sum of immutable millilitre snapshots for today.
  int glassMl = 250;
  int goalGlasses = 9;
  int goalMl = 2200;
  String waterUnit = 'glasses';
  int waterReminderIntervalMinutes = 60;
  int medicineSnoozeMinutes = 10;
  String wakeTime = '07:00';
  String sleepTime = '22:00';
  final List<Map<String, dynamic>> medicines = [];
  final List<Map<String, dynamic>> waterEntries = [];
  final List<Map<String, dynamic>> waterActivityLogs = [];
  final List<Map<String, dynamic>> waterHistory = [];
  final List<Map<String, dynamic>> medicineDoseLogs = [];
  final List<Map<String, dynamic>> medicineScheduleHistory = [];
  final Map<String, bool> preferences = {
    'waterReminders': true,
    'medicineReminders': true,
    'sound': true,
    'vibration': false,
  };

  int get targetMl => waterUnit == 'glasses' ? glassMl * goalGlasses : goalMl;

  /// Consecutive days on which the daily hydration goal was reached.
  /// Today's streak is counted only after today's goal is actually reached.
  int get wellnessStreak {
    final records = <String, Map<String, dynamic>>{
      for (final entry in waterHistory) entry['date'].toString(): entry,
    };
    var day = DateTime.now();
    final todayKey = dateKey(day);
    final today = records[todayKey];
    if (today == null ||
        (today['ml'] as num? ?? 0) < (today['goalMl'] as num? ?? targetMl)) {
      day = day.subtract(const Duration(days: 1));
    }
    var streak = 0;
    while (true) {
      final record = records[dateKey(day)];
      if (record == null) break;
      final consumed = (record['ml'] as num?)?.toInt() ?? 0;
      final goal = (record['goalMl'] as num?)?.toInt() ?? targetMl;
      if (goal <= 0 || consumed < goal) break;
      streak++;
      day = day.subtract(const Duration(days: 1));
    }
    return streak;
  }

  double get waterProgress =>
      targetMl <= 0 ? 0 : (waterMl / targetMl).clamp(0.0, 1.0).toDouble();

  Future<void> initialize() async {
    if (ready) return;
    final values = await _repository.readAll();
    glassMl = int.tryParse(values['glassMl'] ?? '') ?? 250;
    goalGlasses = int.tryParse(values['goalGlasses'] ?? '') ?? 9;
    goalMl = int.tryParse(values['goalMl'] ?? '') ?? 2200;
    waterUnit = values['waterUnit'] ?? 'glasses';
    waterReminderIntervalMinutes =
        int.tryParse(values['waterReminderIntervalMinutes'] ?? '') ?? 60;
    medicineSnoozeMinutes =
        int.tryParse(values['medicineSnoozeMinutes'] ?? '') ?? 10;
    wakeTime = values['wakeTime'] ?? '07:00';
    sleepTime = values['sleepTime'] ?? '22:00';

    waterHistory
      ..clear()
      ..addAll(_decodeList(values['waterHistory']));
    waterActivityLogs
      ..clear()
      ..addAll(_decodeList(values['waterActivityLogs']));
    medicineDoseLogs
      ..clear()
      ..addAll(_decodeList(values['medicineDoseLogs']));
    medicineScheduleHistory
      ..clear()
      ..addAll(_decodeList(values['medicineScheduleHistory']));
    final today = _today();
    _activeWaterDay = today;
    if (values['waterDay'] != today) {
      waterMl = 0;
      waterEntries.clear();
      await _write('waterMl', '0');
      await _write('waterEntries', '[]');
      await _write('waterDay', today);
    } else {
      waterMl = int.tryParse(values['waterMl'] ?? '') ?? 0;
      waterEntries
        ..clear()
        ..addAll(_decodeList(values['waterEntries']));
      _recalculateWaterMl();
    }

    if (waterActivityLogs.isEmpty && waterEntries.isNotEmpty) {
      waterActivityLogs.addAll(
        waterEntries.map((entry) => {...entry, 'day': today}),
      );
    }

    medicines
      ..clear()
      ..addAll(_decodeList(values['medicines']));
    if (values['medicineTakenDay'] != today) {
      for (final medicine in medicines) {
        medicine['takenSlots'] = <int>[];
      }
      await _write('medicineTakenDay', today);
    }

    var medicinesChanged = false;
    for (var index = 0; index < medicines.length; index++) {
      final medicine = medicines[index];
      final id = medicine['id']?.toString();
      if (id == null || id.isEmpty) {
        medicine['id'] =
            'medicine_${DateTime.now().microsecondsSinceEpoch}_$index';
        medicinesChanged = true;
      }
      final takenSlots = (medicine['takenSlots'] as List? ?? const [])
          .whereType<num>()
          .map((value) => value.toInt())
          .toSet();
      medicine['takenSlots'] = takenSlots.toList()..sort();
    }
    if (medicinesChanged || values['medicineTakenDay'] != today) {
      await _medicineRepository.saveMedicines(medicines);
    }

    // Preserve today's already-marked doses from the original v1 format.
    final loggedToday = medicineDoseLogs
        .where((log) => log['day'] == today)
        .toList();
    for (final medicine in medicines) {
      final id = medicine['id']?.toString();
      final name = medicine['name']?.toString() ?? 'Medicine';
      final slots = (medicine['takenSlots'] as List? ?? const [])
          .whereType<num>()
          .map((value) => value.toInt());
      for (final slot in slots) {
        final exists = loggedToday.any(
          (log) => log['medicineId'] == id && log['slotIndex'] == slot,
        );
        if (!exists) {
          medicineDoseLogs.add({
            'id': 'legacy_${id}_$slot',
            'medicineId': id,
            'medicineName': name,
            'slotIndex': slot,
            'time': null,
            'day': today,
            'status': 'taken',
            'legacy': true,
          });
        }
      }
    }
    if (medicineDoseLogs.any(
      (log) => log['legacy'] == true && log['day'] == today,
    )) {
      await _medicineRepository.saveLegacyDoseLogs(medicineDoseLogs);
    }
    for (final key in preferences.keys.toList()) {
      preferences[key] =
          (values[key] ?? (key == 'vibration' ? 'false' : 'true')) == 'true';
    }
    await _saveMedicineScheduleSnapshot();
    ready = true;
    notifyListeners();
  }

  List<Map<String, dynamic>> _decodeList(String? raw) {
    if (raw == null || raw.isEmpty) return [];
    try {
      return (jsonDecode(raw) as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } catch (_) {
      return [];
    }
  }

  String _today() => dateKey(DateTime.now());

  Future<void> _write(String key, String value) async {
    await _writeAll({key: value});
  }

  Future<void> _writeAll(Map<String, String> values) =>
      _repository.writeAll(values);

  /// Replaces the medicine collection as one application-level operation.
  /// Screens pass values; persistence and schedule snapshots stay here.
  Future<void> replaceMedicines(List<Map<String, dynamic>> updated) async {
    medicines
      ..clear()
      ..addAll(updated.map((medicine) => Map<String, dynamic>.from(medicine)));
    await saveMedicines();
  }

  Future<void> saveMedicines() async {
    await _medicineRepository.saveMedicines(medicines);
    await _write('medicineTakenDay', _today());
    await _saveMedicineScheduleSnapshot();
    notifyListeners();
  }

  Future<void> _saveMedicineScheduleSnapshot() async {
    final today = _today();
    final scheduled = _medicineService.scheduledDoseCount(medicines);
    final index = medicineScheduleHistory.indexWhere(
      (item) => item['date'] == today,
    );
    final snapshot = <String, dynamic>{
      'date': today,
      'scheduledDoses': scheduled,
    };
    if (index >= 0) {
      medicineScheduleHistory[index] = snapshot;
    } else {
      medicineScheduleHistory.add(snapshot);
    }
    medicineScheduleHistory.sort(
      (a, b) => a['date'].toString().compareTo(b['date'].toString()),
    );
    if (medicineScheduleHistory.length > 365) {
      medicineScheduleHistory.removeRange(
        0,
        medicineScheduleHistory.length - 365,
      );
    }
    await _medicineRepository.saveScheduleHistory(medicineScheduleHistory);
  }

  /// Completes a scheduled dose and stores its historical event in one place.
  /// Both Home and Medicine screens call this method; neither owns dose logic.
  Future<bool> markMedicineDoseTaken({
    required String medicineId,
    required int slotIndex,
  }) async {
    final medicineIndex = medicines.indexWhere(
      (item) => item['id']?.toString() == medicineId,
    );
    if (medicineIndex < 0) return false;

    final eventTime = DateTime.now();
    final mutation = _medicineService.markDoseTaken(
      medicine: medicines[medicineIndex],
      slotIndex: slotIndex,
      timestamp: eventTime,
    );
    if (mutation == null) return false;

    medicines[medicineIndex] = mutation.updatedMedicine;
    medicineDoseLogs.insert(0, mutation.event);
    if (medicineDoseLogs.length > 5000) {
      medicineDoseLogs.removeRange(5000, medicineDoseLogs.length);
    }

    await _medicineRepository.saveDoseState(
      medicines: medicines,
      doseLogs: medicineDoseLogs,
    );
    notifyListeners();
    return true;
  }

  /// Reverses today's dose state and removes its matching event record.
  Future<bool> undoMedicineDose({
    required String medicineId,
    required int slotIndex,
    DateTime? onDate,
  }) async {
    final medicineIndex = medicines.indexWhere(
      (item) => item['id']?.toString() == medicineId,
    );
    if (medicineIndex < 0) return false;

    final updatedMedicine = _medicineService.undoDose(
      medicine: medicines[medicineIndex],
      slotIndex: slotIndex,
    );
    if (updatedMedicine == null) return false;
    medicines[medicineIndex] = updatedMedicine;

    final day = dateKey(onDate ?? DateTime.now());
    medicineDoseLogs.removeWhere(
      (log) =>
          log['medicineId'] == medicineId &&
          log['slotIndex'] == slotIndex &&
          log['day'] == day &&
          log['status'] == 'taken',
    );

    await _medicineRepository.saveDoseState(
      medicines: medicines,
      doseLogs: medicineDoseLogs,
    );
    notifyListeners();
    return true;
  }

  void _rolloverWaterDay() {
    final today = _today();
    if (_activeWaterDay != null && _activeWaterDay != today) {
      waterMl = 0;
      waterEntries.clear();
    }
    _activeWaterDay = today;
  }

  /// Adds a fixed millilitre amount. Used when the user tracks in ml mode.
  Future<void> addWater([int? amount]) async {
    _rolloverWaterDay();
    final value = amount ?? glassMl;
    if (value <= 0) return;
    final entry = <String, dynamic>{
      'ml': value,
      'mlSnapshot': value,
      'time': DateTime.now().toIso8601String(),
      'day': _today(),
      'unit': 'ml',
    };
    waterEntries.insert(0, entry);
    waterActivityLogs.insert(0, Map<String, dynamic>.from(entry));
    _recalculateWaterMl();
    await _persistWater();
  }

  /// Stores both the selected glass quantity and its ml equivalent at log time.
  /// Later glass-size changes never rewrite the historical ml amount.
  Future<void> addGlasses(double glasses) async {
    _rolloverWaterDay();
    if (!glasses.isFinite || glasses <= 0) return;
    final rounded = (glasses * 2).round() / 2;
    final entry = <String, dynamic>{
      'glasses': rounded,
      'mlSnapshot': (rounded * glassMl).round(),
      'time': DateTime.now().toIso8601String(),
      'day': _today(),
      'unit': 'glasses',
    };
    waterEntries.insert(0, entry);
    waterActivityLogs.insert(0, Map<String, dynamic>.from(entry));
    _recalculateWaterMl();
    await _persistWater();
  }

  int entryMl(Map<String, dynamic> entry) {
    return _waterService.entryMillilitres(entry, glassSizeMl: glassMl);
  }

  double? entryGlasses(Map<String, dynamic> entry) {
    final quantity = entry['glasses'];
    if (quantity is num) return quantity.toDouble();
    return null;
  }

  void _recalculateWaterMl() {
    waterMl = _waterService.totalMillilitres(
      waterEntries,
      glassSizeMl: glassMl,
    );
  }

  Future<void> undoWater() async {
    _rolloverWaterDay();
    if (waterEntries.isNotEmpty) {
      final removed = waterEntries.removeAt(0);
      final timestamp = removed['time'];
      waterActivityLogs.removeWhere((entry) => entry['time'] == timestamp);
    }
    _recalculateWaterMl();
    await _persistWater();
  }

  Future<void> resetWater() async {
    _rolloverWaterDay();
    waterMl = 0;
    waterEntries.clear();
    waterActivityLogs.removeWhere((entry) => entry['day'] == _today());
    _recalculateWaterMl();
    await _persistWater();
  }

  Future<void> configureWater({
    int? glass,
    int? goal,
    int? goalMilliliters,
    String? unit,
    bool notify = true,
  }) async {
    if (glass != null && glass >= 50 && glass <= 2000) glassMl = glass;
    if (goal != null && goal >= 1 && goal <= 30) goalGlasses = goal;
    if (goalMilliliters != null &&
        goalMilliliters >= 250 &&
        goalMilliliters <= 10000) {
      goalMl = goalMilliliters;
    }
    if (unit != null) waterUnit = unit;
    _recalculateWaterMl();
    await _waterRepository.saveSettings(
      glassMl: glassMl,
      goalGlasses: goalGlasses,
      goalMl: goalMl,
      unit: waterUnit,
    );
    await _persistWater(notify: notify);
  }

  Future<void> updateReminderSettings({
    int? waterIntervalMinutes,
    int? snoozeMinutes,
    String? wake,
    String? sleep,
  }) async {
    if (waterIntervalMinutes != null) {
      waterReminderIntervalMinutes = waterIntervalMinutes;
    }
    if (snoozeMinutes != null) medicineSnoozeMinutes = snoozeMinutes;
    if (wake != null) wakeTime = wake;
    if (sleep != null) sleepTime = sleep;
    await _writeAll({
      'waterReminderIntervalMinutes': '$waterReminderIntervalMinutes',
      'medicineSnoozeMinutes': '$medicineSnoozeMinutes',
      'wakeTime': wakeTime,
      'sleepTime': sleepTime,
    });
    notifyListeners();
  }

  /// Clears only today's hydration and medication completion records.
  Future<void> resetTodayProgress() async {
    await resetWater();
    final today = _today();
    for (final medicine in medicines) {
      medicine['takenSlots'] = <int>[];
    }
    medicineDoseLogs.removeWhere((log) => log['day'] == today);
    await _medicineRepository.saveDoseState(
      medicines: medicines,
      doseLogs: medicineDoseLogs,
    );
    await _write('medicineTakenDay', today);
    notifyListeners();
  }

  /// Removes all locally persisted app data and restores first-run defaults.
  Future<void> clearAllData() async {
    await _repository.clearAll();
    waterMl = 0;
    glassMl = 250;
    goalGlasses = 9;
    goalMl = 2200;
    waterUnit = 'glasses';
    waterReminderIntervalMinutes = 60;
    medicineSnoozeMinutes = 10;
    wakeTime = '07:00';
    sleepTime = '22:00';
    medicines.clear();
    waterEntries.clear();
    waterActivityLogs.clear();
    waterHistory.clear();
    medicineDoseLogs.clear();
    medicineScheduleHistory.clear();
    preferences
      ..['waterReminders'] = true
      ..['medicineReminders'] = true
      ..['sound'] = true
      ..['vibration'] = false;
    _activeWaterDay = _today();
    notifyListeners();
  }

  Future<void> setPreference(String key, bool value) async {
    if (!preferences.containsKey(key)) return;
    preferences[key] = value;
    await _write(key, value.toString());
    notifyListeners();
  }

  /// Triggers listeners after an off-route modal finishes closing safely.
  void notifyUpdated() => notifyListeners();

  Future<void> _persistWater({bool notify = true}) async {
    _rolloverWaterDay();
    final today = _today();
    final existingIndex = waterHistory.indexWhere(
      (entry) => entry['date'] == today,
    );
    final record = <String, dynamic>{
      'date': today,
      'ml': waterMl,
      'goalMl': targetMl,
    };
    if (existingIndex >= 0) {
      waterHistory[existingIndex] = record;
    } else {
      waterHistory.add(record);
    }
    waterHistory.sort(
      (a, b) => a['date'].toString().compareTo(b['date'].toString()),
    );
    if (waterHistory.length > 365) {
      waterHistory.removeRange(0, waterHistory.length - 365);
    }
    if (waterActivityLogs.length > 5000) {
      waterActivityLogs.removeRange(5000, waterActivityLogs.length);
    }
    await _waterRepository.saveDailyState(
      waterMl: waterMl,
      entries: waterEntries,
      activityLogs: waterActivityLogs,
      day: today,
      history: waterHistory,
    );
    if (notify) notifyListeners();
  }
}

/// Riverpod bridge to the application's existing SQLite-backed singleton.
/// The singleton remains the sole mutable data owner during migration.
final appStoreProvider = ChangeNotifierProvider<AppStore>(
  (ref) => AppStore.instance,
);
