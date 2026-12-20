import 'package:flutter/material.dart';
import 'package:pill_reminder/core/theme/app_colors.dart';
import 'app_colors.dart';

abstract final class AppShadows {
  static const card = [
    BoxShadow(
        color: AppColors.tone0b25264a, blurRadius: 22, offset: Offset(0, 8)),
  ];
  static const elevated = [
    BoxShadow(
        color: AppColors.tone1825264a, blurRadius: 28, offset: Offset(0, 12)),
  ];
}
