import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:pill_reminder/core/theme/app_colors.dart';

class FlowingBackground extends StatefulWidget {
  final Widget child;
  const FlowingBackground({super.key, required this.child});
  @override
  State<FlowingBackground> createState() => _FlowingBackgroundState();
}

class _FlowingBackgroundState extends State<FlowingBackground>
    with SingleTickerProviderStateMixin {
  late final c =
      AnimationController(vsync: this, duration: const Duration(seconds: 14))
        ..repeat();
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
      animation: c,
      builder: (_, __) {
        final t = c.value * math.pi * 2;
        return Stack(children: [
          Positioned.fill(child: Container(color: AppColors.canvas)),
          Positioned(
              top: -105 + math.sin(t) * 18,
              right: -90,
              child: _Glow(
                  size: 260, color: AppColors.lilac.withValues(alpha: .78))),
          Positioned(
              top: 250 + math.cos(t) * 20,
              left: -135,
              child: _Glow(
                  size: 250, color: AppColors.ice.withValues(alpha: .92))),
          Positioned(
              bottom: -100 + math.sin(t + 1) * 15,
              right: -100,
              child: _Glow(
                  size: 240,
                  color: AppColors.sageLight.withValues(alpha: .88))),
          widget.child,
        ]);
      });
}

class _Glow extends StatelessWidget {
  final double size;
  final Color color;
  const _Glow({required this.size, required this.color});
  @override
  Widget build(BuildContext context) => IgnorePointer(
      child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                  colors: [color, color.withValues(alpha: 0)]))));
}
