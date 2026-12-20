import 'package:flutter/material.dart';
import '../../core/theme/index.dart';

import 'app_text.dart';

class AppBadge extends StatelessWidget {
  const AppBadge(
      {required this.label,
      super.key,
      this.color = AppColors.primary,
      this.backgroundColor});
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

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          color: backgroundColor ?? color.withValues(alpha: .10),
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md, vertical: AppSpacing.xs),
          child: AppText(label,
              style: AppTypography.caption.copyWith(
                  color: color, fontSize: 10, fontWeight: FontWeight.w700)),
        ),
      );
}
