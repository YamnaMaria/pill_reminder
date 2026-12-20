import 'package:flutter/material.dart';

import '../theme/index.dart';

/// Centralized icon container supporting tinted squares, gradients, and circles.
class AppIcon extends StatelessWidget {
  const AppIcon(
    this.icon, {
    super.key,
    this.size = 20,
    this.color = AppColors.primary,
    this.background,
    this.gradient,
    this.boxSize,
    this.padding = 8,
    this.radius = 13,
    this.circle = false,
  });

  factory AppIcon.box(
    IconData icon, {
    Key? key,
    double boxSize = 39,
    double size = 19,
    Color color = AppColors.mauve,
    Color? background = AppColors.lilac,
    Gradient? gradient,
    double radius = 13,
    bool circle = false,
  }) =>
      AppIcon(
        icon,
        key: key,
        boxSize: boxSize,
        size: size,
        color: color,
        background: gradient == null ? background : null,
        gradient: gradient,
        radius: radius,
        circle: circle,
      );

  final IconData icon;
  final double size;
  final Color color;
  final Color? background;
  final Gradient? gradient;
  final double? boxSize;
  final double padding;
  final double radius;
  final bool circle;

  @override
  Widget build(BuildContext context) => Container(
        width: boxSize,
        height: boxSize,
        padding: boxSize == null ? EdgeInsets.all(padding) : null,
        alignment: boxSize == null ? null : Alignment.center,
        decoration: BoxDecoration(
          color: gradient == null ? background : null,
          gradient: gradient,
          shape: circle ? BoxShape.circle : BoxShape.rectangle,
          borderRadius: circle ? null : BorderRadius.circular(radius),
        ),
        child: Icon(icon, size: size, color: color),
      );
}
