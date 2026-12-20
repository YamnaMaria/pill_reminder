import 'package:flutter/material.dart';
import 'package:pill_reminder/core/theme/index.dart';

/// Existing visual card API retained so current screens keep their layout.
class LuxeCard extends StatelessWidget {
  const LuxeCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppDimensions.cardPadding),
    this.gradient,
    this.color,
    this.radius = AppRadius.extraLarge,
    this.shadow = true,
  });

  final Widget child;
  final EdgeInsets padding;
  final Gradient? gradient;
  final Color? color;
  final double radius;
  final bool shadow;

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          gradient: gradient,
          color: gradient == null
              ? (color ?? AppColors.surface.withValues(alpha: .88))
              : null,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(
              color: AppColors.white.withValues(alpha: .92), width: 1.25),
          boxShadow: shadow ? AppShadows.card : const [],
        ),
        child: child,
      );
}
