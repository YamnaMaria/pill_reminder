import 'package:flutter/material.dart';

import '../theme/index.dart';
import 'app_text.dart';

class AppBadge extends StatelessWidget {
  const AppBadge({
    required this.label,
    super.key,
    this.color = AppColors.primary,
    this.backgroundColor,
    this.radius = AppRadius.pill,
    this.padding = const EdgeInsets.symmetric(
      horizontal: AppSpacing.md,
      vertical: AppSpacing.xs,
    ),
    this.fontSize = 10,
    this.fontWeight = FontWeight.w700,
  });

  factory AppBadge.success(String label, {Key? key}) =>
      AppBadge(key: key, label: label, color: AppColors.success);
  factory AppBadge.warning(String label, {Key? key}) =>
      AppBadge(key: key, label: label, color: AppColors.gold);
  factory AppBadge.error(String label, {Key? key}) =>
      AppBadge(key: key, label: label, color: AppColors.danger);
  factory AppBadge.neutral(String label, {Key? key}) =>
      AppBadge(key: key, label: label, color: AppColors.muted);

  final String label;
  final Color color;
  final Color? backgroundColor;
  final double radius;
  final EdgeInsetsGeometry padding;
  final double fontSize;
  final FontWeight fontWeight;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          color: backgroundColor ?? color.withValues(alpha: .10),
          borderRadius: BorderRadius.circular(radius),
        ),
        child: Padding(
          padding: padding,
          child: AppText.caption(
            label,
            color: color,
            size: fontSize,
            weight: fontWeight,
          ),
        ),
      );
}
