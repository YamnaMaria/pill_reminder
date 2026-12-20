import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:pill_reminder/core/l10n/app_strings.dart';
import 'package:pill_reminder/core/theme/index.dart';
import 'package:pill_reminder/core/widgets/index.dart';

class CurvedNavigation extends StatelessWidget {
  const CurvedNavigation({
    super.key,
    required this.selectedIndex,
    required this.glowController,
    required this.onSelect,
  });

  final int selectedIndex;
  final AnimationController glowController;
  final ValueChanged<int> onSelect;

  static const _icons = [
    Icons.auto_awesome_rounded,
    Icons.water_drop_rounded,
    Icons.medication_rounded,
    Icons.insights_rounded,
    Icons.monitor_heart_rounded,
  ];

  static const _labels = [
    AppStrings.today,
    AppStrings.water,
    AppStrings.pills,
    AppStrings.insights,
    AppStrings.health,
  ];

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: glowController,
        builder: (_, __) {
          final glow = .12 + glowController.value * .12;
          return SizedBox(
            height: 88,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: RepaintBoundary(
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(end: (selectedIndex * 2 + 1) / 10),
                      duration: const Duration(milliseconds: 480),
                      curve: Curves.easeInOutCubic,
                      builder: (_, centerFraction, __) => CustomPaint(
                        painter: _NavBackgroundPainter(
                          glow: glow,
                          centerFraction: centerFraction,
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(5, 24, 5, 5),
                    child: Row(
                      children: List.generate(
                        _icons.length,
                        (i) => Expanded(
                          child: _NavButton(
                            icon: _icons[i],
                            label: _labels[i],
                            selected: selectedIndex == i,
                            onTap: () => onSelect(i),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                AnimatedAlign(
                  duration: const Duration(milliseconds: 480),
                  curve: Curves.easeInOutCubic,
                  alignment: Alignment(-1 + selectedIndex * .5, -1),
                  child: FractionallySizedBox(
                    widthFactor: 1 / 5,
                    child: Center(
                      child: Transform.translate(
                        offset: const Offset(0, -22),
                        child: Container(
                          width: 53,
                          height: 53,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: AppGradients.navActive,
                            border: Border.all(
                              color: AppColors.white.withValues(alpha: .75),
                              width: 2.3,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.aquaBright.withValues(
                                  alpha: glow + .12,
                                ),
                                blurRadius: 20,
                                spreadRadius: 2,
                              ),
                              BoxShadow(
                                color:
                                    AppColors.indigoDeep.withValues(alpha: .30),
                                blurRadius: 13,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: Icon(
                            _icons[selectedIndex],
                            color: AppColors.white,
                            size: 24,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            AnimatedOpacity(
              duration: const Duration(milliseconds: 220),
              opacity: selected ? 0 : 1,
              child: AnimatedScale(
                duration: const Duration(milliseconds: 350),
                scale: selected ? .65 : 1,
                curve: Curves.easeOutBack,
                child: Icon(icon, size: 21, color: AppColors.periwinkle),
              ),
            ),
            const AppGap.vertical(5),
            AnimatedOpacity(
              duration: const Duration(milliseconds: 250),
              opacity: selected ? 1 : .75,
              child: AppText.caption(
                label,
                maxLines: 1,
                size: 9,
                letterSpacing: .15,
                weight: selected ? FontWeight.w800 : FontWeight.w500,
                color: selected ? AppColors.aquaLight : AppColors.periwinkle,
              ),
            ),
            const AppGap.vertical(5),
          ],
        ),
      );
}

class _NavBackgroundPainter extends CustomPainter {
  const _NavBackgroundPainter({
    required this.glow,
    required this.centerFraction,
  });

  final double glow;
  final double centerFraction;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w * centerFraction;
    final dipHalf = math.min(54.0, math.min(cx, w - cx) * .99);
    const dipDepth = 26.0;
    const top = 32.0;

    final path = Path()
      ..moveTo(0, top)
      ..lineTo(cx - dipHalf, top)
      ..cubicTo(
        cx - dipHalf * .55,
        top,
        cx - dipHalf * .50,
        top + dipDepth,
        cx,
        top + dipDepth,
      )
      ..cubicTo(
        cx + dipHalf * .50,
        top + dipDepth,
        cx + dipHalf * .55,
        top,
        cx + dipHalf,
        top,
      )
      ..lineTo(w, top)
      ..lineTo(w, h - 25)
      ..quadraticBezierTo(w, h, w - 25, h)
      ..lineTo(25, h)
      ..quadraticBezierTo(0, h, 0, h - 25)
      ..close();

    canvas.drawPath(
      path.shift(const Offset(0, 7)),
      Paint()
        ..color = AppColors.navShadow.withValues(alpha: .23)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 17),
    );
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.navTop, AppColors.navMiddle, AppColors.navBottom],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.white.withValues(alpha: .17)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    canvas.drawLine(
      Offset(w * .18, h - 2),
      Offset(w * .82, h - 2),
      Paint()
        ..shader = const LinearGradient(
          colors: [
            AppColors.transparent,
            AppColors.navGlow,
            AppColors.transparent,
          ],
        ).createShader(Rect.fromLTWH(0, h - 3, w, 2))
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(covariant _NavBackgroundPainter oldDelegate) =>
      oldDelegate.glow != glow || oldDelegate.centerFraction != centerFraction;
}
