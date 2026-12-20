import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:pill_reminder/core/theme/app_colors.dart';

/// Soft ambient animated backdrop.
/// Passes [child] outside [AnimatedBuilder] and wraps glows in [RepaintBoundary]
/// so the active tab subtree never rebuilds on animation ticks.
class FlowingBackground extends StatefulWidget {
  const FlowingBackground({super.key, required this.child});
  final Widget child;

  @override
  State<FlowingBackground> createState() => _FlowingBackgroundState();
}

class _FlowingBackgroundState extends State<FlowingBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 14),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _controller,
        child: widget.child,
        builder: (_, child) {
          final t = _controller.value * math.pi * 2;
          return Stack(
            children: [
              const Positioned.fill(child: ColoredBox(color: AppColors.canvas)),
              Positioned(
                top: -105 + math.sin(t) * 18,
                right: -90,
                child: RepaintBoundary(
                  child: _Glow(
                    size: 260,
                    color: AppColors.lilac.withValues(alpha: .78),
                  ),
                ),
              ),
              Positioned(
                top: 250 + math.cos(t) * 20,
                left: -135,
                child: RepaintBoundary(
                  child: _Glow(
                    size: 250,
                    color: AppColors.ice.withValues(alpha: .92),
                  ),
                ),
              ),
              Positioned(
                bottom: -100 + math.sin(t + 1) * 15,
                right: -100,
                child: RepaintBoundary(
                  child: _Glow(
                    size: 240,
                    color: AppColors.sageLight.withValues(alpha: .88),
                  ),
                ),
              ),
              if (child != null) child,
            ],
          );
        },
      );
}

class _Glow extends StatelessWidget {
  const _Glow({required this.size, required this.color});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient:
                RadialGradient(colors: [color, color.withValues(alpha: 0)]),
          ),
        ),
      );
}
