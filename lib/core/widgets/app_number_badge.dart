import 'package:flutter/material.dart';

import '../theme/index.dart';
import 'app_text.dart';

/// Compact rounded badge displaying a step number or count.
class AppNumberBadge extends StatelessWidget {
  const AppNumberBadge(
    this.value, {
    super.key,
    this.size = 22,
    this.radius = 7,
    this.backgroundColor = AppColors.blush,
    this.textColor = AppColors.primary,
    this.fontSize = 11,
  });

  final Object value;
  final double size;
  final double radius;
  final Color backgroundColor;
  final Color textColor;
  final double fontSize;

  @override
  Widget build(BuildContext context) => Container(
        height: size,
        width: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(radius),
        ),
        child: AppText.label(
          '$value',
          color: textColor,
          size: fontSize,
          weight: FontWeight.w800,
        ),
      );
}
