import 'package:flutter/material.dart';

import '../theme/index.dart';
import 'app_gap.dart';
import 'app_text.dart';

/// Unified section heading supporting dashboard titles, action links,
/// form subtitles, and uppercase settings section labels.
class AppSectionHeader extends StatelessWidget {
  const AppSectionHeader(
    this.title, {
    super.key,
    this.subtitle,
    this.action,
    this.onTap,
    this.padding = const EdgeInsets.only(bottom: AppSpacing.md),
    this.isOverline = false,
    this.titleSize,
  });

  /// Uppercase settings group heading with caption subtitle.
  const AppSectionHeader.labeled(
    this.title, {
    super.key,
    required this.subtitle,
  })  : action = null,
        onTap = null,
        padding = const EdgeInsets.only(left: 3, bottom: 11),
        isOverline = true,
        titleSize = null;

  /// Form section heading with subtitle and no bottom padding.
  const AppSectionHeader.form(this.title, {super.key, required this.subtitle})
      : action = null,
        onTap = null,
        padding = EdgeInsets.zero,
        isOverline = false,
        titleSize = 16;

  final String title;
  final String? subtitle;
  final String? action;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final bool isOverline;
  final double? titleSize;

  @override
  Widget build(BuildContext context) {
    final heading = isOverline
        ? AppText.sectionLabel(title)
        : AppText.title.ink(title, size: titleSize);

    final content = subtitle == null
        ? heading
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              heading,
              const AppGap.xs(),
              isOverline
                  ? AppText.caption(subtitle!)
                  : AppText.bodySmall.muted(subtitle!),
            ],
          );

    return Padding(
      padding: padding,
      child: action == null
          ? content
          : Row(
              children: [
                Expanded(child: content),
                GestureDetector(
                  onTap: onTap,
                  child: AppText.bodySmall.mauve.w700(action!),
                ),
              ],
            ),
    );
  }
}
