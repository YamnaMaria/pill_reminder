import 'package:flutter/material.dart';

/// Unit system for height input/display.
enum HeightUnit { cm, ftIn }

/// Immutable height value with conversion helpers.
///
/// Stored canonically in centimetres. UI can render either cm or ft/in.
class HeightValue {
  const HeightValue.cm(this.cm) : assert(cm >= 0);

  const HeightValue.ftIn(int feet, int inches)
      : cm = (feet * 30.48) + (inches * 2.54);

  final double cm;

  /// Total inches (rounded to nearest whole inch for display).
  int get totalInches => (cm / 2.54).round();

  /// Whole feet component (e.g. 5 for 5'10").
  int get feet => totalInches ~/ 12;

  /// Remaining inches component (0–11).
  int get inches => totalInches % 12;

  /// Formatted string for display: "175 cm" or "5' 10\"".
  String format(HeightUnit unit) {
    switch (unit) {
      case HeightUnit.cm:
        return '${cm.toStringAsFixed(0)} cm';
      case HeightUnit.ftIn:
        return "$feet' $inches\"";
    }
  }

  /// Short numeric label without unit suffix.
  String formatValue(HeightUnit unit) {
    switch (unit) {
      case HeightUnit.cm:
        return cm.toStringAsFixed(0);
      case HeightUnit.ftIn:
        return "$feet' $inches\"";
    }
  }
}

/// Recommended healthy weight range for a given height (BMI 18.5–24.9).
class HealthyWeightRange {
  const HealthyWeightRange({required this.minKg, required this.maxKg});

  final double minKg;
  final double maxKg;

  factory HealthyWeightRange.forHeightCm(double heightCm) {
    final h = heightCm / 100.0;
    final min = 18.5 * h * h;
    final max = 24.9 * h * h;
    return HealthyWeightRange(minKg: min, maxKg: max);
  }

  String formatKg() =>
      '${minKg.toStringAsFixed(1)}–${maxKg.toStringAsFixed(1)} kg';

  String formatLb() =>
      '${(minKg * 2.20462).toStringAsFixed(1)}–${(maxKg * 2.20462).toStringAsFixed(1)} lb';
}
