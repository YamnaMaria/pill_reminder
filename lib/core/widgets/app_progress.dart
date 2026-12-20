import 'package:flutter/material.dart';

import '../theme/index.dart';

/// Unified progress indicators: flat linear, gradient bar, and circular ring.
class AppProgress extends StatelessWidget {
  const AppProgress.linear({
    super.key,
    required this.value,
    this.color = AppColors.primary,
    this.backgroundColor = AppColors.line,
    this.height = 6,
    this.borderRadius = 12,
  })  : _kind = _ProgressKind.linear,
        gradient = null,
        size = 0,
        strokeWidth = 0,
        center = null;

  const AppProgress.bar({
    super.key,
    required this.value,
    this.gradient = AppGradients.medicine,
    this.backgroundColor = AppColors.line,
    this.height = 8,
    this.borderRadius = AppRadius.pill,
  })  : _kind = _ProgressKind.bar,
        color = null,
        size = 0,
        strokeWidth = 0,
        center = null;

  const AppProgress.ring({
    super.key,
    required this.value,
    this.size = 72,
    this.strokeWidth = 7,
    this.color = AppColors.champagne,
    this.backgroundColor = AppColors.white24,
    this.center,
  })  : _kind = _ProgressKind.ring,
        gradient = null,
        height = 0,
        borderRadius = 0;

  final _ProgressKind _kind;
  final double? value;
  final Color? color;
  final Color backgroundColor;
  final Gradient? gradient;
  final double height;
  final double borderRadius;
  final double size;
  final double strokeWidth;
  final Widget? center;

  @override
  Widget build(BuildContext context) {
    final clamped = value?.clamp(0.0, 1.0).toDouble();

    switch (_kind) {
      case _ProgressKind.linear:
        return ClipRRect(
          borderRadius: BorderRadius.circular(borderRadius),
          child: SizedBox(
            height: height,
            child: LinearProgressIndicator(
              value: clamped,
              color: color,
              backgroundColor: backgroundColor,
            ),
          ),
        );
      case _ProgressKind.bar:
        return ClipRRect(
          borderRadius: BorderRadius.circular(borderRadius),
          child: SizedBox(
            height: height,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(color: backgroundColor),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: clamped ?? 0,
                    heightFactor: 1,
                    child: DecoratedBox(
                      decoration: BoxDecoration(gradient: gradient),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      case _ProgressKind.ring:
        return SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox.expand(
                child: CircularProgressIndicator(
                  value: clamped,
                  strokeWidth: strokeWidth,
                  backgroundColor: backgroundColor,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    color ?? AppColors.primary,
                  ),
                  strokeCap: StrokeCap.round,
                ),
              ),
              if (center != null) center!,
            ],
          ),
        );
    }
  }
}

enum _ProgressKind { linear, bar, ring }
