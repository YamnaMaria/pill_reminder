import 'package:flutter/material.dart';
import '../theme/index.dart';
import 'index.dart';

class AppPageHeader extends StatelessWidget {
  const AppPageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.eyebrow,
    this.actionIcon,
    this.onAction,
  });

  final String title;
  final String? subtitle;
  final String? eyebrow;
  final IconData? actionIcon;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (eyebrow != null) ...[
                AppText.label.mauve.bold(
                  eyebrow!,
                  letterSpacing: 1.5,
                ),
                const AppGap.sm(),
              ],
              AppText.display(title),
              if (subtitle != null) ...[
                const AppGap.sm(),
                AppText.bodySmall.muted(subtitle!),
              ],
            ],
          ),
        ),
        if (actionIcon != null)
          Material(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(15),
            child: InkWell(
              onTap: onAction,
              borderRadius: BorderRadius.circular(15),
              child: SizedBox(
                width: 46,
                height: 46,
                child: Icon(
                  actionIcon,
                  color: AppColors.white,
                  size: 22,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
