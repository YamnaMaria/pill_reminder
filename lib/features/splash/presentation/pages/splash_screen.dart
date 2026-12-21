import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:pill_reminder/core/l10n/app_strings.dart';
import 'package:pill_reminder/core/routing/app_routes.dart';
import 'package:pill_reminder/core/state/app_store.dart';
import 'package:pill_reminder/core/theme/index.dart';
import 'package:pill_reminder/core/widgets/index.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  // ---- Controllers ----
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );
  late final AnimationController _breath = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );
  late final AnimationController _progress = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );
  late final AnimationController _ambient = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 16),
  );
  late final AnimationController _exit = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 480),
  );

  // ---- Animations ----
  late final Animation<double> _breathCurve;
  late final Animation<double> _breathScale;
  late final Animation<double> _glowScale;
  late final Animation<double> _float;

  late final Animation<double> _logoFade;
  late final Animation<double> _logoScale;
  late final Animation<Offset> _logoSlide;

  late final Animation<double> _textFade;
  late final Animation<Offset> _textSlide;
  late final Animation<double> _progressFade;


  bool _failed = false;
  bool _starting = false;
  bool _reducedMotion = false;

  @override
  void initState() {
    super.initState();

    _breathCurve = CurvedAnimation(parent: _breath, curve: Curves.easeInOut);
    _breathScale = Tween<double>(begin: 1, end: 1.035).animate(_breathCurve);
    _glowScale = Tween<double>(begin: .92, end: 1.12).animate(_breathCurve);
    _float = Tween<double>(begin: 0, end: -5).animate(_breathCurve);

    _logoFade = CurvedAnimation(
      parent: _intro,
      curve: const Interval(0, .5, curve: Curves.easeOut),
    );
    _logoScale = Tween<double>(begin: .8, end: 1).animate(
      CurvedAnimation(
        parent: _intro,
        curve: const Interval(0, .7, curve: Curves.easeOutBack),
      ),
    );
    _logoSlide = Tween<Offset>(begin: const Offset(0, .12), end: Offset.zero)
        .animate(
      CurvedAnimation(
        parent: _intro,
        curve: const Interval(0, .7, curve: Curves.easeOutCubic),
      ),
    );

    _textFade = CurvedAnimation(
      parent: _intro,
      curve: const Interval(.35, .9, curve: Curves.easeOut),
    );
    _textSlide = Tween<Offset>(begin: const Offset(0, .2), end: Offset.zero)
        .animate(
      CurvedAnimation(
        parent: _intro,
        curve: const Interval(.35, .9, curve: Curves.easeOutCubic),
      ),
    );

    _progressFade = CurvedAnimation(
      parent: _intro,
      curve: const Interval(.6, 1, curve: Curves.easeOut),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _reducedMotion = MediaQuery.of(context).disableAnimations;
      _start();
    });
  }
  Future<void> _start() async {
    if (_starting || !mounted) return;

    _starting = true;
    if (_failed) setState(() => _failed = false);

    if (_reducedMotion) {
      _intro.value = 1;
    } else {
      _intro.forward(from: 0);
      _breath.repeat(reverse: true);
      _ambient.repeat();
    }

    try {
      await Future.wait([
        AppStore.instance.initialize(),
        _runProgress(),
      ]);

      if (!mounted) return;

      _breath.stop();
      _ambient.stop();

      // Navigate immediately after progress completes.
      // No blank or faded-out splash screen.
      context.go(AppRoutes.home);
    } catch (_) {
      if (!mounted) return;

      _breath.stop();
      _ambient.stop();
      _progress.stop();

      _starting = false;
      setState(() => _failed = true);
    }
  }

  Future<void> _runProgress() async {
    await _progress.forward(from: 0);
  }

  @override
  void dispose() {
    _intro.dispose();
    _breath.dispose();
    _progress.dispose();
    _ambient.dispose();
    _exit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: CustomPaint(painter: _FlowPainter(_ambient)),
          ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildIcon(),
                const AppGap.vertical(26),
                FadeTransition(
                  opacity: _textFade,
                  child: SlideTransition(
                    position: _textSlide,
                    child: Column(
                      children: [
                        AppText.display.ink(
                          AppStrings.appName,
                          letterSpacing: .5,
                        ),
                        const AppGap.vertical(7),
                        AppText.bodySmall.muted(AppStrings.appSubtitle),
                      ],
                    ),
                  ),
                ),
                const AppGap.vertical(48),
                FadeTransition(
                  opacity: _progressFade,
                  child: _buildProgress(),
                ),
                if (_failed) ...[
                  const AppGap.lg(),
                  AppButton.primary(
                    'Try again',
                    expand: false,
                    onPressed: _start,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIcon() {
    return FadeTransition(
      opacity: _logoFade,
      child: SlideTransition(
        position: _logoSlide,
        child: ScaleTransition(
          scale: _logoScale,
          child: SizedBox(
            width: 160,
            height: 160,
            child: Stack(
              alignment: Alignment.center,
              children: [
                ScaleTransition(
                  scale: _glowScale,
                  child: Container(
                    width: 132,
                    height: 132,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          AppColors.primary.withValues(alpha: .20),
                          AppColors.primary.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ),
                // Only the transform is rebuilt per frame; the image is cached.
                AnimatedBuilder(
                  animation: _breathCurve,
                  child: const AppImage(
                    'assets/images/icon.png',
                    width: 112,
                    height: 112,
                  ),
                  builder: (context, child) => Transform.translate(
                    offset: Offset(0, _float.value),
                    child: Transform.scale(
                      scale: _breathScale.value,
                      child: child,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProgress() {
    return SizedBox(
      width: 120,
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: AnimatedBuilder(
              animation: _progress,
              builder: (context, _) => LinearProgressIndicator(
                value: _progress.value,
                minHeight: 3,
                backgroundColor: AppColors.blush.withValues(alpha: .35),
                valueColor: const AlwaysStoppedAnimation<Color>(
                  AppColors.primary,
                ),
              ),
            ),
          ),
          const AppGap.sm(),
          AppText.caption(_failed ? 'INITIALIZATION FAILED' : 'GETTING READY'),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Background
// ---------------------------------------------------------------------------

class _Blob {
  const _Blob({
    required this.color,
    required this.alpha,
    required this.radius,
    required this.cx,
    required this.cy,
    required this.ax,
    required this.ay,
    required this.speed,
    this.phase = 0,
  });

  final Color color;
  final double alpha;
  final double radius; // fraction of width
  final double cx, cy; // base position, fraction of size
  final double ax, ay; // drift amplitude, fraction of size
  final double speed;
  final double phase;
}

const _blobs = <_Blob>[
  _Blob(color: AppColors.primary, alpha: .12, radius: .55,
      cx: .20, cy: .22, ax: .06, ay: .05, speed: 1),
  _Blob(color: AppColors.aquaBright, alpha: .14, radius: .60,
      cx: .82, cy: .80, ax: .05, ay: .05, speed: 1, phase: math.pi),
  _Blob(color: AppColors.blush, alpha: .20, radius: .45,
      cx: .78, cy: .30, ax: .07, ay: .06, speed: .7),
  _Blob(color: AppColors.sageLight, alpha: .22, radius: .42,
      cx: .18, cy: .82, ax: .06, ay: .05, speed: .6, phase: 1.2),
];

/// Soft drifting gradient blobs plus two flowing ribbons.
/// Repaints via [animation] as its listenable, so no widget rebuilds occur.
class _FlowPainter extends CustomPainter {
  _FlowPainter(this.animation) : super(repaint: animation);

  final Animation<double> animation;

  final Paint _blobPaint = Paint();
  final Paint _ribbonPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;

  Size? _shaderSize;
  final List<Shader> _shaders = [];

  /// Shaders are centred on the origin and reused; we translate per blob.
  void _ensureShaders(Size size) {
    if (_shaderSize == size) return;
    _shaderSize = size;
    _shaders
      ..clear()
      ..addAll(_blobs.map(
            (b) => RadialGradient(
          colors: [
            b.color.withValues(alpha: b.alpha),
            b.color.withValues(alpha: 0),
          ],
        ).createShader(
          Rect.fromCircle(center: Offset.zero, radius: size.width * b.radius),
        ),
      ));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation.value;
    const tau = math.pi * 2;
    final w = size.width;
    final h = size.height;

    _ensureShaders(size);

    for (var i = 0; i < _blobs.length; i++) {
      final b = _blobs[i];
      final a = tau * t * b.speed + b.phase;
      canvas.save();
      canvas.translate(
        w * (b.cx + b.ax * math.sin(a)),
        h * (b.cy + b.ay * math.cos(a)),
      );
      _blobPaint.shader = _shaders[i];
      canvas.drawCircle(Offset.zero, w * b.radius, _blobPaint);
      canvas.restore();
    }

    _ribbon(
      canvas, w, h, tau * t,
      y: .30,
      amp: h * .05,
      width: w * .10,
      color: AppColors.primary.withValues(alpha: .07),
    );
    _ribbon(
      canvas, w, h, tau * t + 2,
      y: .68,
      amp: h * .06,
      width: w * .07,
      color: AppColors.waterDeep.withValues(alpha: .06),
    );
  }

  void _ribbon(
      Canvas canvas,
      double w,
      double h,
      double p, {
        required double y,
        required double amp,
        required double width,
        required Color color,
      }) {
    final baseY = h * y;
    final path = Path()..moveTo(-w * .1, baseY);
    path.cubicTo(
      w * .25, baseY + amp * math.sin(p),
      w * .45, baseY - amp * math.sin(p + 1.1),
      w * .60, baseY + amp * math.cos(p),
    );
    path.cubicTo(
      w * .80, baseY - amp * math.cos(p),
      w * 1.0, baseY + amp * math.sin(p + 2.2),
      w * 1.1, baseY,
    );
    _ribbonPaint
      ..color = color
      ..strokeWidth = width;
    canvas.drawPath(path, _ribbonPaint);
  }

  @override
  bool shouldRepaint(covariant _FlowPainter oldDelegate) =>
      oldDelegate.animation != animation;
}