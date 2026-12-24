import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:pill_reminder/core/theme/app_colors.dart';

class AnimatedOrb extends StatefulWidget {
  final double size;
  final double progress;
  final bool motionEnabled;

  const AnimatedOrb({
    super.key,
    this.size = 184,
    required this.progress,
    this.motionEnabled = true,
  });

  @override
  State<AnimatedOrb> createState() => _AnimatedOrbState();
}

class _AnimatedOrbState extends State<AnimatedOrb>
    with SingleTickerProviderStateMixin {
  late final AnimationController controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 4200),
  )..repeat();
  final _glassCache = _GlassPictureCache();

  @override
  void dispose() {
    controller.dispose();
    _glassCache.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final target = widget.progress.clamp(0.0, 1.0);
    final isCurrentRoute = ModalRoute.of(context)?.isCurrent ?? true;

    return TickerMode(
      enabled: isCurrentRoute && widget.motionEnabled,
      child: RepaintBoundary(
        child: SizedBox(
          width: widget.size,
          height: widget.size,
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(end: target),
            duration: const Duration(milliseconds: 1100),
            curve: Curves.easeInOutCubic,
            builder: (context, animatedProgress, _) => AnimatedBuilder(
              animation: controller,
              builder: (context, _) => CustomPaint(
                size: Size(widget.size, widget.size),
                painter: _GlassPainter(
                  progress: animatedProgress,
                  phase: controller.value * math.pi * 2,
                  cache: _glassCache,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Retains the expensive, non-animated glass artwork as a Picture. It is
/// recreated only when the logical paint size changes.
class _GlassPictureCache {
  ui.Picture? picture;
  Size? size;

  void dispose() {
    picture?.dispose();
    picture = null;
    size = null;
  }

  void ensure(Size nextSize) {
    if (picture != null && size == nextSize) return;
    picture?.dispose();
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    _GlassPainter.drawStatic(canvas, nextSize);
    picture = recorder.endRecording();
    size = nextSize;
  }
}

class _GlassPainter extends CustomPainter {
  final double progress;
  final double phase;
  final _GlassPictureCache cache;

  _GlassPainter({required this.progress, required this.phase, required this.cache});

  static void drawStatic(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final s = size.shortestSide;
    final center = Offset(cx, cy);

    canvas.drawCircle(
      center,
      s * .48,
      Paint()
        ..shader = const RadialGradient(colors: [
          AppColors.toneffdad5ff,
          AppColors.toneffb8dfff,
          AppColors.toneffb7f4f1,
        ]).createShader(Rect.fromCircle(center: center, radius: s * .48)),
    );
    canvas.drawCircle(
      center,
      s * .48,
      Paint()
        ..color = AppColors.toneff8175e8.withValues(alpha: .15)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16),
    );

    final top = cy - s * .34;
    final bottom = cy + s * .34;
    final halfTop = s * .205;
    final halfBottom = s * .145;
    final glass = Path()
      ..moveTo(cx - halfTop, top)
      ..lineTo(cx - halfBottom, bottom - s * .025)
      ..quadraticBezierTo(cx, bottom + s * .025, cx + halfBottom, bottom - s * .025)
      ..lineTo(cx + halfTop, top)
      ..close();

    canvas.drawPath(
      glass.shift(Offset(0, s * .018)),
      Paint()
        ..color = AppColors.toneff414ba9.withValues(alpha: .15)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );
    canvas.drawPath(
      glass,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.tone66ffffff, AppColors.tone22d6f8ff,
            AppColors.tone557fceff, AppColors.tone33ffffff],
        ).createShader(Rect.fromLTWH(cx - halfTop, top, halfTop * 2, bottom - top)),
    );
    canvas.drawPath(
      glass,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.white, AppColors.toneaa9b9bff,
            AppColors.toneccffffff, AppColors.toneaa6de6f1],
        ).createShader(Rect.fromLTWH(cx - halfTop, top, halfTop * 2, bottom - top))
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * .018
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, top), width: halfTop * 2, height: s * .055),
      Paint()
        ..color = AppColors.white.withValues(alpha: .85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * .016,
    );

    final highlight = Path()
      ..moveTo(cx - halfTop + s * .025, top + s * .04)
      ..quadraticBezierTo(cx - halfTop + s * .035, cy,
          cx - halfBottom + s * .035, bottom - s * .09);
    canvas.drawPath(
      highlight,
      Paint()
        ..color = AppColors.white.withValues(alpha: .75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * .018
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );
    canvas.drawLine(
      Offset(cx + halfTop - s * .025, top + s * .08),
      Offset(cx + halfBottom - s * .025, bottom - s * .12),
      Paint()..color = AppColors.white.withValues(alpha: .5)..strokeWidth = s * .012
        ..strokeCap = StrokeCap.round,
    );
    final sparkle = Offset(cx + s * .31, cy - s * .28);
    canvas.drawCircle(sparkle, s * .018, Paint()
      ..color = AppColors.white.withValues(alpha: .9)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
    canvas.drawCircle(sparkle, s * .009, Paint()..color = AppColors.white);
  }

  @override
  void paint(Canvas canvas, Size size) {
    cache.ensure(size);
    canvas.drawPicture(cache.picture!);

    final cx = size.width / 2;
    final cy = size.height / 2;
    final s = size.shortestSide;
    final top = cy - s * .34;
    final bottom = cy + s * .34;
    final halfTop = s * .205;
    final halfBottom = s * .145;
    final glass = Path()
      ..moveTo(cx - halfTop, top)
      ..lineTo(cx - halfBottom, bottom - s * .025)
      ..quadraticBezierTo(cx, bottom + s * .025, cx + halfBottom, bottom - s * .025)
      ..lineTo(cx + halfTop, top)
      ..close();

    final fillHeight = (bottom - top) * progress;
    final waterY = bottom - fillHeight;
    if (progress <= 0) return;

    canvas.save();
    canvas.clipPath(glass);
    final wave = Path()..moveTo(cx - s * .28, waterY);
    for (double x = -s * .28; x <= s * .28; x += 2) {
      final y = waterY + math.sin((x / s * 13) + phase) * s * .012 +
          math.sin((x / s * 7) - phase * .7) * s * .008;
      wave.lineTo(cx + x, y);
    }
    wave..lineTo(cx + s * .28, bottom + s * .1)
        ..lineTo(cx - s * .28, bottom + s * .1)..close();
    canvas.drawPath(
      wave,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.toneffb8f9ff, AppColors.toneff59ddf1,
            AppColors.waterDeep, AppColors.toneff7656e9],
        ).createShader(Rect.fromLTWH(cx - halfTop, waterY, halfTop * 2, bottom - waterY + 10)),
    );
    canvas.drawPath(
      Path()..moveTo(cx - halfTop, waterY)
        ..quadraticBezierTo(cx, waterY + math.sin(phase) * s * .012, cx + halfTop, waterY),
      Paint()..color = AppColors.white.withValues(alpha: .8)
        ..style = PaintingStyle.stroke..strokeWidth = 1.7,
    );
    for (int i = 0; i < 5; i++) {
      final bx = cx + math.sin(phase * .8 + i * 2.1) * s * (.065 + i * .012);
      final travel = (phase / (math.pi * 2) + i * .21) % 1;
      final by = bottom - travel * fillHeight;
      if (by > waterY + 3) {
        final r = s * (.009 + (i % 3) * .004);
        canvas.drawCircle(Offset(bx, by), r,
            Paint()..color = AppColors.white.withValues(alpha: .45));
        canvas.drawCircle(Offset(bx, by), r, Paint()
          ..color = AppColors.white.withValues(alpha: .7)
          ..style = PaintingStyle.stroke..strokeWidth = .8);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _GlassPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.phase != phase;
}
