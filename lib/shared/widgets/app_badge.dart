import 'package:flutter/material.dart';
import '../../core/theme/index.dart';

class AppBadge extends StatelessWidget {
  const AppBadge({required this.label, super.key, this.color = AppColors.primary, this.backgroundColor});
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
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
          child: Text(label, style: AppTypography.caption.copyWith(color: color, fontSize: 10, fontWeight: FontWeight.w700)),
        ),
      );
}
