import 'package:flutter/material.dart';
import 'package:pill_reminder/core/theme/app_colors.dart';

enum BmiZone { underweight, healthy, overweight, obese }

class BmiMetrics {
  const BmiMetrics({
    required this.bmi,
    required this.zone,
    required this.zoneLabel,
    required this.zoneColor,
    required this.minHealthyKg,
    required this.maxHealthyKg,
    required this.bmr,
    required this.tdee,
    required this.recommendedWaterMl,
  });

  final double bmi;
  final BmiZone zone;
  final String zoneLabel;
  final Color zoneColor;
  final double minHealthyKg;
  final double maxHealthyKg;
  final int bmr;
  final int tdee;
  final int recommendedWaterMl;
}

abstract final class BmiCalculator {
  static BmiMetrics compute({
    required double weightKg,
    required double heightCm,
    required int age,
    required String gender,
    required String activityLevel,
  }) {
    if (!weightKg.isFinite ||
        !heightCm.isFinite ||
        weightKg <= 0 ||
        heightCm < 90 ||
        heightCm > 250) {
      throw ArgumentError('Invalid BMI measurements.');
    }

    final safeHeightM = heightCm / 100.0;
    final bmi = weightKg / (safeHeightM * safeHeightM);

    final (zone, label, color) = switch (bmi) {
      < 18.5 => (BmiZone.underweight, 'Underweight', AppColors.waterDeep),
      < 25.0 => (BmiZone.healthy, 'Healthy', AppColors.teal),
      < 30.0 => (BmiZone.overweight, 'Overweight', AppColors.warm),
      _ => (BmiZone.obese, 'Obese', AppColors.rose),
    };

    final minHealthyKg = 18.5 * safeHeightM * safeHeightM;
    final maxHealthyKg = 24.9 * safeHeightM * safeHeightM;

    // Mifflin-St Jeor BMR
    final genderOffset = gender == 'female' ? -161.0 : 5.0;
    final rawBmr =
        (10.0 * weightKg) + (6.25 * heightCm) - (5.0 * age) + genderOffset;
    final bmr = rawBmr.round().clamp(800, 5000);

    final multiplier = switch (activityLevel) {
      'light' => 1.375,
      'moderate' => 1.55,
      'active' => 1.725,
      _ => 1.2,
    };
    final tdee = (bmr * multiplier).round();

    final waterBonus = switch (activityLevel) {
      'light' => 250,
      'moderate' => 450,
      'active' => 700,
      _ => 0,
    };
    final recommendedWaterMl =
        ((weightKg * 35).round() + waterBonus).clamp(1200, 6000);

    return BmiMetrics(
      bmi: bmi,
      zone: zone,
      zoneLabel: label,
      zoneColor: color,
      minHealthyKg: minHealthyKg,
      maxHealthyKg: maxHealthyKg,
      bmr: bmr,
      tdee: tdee,
      recommendedWaterMl: recommendedWaterMl,
    );
  }
}
