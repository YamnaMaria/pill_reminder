import 'package:flutter/material.dart';
import '../../core/theme/index.dart';

import 'app_text.dart';

class AppEmptyState extends StatelessWidget {
  const AppEmptyState(
      {required this.title,
      super.key,
      this.message,
      this.icon = Icons.inbox_outlined,
      this.action});
  final String title;
  final String? message;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(
            vertical: AppSpacing.section, horizontal: AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 34, color: AppColors.muted),
            const SizedBox(height: AppSpacing.md),
            AppText(title,
                textAlign: TextAlign.center, style: AppTypography.subtitle),
            if (message != null) ...[
              const SizedBox(height: AppSpacing.xs),
              AppText(message!,
                  textAlign: TextAlign.center, style: AppTypography.bodySmall),
            ],
            if (action != null) ...[
              const SizedBox(height: AppSpacing.lg),
              action!
            ],
          ],
        ),
      );
}
