import 'dart:async';
import 'dart:convert';
import 'dart:isolate';

import 'package:flutter/foundation.dart';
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

  // Feature-level listenables let retained IndexedStack tabs observe only the
  // state domains they render. The legacy ChangeNotifier remains available.
  final ChangeNotifier waterChanges = ChangeNotifier();
  final ChangeNotifier medicineChanges = ChangeNotifier();
  final ChangeNotifier doseChanges = ChangeNotifier();
  final ChangeNotifier healthChanges = ChangeNotifier();
  final ChangeNotifier preferenceChanges = ChangeNotifier();

  Listenable get homeChanges => Listenable.merge([
        waterChanges, medicineChanges, doseChanges, healthChanges,
        preferenceChanges,
      ]);
  Listenable get medicineScreenChanges => Listenable.merge([
        medicineChanges, doseChanges, preferenceChanges,
      ]);
  Listenable get insightsChanges => Listenable.merge([
        waterChanges, medicineChanges, doseChanges,
      ]);
  Listenable get waterScreenChanges => Listenable.merge([
        waterChanges, preferenceChanges,
      ]);
  Listenable get healthScreenChanges => Listenable.merge([
        healthChanges, preferenceChanges,
      ]);

  void notifyAllDomains() {
    waterChanges.notifyListeners();
    medicineChanges.notifyListeners();
    doseChanges.notifyListeners();
    healthChanges.notifyListeners();
    preferenceChanges.notifyListeners();
  }

  final AppDataRepository _repository;
  late final MedicineRepository _medicineRepository;
  late final WaterRepository _waterRepository;
  static const _medicineService = MedicineService();
  static const _waterService = WaterService();
  bool ready = false;
  Future<void>? _initializationFuture;
  Future<void> _storageReloadQueue = Future<void>.value();
  String? _activeWaterDay;
  int waterMl = 0; // Sum of immutable millilitre snapshots for today.
  double waterGlasses = 0; // Exact glass count for today in glass mode.
  int glassMl = 250;
  int goalGlasses = 9;
  int goalMl = 2250;
  String waterUnit = 'glasses';
  int waterReminderIntervalMinutes = 60;
  int medicineSnoozeMinutes = 10;
  String wakeTime = '07:00';
  String sleepTime = '22:00';
  final Set<String> mutedWaterSlots = <String>{};
  String muteWaterTodayDate = '';
  String lastScheduledDate = '';
  int nextMedicineBlockId = 1;

  // Health / BMI profile fields
  bool get healthProfileCompleted => hasHeightEntry && hasWeightEntry;

  double heightCm = 170.0;
  double weightKg = 70.0;

  bool hasHeightEntry = false;
  bool hasWeightEntry = false;

  double? targetWeightKg;
  int age = 28;
  String gender = 'male';
  String activityLevel = 'moderate';
  bool autoWaterFromWeight = false;

  /// BMI is calculated only after the user has entered both measurements.
  double? get bmi {
    if (!hasHeightEntry || !hasWeightEntry || heightCm <= 0) {
      return null;
    }

    final heightM = heightCm / 100;
    return weightKg / (heightM * heightM);
  }

  bool get hasBmiProfile => hasHeightEntry && hasWeightEntry;

  // Engagement & reliability metadata
  DateTime firstLaunchAt = DateTime.now();
  DateTime lastActiveAt = DateTime.now();
  DateTime? lastWeightLogAt;
  String lastLowStockAlertDate = '';
  String lastMissedSummaryDate = '';

  final List<Map<String, dynamic>> medicines = [];
  final List<Map<String, dynamic>> waterEntries = [];
  final List<Map<String, dynamic>> waterActivityLogs = [];
  final List<Map<String, dynamic>> waterHistory = [];
  final List<Map<String, dynamic>> medicineDoseLogs = [];
  final List<Map<String, dynamic>> medicineScheduleHistory = [];
  final List<Map<String, dynamic>> weightHistory = [];
  final Map<String, bool> preferences = {
    'waterReminders': true,
    'medicineReminders': true,
    'sound': true,
    'vibration': false,
    'healthEngagementReminders': false,
    'bmiWeeklyCheckIn': false,
  };

  /// Optional callback invoked whenever schedule-relevant state changes.
  Future<void> Function()? onScheduleDirty;

  int get targetMl => waterUnit == 'glasses' ? glassMl * goalGlasses : goalMl;

  bool _isWaterRecordGoalMet(Map<String, dynamic> record) {
    final glasses = (record['glasses'] as num?)?.toDouble();
    final goalGlassesVal = (record['goalGlasses'] as num?)?.toInt();
    if (glasses != null && goalGlassesVal != null && goalGlassesVal > 0) {
      return glasses >= goalGlassesVal;
    }
    final consumed = (record['ml'] as num?)?.toInt() ?? 0;
    final goal = (record['goalMl'] as num?)?.toInt() ?? targetMl;
    return goal > 0 && consumed >= goal;
  }

  /// Consecutive days on which the daily hydration goal was reached.
  /// Today's streak is counted only after today's goal is actually reached.
  int get wellnessStreak {
    final records = <String, Map<String, dynamic>>{
      for (final entry in waterHistory) entry['date'].toString(): entry,
    };
    var day = DateTime.now();
    final todayKey = dateKey(day);
    final today = records[todayKey];
    if (today == null || !_isWaterRecordGoalMet(today)) {
      day = day.subtract(const Duration(days: 1));
    }
    var streak = 0;
    while (true) {
      final record = records[dateKey(day)];
      if (record == null || !_isWaterRecordGoalMet(record)) break;
      streak++;
      day = day.subtract(const Duration(days: 1));
    }
    return streak;
  }

  double get waterProgress => waterUnit == 'glasses'
      ? (goalGlasses <= 0
          ? 0.0
          : (waterGlasses / goalGlasses).clamp(0.0, 1.0).toDouble())
      : (targetMl <= 0 ? 0.0 : (waterMl / targetMl).clamp(0.0, 1.0).toDouble());

  Future<void> initialize() {
    if (ready) return Future<void>.value();
    return _initializationFuture ??= _initializeOnce();
  }

  Future<void> _initializeOnce() async {
    try {
      await _loadFromDisk(isInitial: true);
      ready = true;
      notifyAllDomains();
      notifyListeners();
    } catch (_) {
      _initializationFuture = null;
      rethrow;
    }
  }

  /// Serializes lifecycle reloads so overlapping resume events cannot race
  /// SQLite reads and overwrite newer in-memory state.
  Future<void> reloadFromStorage() {
    final next = _storageReloadQueue.then((_) async {
      if (!ready) {
        await initialize();
        return;
      }
      await _loadFromDisk(isInitial: false);
      notifyAllDomains();
      notifyListeners();
    });
    _storageReloadQueue = next.catchError((Object _) {});
    return next;
  }

  Future<void> _loadFromDisk({required bool isInitial}) async {
    final values = await _repository.readAll();
    final storedGlass = int.tryParse(values['glassMl'] ?? '') ?? 250;
    final storedGlassesGoal = int.tryParse(values['goalGlasses'] ?? '') ?? 9;
    final storedMlGoal = int.tryParse(values['goalMl'] ?? '') ?? 2250;
    glassMl = storedGlass >= 50 && storedGlass <= 1000 ? storedGlass : 250;
    goalGlasses = storedGlassesGoal >= 1 && storedGlassesGoal <= 30
        ? storedGlassesGoal
        : 9;
    goalMl = storedMlGoal >= 250 && storedMlGoal <= 10000
        ? storedMlGoal
        : (glassMl * goalGlasses).clamp(250, 10000).toInt();
    final storedUnit = values['waterUnit'] ?? 'glasses';
    waterUnit = storedUnit == 'milliliters' ? 'milliliters' : 'glasses';
    if (waterUnit == 'glasses' && glassMl * goalGlasses > 10000) {
      goalGlasses = (10000 ~/ glassMl).clamp(1, 30).toInt();
    }
    final storedInterval =
        int.tryParse(values['waterReminderIntervalMinutes'] ?? '') ?? 60;
    waterReminderIntervalMinutes =
        storedInterval >= 15 && storedInterval <= 240 ? storedInterval : 60;
    medicineSnoozeMinutes =
        int.tryParse(values['medicineSnoozeMinutes'] ?? '') ?? 10;
    wakeTime = values['wakeTime'] ?? '07:00';
    sleepTime = values['sleepTime'] ?? '22:00';
    final wakeMinutes = _clockMinutes(wakeTime);
    final sleepMinutes = _clockMinutes(sleepTime);
    if (wakeMinutes == null ||
        sleepMinutes == null ||
        sleepMinutes - wakeMinutes < 120) {
      wakeTime = '07:00';
      sleepTime = '22:00';
    }
    try {
      mutedWaterSlots
        ..clear()
        ..addAll((jsonDecode(values['mutedWaterSlots'] ?? '[]') as List)
            .whereType<String>());
    } catch (_) {
      mutedWaterSlots.clear();
    }
    muteWaterTodayDate = values['muteWaterTodayDate'] ?? '';
    lastScheduledDate = values['lastScheduledDate'] ?? '';
    nextMedicineBlockId =
        int.tryParse(values['nextMedicineBlockId'] ?? '') ?? 1;

// Health profile: never treat fallback values as user-entered measurements.
    final storedHeight = double.tryParse(values['heightCm'] ?? '');
    final storedWeight = double.tryParse(values['weightKg'] ?? '');

    heightCm = storedHeight ?? 170.0;
    weightKg = storedWeight ?? 70.0;

// Explicit flags are used for new installations.
// For older installations, the existence of saved measurement keys
// indicates that the previous Health profile was saved by the user.
    hasHeightEntry = values.containsKey('hasHeightEntry')
        ? values['hasHeightEntry'] == 'true'
        : storedHeight != null;

    hasWeightEntry = values.containsKey('hasWeightEntry')
        ? values['hasWeightEntry'] == 'true'
        : storedWeight != null;

    targetWeightKg = double.tryParse(values['targetWeightKg'] ?? '');
    age = int.tryParse(values['age'] ?? '') ?? 28;
    gender = values['gender'] ?? 'male';
    activityLevel = values['activityLevel'] ?? 'moderate';
    autoWaterFromWeight = values['autoWaterFromWeight'] == 'true';

    final now = DateTime.now();
    final firstLaunchRaw = values['firstLaunchAt'];
    if (firstLaunchRaw == null || firstLaunchRaw.isEmpty) {
      firstLaunchAt = now;
      await _write('firstLaunchAt', firstLaunchAt.toIso8601String());
    } else {
      firstLaunchAt = DateTime.tryParse(firstLaunchRaw) ?? now;
    }
    lastActiveAt =
        DateTime.tryParse(values['lastActiveAt'] ?? '') ?? firstLaunchAt;
    lastWeightLogAt = DateTime.tryParse(values['lastWeightLogAt'] ?? '');
    lastLowStockAlertDate = values['lastLowStockAlertDate'] ?? '';
    lastMissedSummaryDate = values['lastMissedSummaryDate'] ?? '';

    waterHistory
      ..clear()
      ..addAll(_decodeList(values['waterHistory']));
    waterActivityLogs
      ..clear()
      ..addAll(await _waterRepository.loadActivityLogs());
    medicineDoseLogs
      ..clear()
      ..addAll(await _decodeListAsync(values['medicineDoseLogs']));
    medicineScheduleHistory
      ..clear()
      ..addAll(await _decodeListAsync(values['medicineScheduleHistory']));
    weightHistory
      ..clear()
      ..addAll(await _decodeListAsync(values['weightHistory']));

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
      final migratedEntries = waterEntries.map((entry) => {...entry, 'day': today}).toList();
      waterActivityLogs.addAll(migratedEntries);
      for (final entry in migratedEntries) {
        await _waterRepository.addActivityLog(entry);
      }
    }

    medicines
      ..clear()
      ..addAll(_decodeList(values['medicines']));
    if (values['medicineTakenDay'] != today) {
      for (final medicine in medicines) {
        medicine['takenSlots'] = <int>[];
        medicine['skippedSlots'] = <int>[];
      }
      await _write('medicineTakenDay', today);
    }

    var medicinesChanged = false;
    final usedBlockIds = <int>{};
    for (var index = 0; index < medicines.length; index++) {
      final medicine = medicines[index];
      final id = medicine['id']?.toString();
      if (id == null || id.isEmpty) {
        medicine['id'] =
            'medicine_${DateTime.now().microsecondsSinceEpoch}_$index';
        medicinesChanged = true;
      }
      var blockId = (medicine['blockId'] as num?)?.toInt();
      if (blockId == null || blockId < 1 || blockId > 699 ||
          usedBlockIds.contains(blockId)) {
        blockId = _nextAvailableMedicineBlockId(usedBlockIds);
        medicine['blockId'] = blockId;
        medicinesChanged = true;
      }
      usedBlockIds.add(blockId);
      if (blockId >= nextMedicineBlockId) {
        nextMedicineBlockId = blockId == 699 ? 1 : blockId + 1;
      }
      final takenSlots = (medicine['takenSlots'] as List? ?? const [])
          .whereType<num>()
          .map((value) => value.toInt())
          .toSet();
      medicine['takenSlots'] = takenSlots.toList()..sort();
      final skippedSlots = (medicine['skippedSlots'] as List? ?? const [])
          .whereType<num>()
          .map((value) => value.toInt())
          .toSet();
      medicine['skippedSlots'] = skippedSlots.toList()..sort();
    }
    if (medicinesChanged || values['medicineTakenDay'] != today) {
      await _medicineRepository.saveMedicines(medicines);
      await _write('nextMedicineBlockId', '$nextMedicineBlockId');
    }

    // Preserve today's already-marked doses from the original v1 format.
    final loggedToday =
        medicineDoseLogs.where((log) => log['day'] == today).toList();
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
      final defaultVal = (key == 'vibration' ||
              key == 'healthEngagementReminders' ||
              key == 'bmiWeeklyCheckIn')
          ? 'false'
          : 'true';
      preferences[key] = (values[key] ?? defaultVal) == 'true';
    }
    // Retire legacy health-engagement notifications without deleting their
    // persisted keys (older installs may still contain them).
    if (preferences['healthEngagementReminders'] == true ||
        preferences['bmiWeeklyCheckIn'] == true) {
      preferences['healthEngagementReminders'] = false;
      preferences['bmiWeeklyCheckIn'] = false;
      await _writeAll({
        'healthEngagementReminders': 'false',
        'bmiWeeklyCheckIn': 'false',
      });
    }
    if (isInitial) {
      await _saveMedicineScheduleSnapshot();
    }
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

  Future<List<Map<String, dynamic>>> _decodeListAsync(String? raw) async {
    if (raw == null || raw.isEmpty) return [];
    // Small values are cheaper to decode inline. Larger persistent histories
    // are parsed off the UI isolate to avoid a long resume/startup frame.
    if (raw.length < 64 * 1024) return _decodeList(raw);
    try {
      return await Isolate.run(() => _decodeListOnWorker(raw));
    } catch (_) {
      return _decodeList(raw); // Preserve resilient legacy-load behavior.
    }
  }

  String _today() => dateKey(DateTime.now());

  int? _clockMinutes(String value) {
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

  Future<void> _write(String key, String value) async {
    await _writeAll({key: value});
  }

  Future<void> _writeAll(Map<String, String> values) =>
      _repository.writeAll(values);

  Future<void> touchLastActive() async {
    lastActiveAt = DateTime.now();
    await _write('lastActiveAt', lastActiveAt.toIso8601String());
  }

  int _nextAvailableMedicineBlockId(Set<int> used) {
    for (var attempt = 0; attempt < 699; attempt++) {
      final candidate = ((nextMedicineBlockId - 1 + attempt) % 699) + 1;
      if (!used.contains(candidate)) {
        nextMedicineBlockId = candidate == 699 ? 1 : candidate + 1;
        return candidate;
      }
    }
    throw StateError('Maximum supported medicine notification blocks reached.');
  }

  /// Replaces the medicine collection as one application-level operation.
  Future<void> replaceMedicines(List<Map<String, dynamic>> updated) async {
    medicines
      ..clear()
      ..addAll(updated.map((medicine) => Map<String, dynamic>.from(medicine)));
    final usedBlockIds = <int>{};
    for (final medicine in medicines) {
      var blockId = (medicine['blockId'] as num?)?.toInt();
      if (blockId == null || blockId < 1 || blockId > 699 ||
          usedBlockIds.contains(blockId)) {
        blockId = _nextAvailableMedicineBlockId(usedBlockIds);
        medicine['blockId'] = blockId;
      }
      usedBlockIds.add(blockId);
      if (blockId >= nextMedicineBlockId) {
        nextMedicineBlockId = blockId == 699 ? 1 : blockId + 1;
      }
    }
    await saveMedicines();
  }

  Future<void> saveMedicines() async {
    await _medicineRepository.saveMedicines(medicines);
    medicineChanges.notifyListeners();
    await _writeAll({
      'medicineTakenDay': _today(),
      'nextMedicineBlockId': '$nextMedicineBlockId',
    });
    await _saveMedicineScheduleSnapshot();
    notifyListeners();
    await onScheduleDirty?.call();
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

  /// Completes a scheduled dose, decrements inventory, and logs the event.
  Future<bool> markMedicineDoseTaken({
    required String medicineId,
    required int slotIndex,
    bool triggerReconcile = true,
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
    await touchLastActive();
    medicineChanges.notifyListeners();
    doseChanges.notifyListeners();
    notifyListeners();
    if (triggerReconcile) {
      await onScheduleDirty?.call();
    }
    return true;
  }

  /// Marks a scheduled dose as skipped for today.
  Future<bool> markMedicineDoseSkipped({
    required String medicineId,
    required int slotIndex,
    bool triggerReconcile = true,
  }) async {
    final medicineIndex = medicines.indexWhere(
      (item) => item['id']?.toString() == medicineId,
    );
    if (medicineIndex < 0) return false;

    final eventTime = DateTime.now();
    final mutation = _medicineService.markDoseSkipped(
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
    await touchLastActive();
    medicineChanges.notifyListeners();
    doseChanges.notifyListeners();
    notifyListeners();
    if (triggerReconcile) {
      await onScheduleDirty?.call();
    }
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
    doseChanges.notifyListeners();
    medicineChanges.notifyListeners();
    notifyListeners();
    await onScheduleDirty?.call();
    return true;
  }

  /// Flips doses past cutoff (T + 3h) that are still pending to 'missed' in DB.
  Future<int> reconcileMissedDoses(DateTime now) async {
    final today = dateKey(now);
    var addedCount = 0;

    for (final med in medicines) {
      final id = med['id']?.toString() ?? '';
      final name = med['name']?.toString() ?? 'Medicine';
      final times = med['times'] as List? ?? const [];
      final taken = (med['takenSlots'] as List? ?? const [])
          .whereType<num>()
          .map((e) => e.toInt())
          .toSet();
      final skipped = (med['skippedSlots'] as List? ?? const [])
          .whereType<num>()
          .map((e) => e.toInt())
          .toSet();

      for (var slot = 0; slot < times.length; slot++) {
        if (taken.contains(slot) || skipped.contains(slot)) continue;
        final parts = times[slot].toString().split(':');
        final h = int.tryParse(parts.first) ?? 0;
        final m = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
        final scheduledAt = DateTime(now.year, now.month, now.day, h, m);
        final cutoff = scheduledAt.add(const Duration(hours: 3));
        if (!now.isAfter(cutoff)) continue;

        final alreadyLogged = medicineDoseLogs.any(
          (log) =>
              log['medicineId'] == id &&
              log['slotIndex'] == slot &&
              log['day'] == today,
        );
        if (!alreadyLogged) {
          medicineDoseLogs.insert(0, {
            'id': '${id}_missed_${slot}_${now.microsecondsSinceEpoch}',
            'medicineId': id,
            'medicineName': name,
            'slotIndex': slot,
            'time': cutoff.toIso8601String(),
            'day': today,
            'status': 'missed',
          });
          addedCount++;
        }
      }
    }

    if (addedCount > 0) {
      if (medicineDoseLogs.length > 5000) {
        medicineDoseLogs.removeRange(5000, medicineDoseLogs.length);
      }
      await _medicineRepository.saveDoseState(
        medicines: medicines,
        doseLogs: medicineDoseLogs,
      );
      notifyListeners();
    }
    return addedCount;
  }

  int missedCountForDate(String day) => medicineDoseLogs
      .where((log) => log['day'] == day && log['status'] == 'missed')
      .length;

  void _rolloverWaterDay() {
    final today = _today();
    if (_activeWaterDay != null && _activeWaterDay != today) {
      waterMl = 0;
      waterEntries.clear();
    }
    _activeWaterDay = today;
  }

  /// Adds a fixed millilitre amount. Used when the user tracks in ml mode.
  Future<void> addWater([int? amount, bool triggerReconcile = true]) async {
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
    if (waterActivityLogs.length > 5000) {
      waterActivityLogs.removeRange(5000, waterActivityLogs.length);
    }
    await _waterRepository.addActivityLog(entry);
    _recalculateWaterMl();
    await _persistWater();
    await touchLastActive();
    if (triggerReconcile) {
      await onScheduleDirty?.call();
    }
  }

  /// Stores both the selected glass quantity and its ml equivalent at log time.

  /// Stores the selected glass quantity and its ml equivalent at log time.
  /// Supports fractional servings such as 0.5, 1.0 and 2.0 glasses.
  Future<void> addGlasses(
    double glasses, {
    bool triggerReconcile = true,
  }) async {
    _rolloverWaterDay();

    if (!glasses.isFinite || glasses <= 0) return;

    final quantity = glasses;

    final entry = <String, dynamic>{
      'glasses': quantity,
      'mlSnapshot': (quantity * glassMl).round(),
      'time': DateTime.now().toIso8601String(),
      'day': _today(),
      'unit': 'glasses',
    };

    waterEntries.insert(0, entry);
    waterActivityLogs.insert(0, Map<String, dynamic>.from(entry));
    if (waterActivityLogs.length > 5000) {
      waterActivityLogs.removeRange(5000, waterActivityLogs.length);
    }
    await _waterRepository.addActivityLog(entry);

    _recalculateWaterMl();

    await _persistWater();
    await touchLastActive();

    if (triggerReconcile) {
      await onScheduleDirty?.call();
    }
  }

  int entryMl(Map<String, dynamic> entry) {
    return _waterService.entryMillilitres(entry, glassSizeMl: glassMl);
  }

  double? entryGlasses(Map<String, dynamic> entry) {
    final glasses = entry['glasses'];
    if (glasses is num) return glasses.toDouble();
    return null;
  }

  void _recalculateWaterMl() {
    waterMl = _waterService.totalMillilitres(
      waterEntries,
      glassSizeMl: glassMl,
    );
    waterGlasses = _waterService.totalGlasses(
      waterEntries,
      glassSizeMl: glassMl,
    );
  }

  Future<void> undoWater() async {
    _rolloverWaterDay();
    if (waterEntries.isNotEmpty) {
      final removed = waterEntries.removeAt(0);
      final timestamp = removed['time']?.toString();
      if (timestamp != null) {
        waterActivityLogs.removeWhere((entry) => entry['time'] == timestamp);
        await _waterRepository.removeActivityLog(timestamp);
      }
    }
    _recalculateWaterMl();
    await _persistWater();
    await onScheduleDirty?.call();
  }

  Future<void> resetWater() async {
    _rolloverWaterDay();
    waterMl = 0;
    waterEntries.clear();
    final today = _today();
    waterActivityLogs.removeWhere((entry) => entry['day'] == today);
    await _waterRepository.clearActivityLogsForDay(today);
    _recalculateWaterMl();
    await _persistWater();
    await onScheduleDirty?.call();
  }

  Future<void> configureWater({
    int? glass,
    int? goal,
    int? goalMilliliters,
    String? unit,
    bool notify = true,
    bool triggerSchedule = true,
  }) async {
    if (glass != null && (glass < 50 || glass > 1000)) {
      throw ArgumentError('Glass capacity must be between 50 and 1000 ml.');
    }
    if (goal != null && (goal < 1 || goal > 30)) {
      throw ArgumentError('Daily glass goal must be between 1 and 30.');
    }
    if (goalMilliliters != null &&
        (goalMilliliters < 250 || goalMilliliters > 10000)) {
      throw ArgumentError('Daily water goal must be between 250 and 10000 ml.');
    }
    if (unit != null && unit != 'glasses' && unit != 'milliliters') {
      throw ArgumentError('Invalid water display unit.');
    }
    final nextGlass = glass ?? glassMl;
    final nextGlassesGoal = goal ?? goalGlasses;
    final nextUnit = unit ?? waterUnit;
    if (nextUnit == 'glasses' && nextGlass * nextGlassesGoal > 10000) {
      throw ArgumentError('Daily glass goal cannot exceed 10000 ml.');
    }
    if (glass != null) glassMl = glass;
    if (goal != null) goalGlasses = goal;
    if (goalMilliliters != null) goalMl = goalMilliliters;
    if (unit != null) waterUnit = unit;

    // Glass and millilitre goals are independent preferences. In particular,
    // changing the glass reference never rewrites the ml goal.
    _recalculateWaterMl();
    await _waterRepository.saveSettings(
      glassMl: glassMl,
      goalGlasses: goalGlasses,
      goalMl: goalMl,
      unit: waterUnit,
    );
    await _persistWater(notify: notify);
    if (triggerSchedule) await onScheduleDirty?.call();
  }

  Future<void> updateReminderSettings({
    int? waterIntervalMinutes,
    int? snoozeMinutes,
    String? wake,
    String? sleep,
    bool triggerSchedule = true,
  }) async {
    final nextInterval = waterIntervalMinutes ?? waterReminderIntervalMinutes;
    final nextWake = wake ?? wakeTime;
    final nextSleep = sleep ?? sleepTime;
    if (nextInterval < 15 || nextInterval > 240) {
      throw ArgumentError(
          'Reminder interval must be between 15 and 240 minutes.');
    }
    final startMinute = _clockMinutes(nextWake);
    final endMinute = _clockMinutes(nextSleep);
    if (startMinute == null ||
        endMinute == null ||
        endMinute - startMinute < 120) {
      throw ArgumentError(
          'Sleep time must be later than wake-up time with at least a 2-hour window.');
    }
    if (waterIntervalMinutes != null) {
      waterReminderIntervalMinutes = waterIntervalMinutes;
    }
    if (snoozeMinutes != null) {
      medicineSnoozeMinutes = snoozeMinutes.clamp(5, 60).toInt();
    }
    wakeTime = nextWake;
    sleepTime = nextSleep;
    await _writeAll({
      'waterReminderIntervalMinutes': '$waterReminderIntervalMinutes',
      'medicineSnoozeMinutes': '$medicineSnoozeMinutes',
      'wakeTime': wakeTime,
      'sleepTime': sleepTime,
    });
    waterChanges.notifyListeners();
    preferenceChanges.notifyListeners();
    notifyListeners();
    if (triggerSchedule) await onScheduleDirty?.call();
  }

  Future<void> updateHydrationSettings({
    required int glass,
    required int glassesGoal,
    required int mlGoal,
    required String unit,
    required int interval,
    required String wake,
    required String sleep,
  }) async {
    final start = _clockMinutes(wake);
    final end = _clockMinutes(sleep);
    if (glass < 50 ||
        glass > 1000 ||
        glassesGoal < 1 ||
        glassesGoal > 30 ||
        (unit == 'milliliters' && (mlGoal < 250 || mlGoal > 10000)) ||
        interval < 15 ||
        interval > 240 ||
        start == null ||
        end == null) {
      throw ArgumentError('Invalid hydration settings.');
    }
    if (unit == 'glasses' && glass * glassesGoal > 10000) {
      throw ArgumentError('Daily glass goal cannot exceed 10000 ml.');
    }
    if (end - start < 120) {
      throw ArgumentError(
          'Your active reminder window must be at least 2 hours.');
    }
    await configureWater(
      glass: glass,
      goal: unit == 'milliliters'
          ? (mlGoal / glass).round().clamp(1, 30).toInt()
          : glassesGoal,
      goalMilliliters: unit == 'glasses' ? glass * glassesGoal : mlGoal,
      unit: unit,
      notify: false,
      triggerSchedule: false,
    );
    await updateReminderSettings(
      waterIntervalMinutes: interval,
      wake: wake,
      sleep: sleep,
      triggerSchedule: false,
    );
    final scheduleCallback = onScheduleDirty;
    if (scheduleCallback != null) unawaited(scheduleCallback());
  }

  Future<void> markWaterScheduleReconciled() async {
    lastScheduledDate = _today();
    await _write('lastScheduledDate', lastScheduledDate);
  }

  Future<void> setMutedWaterSlot(String slot, bool muted) async {
    if (!RegExp(r'^([01]\\d|2[0-3]):[0-5]\\d$').hasMatch(slot)) {
      throw ArgumentError.value(slot, 'slot');
    }
    if (muted) {
      mutedWaterSlots.add(slot);
    } else {
      mutedWaterSlots.remove(slot);
    }
    await _write(
        'mutedWaterSlots', jsonEncode(mutedWaterSlots.toList()..sort()));
    waterChanges.notifyListeners();
    preferenceChanges.notifyListeners();
    notifyListeners();
    await onScheduleDirty?.call();
  }

  Future<void> muteWaterToday(bool muted) async {
    muteWaterTodayDate = muted ? _today() : '';
    await _write('muteWaterTodayDate', muteWaterTodayDate);
    waterChanges.notifyListeners();
    preferenceChanges.notifyListeners();
    notifyListeners();
    await onScheduleDirty?.call();
  }

  Future<void> restoreWaterScheduleDefaults() async {
    mutedWaterSlots.clear();
    muteWaterTodayDate = '';
    await _writeAll({'mutedWaterSlots': '[]', 'muteWaterTodayDate': ''});
    waterChanges.notifyListeners();
    preferenceChanges.notifyListeners();
    notifyListeners();
    await onScheduleDirty?.call();
  }

  /// Updates Health / BMI profile and optionally syncs daily water goal.
  ///
  /// Height and weight can be added or updated independently.
  /// BMI is available only when both measurements have been entered.
  Future<void> updateHealthProfile({
    double? newHeightCm,
    double? newWeightKg,
    double? newTargetWeightKg,
    bool clearHeight = false,
    bool clearWeight = false,
    bool clearTargetWeight = false,
    int? newAge,
    String? newGender,
    String? newActivityLevel,
    bool? newAutoWaterFromWeight,
    bool recordWeightEntry = false,
  }) async {
    // Height and weight are the only health values written by the current app.
    // Legacy fields are still read during startup for backward compatibility;
    // they are deliberately not migrated into new writes.
    if (clearHeight) {
      heightCm = 170;
      hasHeightEntry = false;
    } else if (newHeightCm != null) {
      if (!newHeightCm.isFinite || newHeightCm < 90 || newHeightCm > 250) {
        throw ArgumentError('Height must be between 90 and 250 cm.');
      }
      heightCm = newHeightCm;
      hasHeightEntry = true;
    }
    if (clearWeight) {
      weightKg = 70;
      hasWeightEntry = false;
    } else if (newWeightKg != null) {
      if (!newWeightKg.isFinite || newWeightKg < 25 || newWeightKg > 300) {
        throw ArgumentError('Weight must be between 25 and 300 kg.');
      }
      weightKg = newWeightKg;
      hasWeightEntry = true;
    }
    await _writeAll({
      'heightCm': '$heightCm',
      'weightKg': '$weightKg',
      'hasHeightEntry': '$hasHeightEntry',
      'hasWeightEntry': '$hasWeightEntry',
    });
    healthChanges.notifyListeners();
    waterChanges.notifyListeners();
    notifyListeners();
  }

  Future<void> markEngagementSent({
    String? lowStockDate,
    String? missedSummaryDate,
  }) async {
    final updates = <String, String>{};
    if (lowStockDate != null) {
      lastLowStockAlertDate = lowStockDate;
      updates['lastLowStockAlertDate'] = lowStockDate;
    }
    if (missedSummaryDate != null) {
      lastMissedSummaryDate = missedSummaryDate;
      updates['lastMissedSummaryDate'] = missedSummaryDate;
    }
    if (updates.isNotEmpty) {
      await _writeAll(updates);
    }
  }

  /// Clears only today's hydration and medication completion records.
  Future<void> resetTodayProgress() async {
    await resetWater();
    final today = _today();
    for (final medicine in medicines) {
      medicine['takenSlots'] = <int>[];
      medicine['skippedSlots'] = <int>[];
    }
    medicineDoseLogs.removeWhere((log) => log['day'] == today);
    await _medicineRepository.saveDoseState(
      medicines: medicines,
      doseLogs: medicineDoseLogs,
    );
    await _write('medicineTakenDay', today);
    medicineChanges.notifyListeners();
    doseChanges.notifyListeners();
    notifyListeners();
    await onScheduleDirty?.call();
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
    mutedWaterSlots.clear();
    muteWaterTodayDate = '';
    lastScheduledDate = '';
    nextMedicineBlockId = 1;
    heightCm = 170.0;
    weightKg = 70.0;
    hasHeightEntry = false;
    hasWeightEntry = false;
    targetWeightKg = null;
    age = 28;
    gender = 'male';
    activityLevel = 'moderate';
    autoWaterFromWeight = false;

    firstLaunchAt = DateTime.now();
    lastActiveAt = firstLaunchAt;
    lastWeightLogAt = null;
    lastLowStockAlertDate = '';
    lastMissedSummaryDate = '';
    medicines.clear();
    waterEntries.clear();
    waterActivityLogs.clear();
    waterHistory.clear();
    medicineDoseLogs.clear();
    medicineScheduleHistory.clear();
    weightHistory.clear();
    preferences
      ..['waterReminders'] = true
      ..['medicineReminders'] = true
      ..['sound'] = true
      ..['vibration'] = false
      ..['healthEngagementReminders'] = false
      ..['bmiWeeklyCheckIn'] = false;
    _activeWaterDay = _today();
    notifyAllDomains();
    notifyListeners();
    await onScheduleDirty?.call();
  }

  Future<void> setPreference(String key, bool value) async {
    if (!preferences.containsKey(key)) return;
    preferences[key] = value;
    await _write(key, value.toString());
    preferenceChanges.notifyListeners();
    notifyListeners();
    await onScheduleDirty?.call();
  }

  /// Triggers listeners after an off-route modal finishes closing safely.
  void notifyUpdated() {
    notifyAllDomains();
    notifyListeners();
  }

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
      if (waterUnit == 'glasses') 'glasses': waterGlasses,
      if (waterUnit == 'glasses') 'goalGlasses': goalGlasses,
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
      day: today,
      history: waterHistory,
    );
    if (notify) {
      waterChanges.notifyListeners();
      notifyListeners();
    }
  }
}


List<Map<String, dynamic>> _decodeListOnWorker(String raw) {
  try {
    return (jsonDecode(raw) as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  } catch (_) {
    return [];
  }
}
