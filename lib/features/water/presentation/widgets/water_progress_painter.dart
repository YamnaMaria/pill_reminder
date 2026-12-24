import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

class WaterProgressPainter extends CustomPainter {
  WaterProgressPainter({
    required this.progress,
    this.strokeWidth = 7,
  });

  final double progress;
  final double strokeWidth;
  Size? _shaderSize;
  Shader? _progressShader;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(
      size.width / 2,
      size.height / 2,
    );

    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;

    final rect = Rect.fromCircle(
      center: center,
      radius: radius,
    );

    final backgroundPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, backgroundPaint);

    final normalizedProgress = progress.clamp(0.0, 1.0);

    if (normalizedProgress <= 0) return;

    if (_shaderSize != size || _progressShader == null) {
      _shaderSize = size;
      _progressShader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          AppColors.primary,
          AppColors.water,
          AppColors.primary,
        ],
      ).createShader(rect);
    }

    final progressPaint = Paint()
      ..shader = _progressShader
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * normalizedProgress,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant WaterProgressPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
