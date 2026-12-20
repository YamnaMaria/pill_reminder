import 'package:flutter/material.dart';

import '../theme/index.dart';
import 'app_gap.dart';
import 'app_icon.dart';
import 'app_text.dart';

/// Reusable empty-state display with optional tinted circular icon badge and CTA.
class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    super.key,
    required this.title,
    this.message,
    this.icon,
    this.iconColor = AppColors.mauve,
    this.iconBackground,
    this.iconSize = 30,
    this.iconBoxSize,
    this.padding = const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
    this.action,
  });

  final String title;
  final String? message;
  final IconData? icon;
  final Color iconColor;
  final Color? iconBackground;
  final double iconSize;
  final double? iconBoxSize;
  final EdgeInsetsGeometry padding;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
        padding: padding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              if (iconBackground != null)
                AppIcon.box(
                  icon!,
                  boxSize: iconBoxSize ?? 72,
                  size: iconSize,
                  color: iconColor,
                  background: iconBackground,
                  circle: true,
                )
              else
                Icon(icon, size: iconSize, color: iconColor),
              const AppGap.vertical(12),
            ],
            AppText.subtitle.ink(
              title,
              textAlign: TextAlign.center,
              weight: FontWeight.w800,
            ),
            if (message != null) ...[
              const AppGap.xs(),
              AppText.bodySmall.muted(
                message!,
                textAlign: TextAlign.center,
                height: 1.5,
              ),
            ],
            if (action != null) ...[const AppGap.vertical(19), action!],
          ],
        ),
      );
}
