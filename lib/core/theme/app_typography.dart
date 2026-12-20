import 'package:flutter/material.dart';

import 'app_colors.dart';

abstract final class AppTypography {
  static const display = TextStyle(
    fontSize: 30,
    height: 1.12,
    fontWeight: FontWeight.w800,
    color: AppColors.ink,
    letterSpacing: -.8,
  );
  static const headline = TextStyle(
    fontSize: 25,
    height: 1.16,
    fontWeight: FontWeight.w800,
    color: AppColors.ink,
    letterSpacing: -.5,
  );
  static const title = TextStyle(
    fontSize: 18,
    height: 1.25,
    fontWeight: FontWeight.w800,
    color: AppColors.ink,
  );
  static const subtitle = TextStyle(
    fontSize: 14,
    height: 1.35,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
  );
  static const body = TextStyle(
    fontSize: 14,
    height: 1.5,
    color: AppColors.ink,
  );
  static const bodySmall = TextStyle(
    fontSize: 12,
    height: 1.5,
    color: AppColors.muted,
  );
  static const sectionLabel = TextStyle(
    fontSize: 10,
    height: 1.3,
    letterSpacing: 1.5,
    fontWeight: FontWeight.w900,
    color: AppColors.mauve,
  );
  static const cardTitle = TextStyle(
    fontSize: 14,
    height: 1.3,
    fontWeight: FontWeight.w800,
    color: AppColors.ink,
  );
  static const helper = TextStyle(
    fontSize: 11,
    height: 1.45,
    color: AppColors.muted,
  );
  static const button = TextStyle(
    fontSize: 13,
    height: 1.2,
    fontWeight: FontWeight.w800,
  );
  static const overline = TextStyle(
    fontSize: 9,
    height: 1.3,
    fontWeight: FontWeight.w900,
    letterSpacing: 1.5,
    color: AppColors.mauve,
  );
  static const label = TextStyle(
    fontSize: 11,
    height: 1.35,
    fontWeight: FontWeight.w700,
    color: AppColors.muted,
  );
  static const caption = TextStyle(
    fontSize: 10,
    height: 1.4,
    color: AppColors.muted,
  );
}
