import 'package:flutter/material.dart';
import '../../core/theme/index.dart';

import 'app_text.dart';

class AppSectionHeader extends StatelessWidget {
  const AppSectionHeader(
      {required this.title, super.key, this.actionLabel, this.onAction});
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.md),
        child: Row(
          children: [
            Expanded(child: AppText(title, style: AppTypography.title)),
            if (actionLabel != null && onAction != null)
              TextButton(onPressed: onAction, child: AppText(actionLabel!)),
          ],
        ),
      );
}
