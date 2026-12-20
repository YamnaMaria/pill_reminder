import 'package:flutter/material.dart';

import '../theme/index.dart';

/// Shared surface card covering standard, glass-luxe, and soft-bordered styles.
class AppCard extends StatelessWidget {
  const AppCard({
    required this.child,
    super.key,
    this.padding = const EdgeInsets.all(AppDimensions.cardPadding),
    this.color = AppColors.surface,
    this.radius = AppRadius.large,
    this.border,
    this.gradient,
    this.shadow = AppShadows.card,
    this.onTap,
  });

  /// Frosted translucent surface matching the original hero & dashboard cards.
  factory AppCard.luxe({
    Key? key,
    required Widget child,
    EdgeInsetsGeometry padding = const EdgeInsets.all(
      AppDimensions.cardPadding,
    ),
    Gradient? gradient,
    Color? color,
    double radius = AppRadius.extraLarge,
    bool shadow = true,
    VoidCallback? onTap,
  }) =>
      AppCard(
        key: key,
        padding: padding,
        gradient: gradient,
        color: gradient == null
            ? (color ?? AppColors.surface.withValues(alpha: .88))
            : AppColors.surface,
        radius: radius,
        border: Border.all(
          color: AppColors.white.withValues(alpha: .92),
          width: 1.25,
        ),
        shadow: shadow ? AppShadows.card : const [],
        onTap: onTap,
        child: child,
      );

  /// Clean flat bordered card (medicine cards, help cards, schedule rows).
  factory AppCard.soft({
    Key? key,
    required Widget child,
    EdgeInsetsGeometry padding = const EdgeInsets.all(
      AppDimensions.cardPadding,
    ),
    Color color = AppColors.surface,
    Color borderColor = AppColors.line,
    double radius = 21,
    List<BoxShadow>? shadow,
    VoidCallback? onTap,
  }) =>
      AppCard(
        key: key,
        padding: padding,
        color: color,
        radius: radius,
        border: Border.all(color: borderColor),
        shadow: shadow,
        onTap: onTap,
        child: child,
      );

  /// Borderless tinted callout container (info banners, daily target previews).
  factory AppCard.tinted({
    Key? key,
    required Widget child,
    Color color = AppColors.blush,
    EdgeInsetsGeometry padding = const EdgeInsets.all(16),
    double radius = 16,
  }) =>
      AppCard(
        key: key,
        padding: padding,
        color: color,
        radius: radius,
        shadow: null,
        child: child,
      );

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final double radius;
  final BoxBorder? border;
  final Gradient? gradient;
  final List<BoxShadow>? shadow;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: gradient == null ? color : null,
        gradient: gradient,
        borderRadius: BorderRadius.circular(radius),
        border: border,
        boxShadow: shadow,
      ),
      child: child,
    );
    if (onTap == null) return content;
    return Material(
      color: AppColors.transparent,
      borderRadius: BorderRadius.circular(radius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(radius),
        child: content,
      ),
    );
  }
}
