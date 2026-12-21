import 'package:pill_reminder/core/formatters/water_format.dart';
import 'package:pill_reminder/core/state/app_store.dart';

enum WaterUnit { glasses, milliliters }

/// Presentation facade for the SQLite-backed hydration source of truth.
class WaterTracker {
  WaterTracker._();
  static final WaterTracker instance = WaterTracker._();

  final AppStore _store = AppStore.instance;

  WaterUnit get unit => _store.waterUnit == 'milliliters'
      ? WaterUnit.milliliters
      : WaterUnit.glasses;
  int get amountMl => _store.waterMl;
  List<Map<String, dynamic>> get entries =>
      List.unmodifiable(_store.waterEntries);
  int get glassSizeMl => _store.glassMl;
  int get goalGlasses => _store.goalGlasses;
  int get goalMl => _store.goalMl;
  int get dailyGoalMl => _store.targetMl;
  int get remainingMl =>
      (_store.targetMl - _store.waterMl).clamp(0, _store.targetMl).toInt();
  double get glassesConsumed => _store.waterGlasses;
  double get glassesRemaining => (goalGlasses - glassesConsumed)
      .clamp(0.0, goalGlasses.toDouble())
      .toDouble();
  double get progress => _store.waterProgress;

  String formatGlasses(double value) => WaterFormat.number(value, decimals: 1);
  String formatGlassLabel(double value) => WaterFormat.glasses(value);

  String formatWaterAmount(double value, {WaterUnit? displayUnit}) =>
      (displayUnit ?? unit) == WaterUnit.glasses
          ? WaterFormat.glasses(value)
          : WaterFormat.milliliters(value);

  String get consumedText => unit == WaterUnit.glasses
      ? WaterFormat.glasses(glassesConsumed)
      : WaterFormat.milliliters(amountMl);
  String get remainingText => unit == WaterUnit.glasses
      ? WaterFormat.glasses(glassesRemaining)
      : WaterFormat.milliliters(remainingMl);
  String get goalText => unit == WaterUnit.glasses
      ? WaterFormat.glasses(goalGlasses)
      : WaterFormat.milliliters(dailyGoalMl);
  String get glassSizeText => '1 glass = $glassSizeMl ml';

  /// Adds exactly one glass, independent of the selected display unit.
  void addOneGlass() => _store.addGlasses(1);
  void addGlasses(double quantity) => _store.addGlasses(quantity);
  void addMilliliters(int ml) => _store.addWater(ml);
  void addWater(int ml) => unit == WaterUnit.glasses
      ? _store.addGlasses(ml / glassSizeMl)
      : _store.addWater(ml);

  int entryMl(Map<String, dynamic> entry) => _store.entryMl(entry);
  double? entryGlasses(Map<String, dynamic> entry) =>
      _store.entryGlasses(entry);
  Future<void> undoLastWater() => _store.undoWater();
  Future<void> resetToday() => _store.resetWater();
  Future<void> setGlassSize(int ml) => _store.configureWater(glass: ml);
  Future<void> setGoalGlasses(int value) => _store.configureWater(goal: value);
  Future<void> setGoalMl(int value) =>
      _store.configureWater(goalMilliliters: value);
  Future<void> setUnit(WaterUnit value) =>
      _store.configureWater(unit: value.name);

  Future<void> configureSettings({
    required WaterUnit unit,
    int? glassSizeMl,
    int? goalGlasses,
    int? goalMl,
    bool notify = true,
  }) =>
      _store.configureWater(
        glass: glassSizeMl,
        goal: goalGlasses,
        goalMilliliters: goalMl,
        unit: unit.name,
        notify: notify,
      );
}
