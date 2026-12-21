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
    this.compact = false,
    this.showBackButton = false,
    this.onBack,
  });

  final String title;
  final String? subtitle;
  final String? eyebrow;
  final IconData? actionIcon;
  final VoidCallback? onAction;
  final bool compact;
  final bool showBackButton;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final titleGap = compact ? 4.0 : 8.0;
    final subtitleGap = compact ? 2.0 : 4.0;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (showBackButton) ...[
          IconButton(
            onPressed: onBack ?? () => Navigator.of(context).maybePop(),
            icon: const Icon(
              Icons.arrow_back_rounded,
              color: AppColors.ink,
            ),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(
              minWidth: 38,
              minHeight: 38,
            ),
          ),
          SizedBox(width: compact ? 6 : 10),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (eyebrow != null) ...[
                AppText.label.mauve.bold(
                  eyebrow!,
                  letterSpacing: 1.5,
                ),
                AppGap.vertical(titleGap),
              ],
              // Title + subtitle grouped so back button centers against both
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (compact)
                    AppText.title(title)
                  else
                    AppText.display(title),
                  if (subtitle != null) ...[
                    AppGap.vertical(subtitleGap),
                    AppText.bodySmall.muted(subtitle!),
                  ],
                ],
              ),
            ],
          ),
        ),
        if (actionIcon != null) ...[
          SizedBox(width: compact ? 8 : 12),
          Material(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(compact ? 12 : 15),
            child: InkWell(
              onTap: onAction,
              borderRadius: BorderRadius.circular(compact ? 12 : 15),
              child: SizedBox(
                width: compact ? 40 : 46,
                height: compact ? 40 : 46,
                child: Icon(
                  actionIcon,
                  color: AppColors.white,
                  size: compact ? 20 : 22,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}