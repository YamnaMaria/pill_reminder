import 'package:flutter/material.dart';

import '../theme/index.dart';
import 'app_gap.dart';
import 'app_text.dart';

/// Shared compact row tile for settings, activity feeds, and dose lists.
class AppTile extends StatelessWidget {
  const AppTile({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
    this.titleColor = AppColors.ink,
    this.titleSize = 12,
    this.subtitleSize = 10,
    this.padding = const EdgeInsets.symmetric(vertical: 12),
    this.showChevronWhenNoTrailing = false,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color titleColor;
  final double titleSize;
  final double subtitleSize;
  final EdgeInsetsGeometry padding;
  final bool showChevronWhenNoTrailing;

  @override
  Widget build(BuildContext context) {
    final row = Padding(
      padding: padding,
      child: Row(
        children: [
          if (leading != null) ...[leading!, const AppGap.horizontal(12)],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText.cardTitle(title, size: titleSize, color: titleColor),
                if (subtitle != null) ...[
                  const AppGap.vertical(3),
                  AppText.caption(subtitle!, size: subtitleSize),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[
            const AppGap.horizontal(8),
            trailing!,
          ] else if (showChevronWhenNoTrailing)
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.muted,
              size: 19,
            ),
        ],
      ),
    );

    if (onTap == null) return row;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.medium),
      child: row,
    );
  }
}
