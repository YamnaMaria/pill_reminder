import 'package:flutter/material.dart';

import 'app_colors.dart';

abstract final class AppGradients {
  static const medicine = LinearGradient(
    begin: Alignment.bottomLeft,
    end: Alignment.topRight,
    colors: [AppColors.medicineLight, AppColors.medicine],
  );
  static const water = LinearGradient(
    begin: Alignment.bottomLeft,
    end: Alignment.topRight,
    colors: [AppColors.water, AppColors.waterDeep],
  );
  static const homeHero = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.brandViolet, AppColors.brandIndigo, AppColors.brandNavy],
  );
  static const waterHero = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.lavender, AppColors.blueMist, AppColors.mintMist],
  );
  static const insightsHero = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.brandViolet, AppColors.toneff303d91],
  );
  static const medicineHero = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.primaryDeep, AppColors.primary],
  );
  static const waterAction = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [AppColors.primary, AppColors.water],
  );
  static const profileHero = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.toneffe9ddeb, AppColors.tonefff3e4de],
  );
  static const profileAvatar = LinearGradient(
    colors: [AppColors.primary, AppColors.mauve],
  );
  static const navActive = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.medicineLight, AppColors.indigo, AppColors.blueStrong],
  );

  static const wellness = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.medicine, AppColors.primaryDeep],
  );
}
