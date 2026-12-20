import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:pill_reminder/core/theme/app_gradients.dart';
import 'package:pill_reminder/core/theme/app_colors.dart';
import 'package:flutter/services.dart';

import 'package:pill_reminder/core/l10n/app_strings.dart';
import 'package:pill_reminder/core/widgets/flowing_background.dart';
import 'package:pill_reminder/features/home/index.dart';
import 'package:pill_reminder/features/water/index.dart';
import 'package:pill_reminder/features/medicine/index.dart';
import 'package:pill_reminder/features/insights/index.dart';
import 'package:pill_reminder/features/profile/index.dart';

import 'package:pill_reminder/core/widgets/app_text.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with TickerProviderStateMixin {
  int index = 0;

  late final AnimationController glowController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  )..repeat(reverse: true);

  late final AnimationController indicatorController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 550),
  );

  late final List<Widget> pages = [
    HomeScreen(onViewAllMedicines: () => changeTab(2)),
    const WaterScreen(),
    const MedicinesScreen(),
    const InsightsScreen(),
    const ProfileScreen(),
  ];

  void changeTab(int value) {
    if (value == index) return;

    HapticFeedback.selectionClick();

    setState(() {
      index = value;
    });

    indicatorController.forward(from: 0);
  }

  @override
  void dispose() {
    glowController.dispose();
    indicatorController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      backgroundColor: AppColors.canvas,
      body: FlowingBackground(
        child: SafeArea(
          bottom: false,
          child: IndexedStack(
            index: index,
            children: List.generate(
              pages.length,
              (i) => TickerMode(
                enabled: index == i,
                child: IgnorePointer(
                  ignoring: index != i,
                  child: pages[i],
                ),
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(13, 0, 13, 10),
          child: _CurvedNavigation(
            selectedIndex: index,
            glowController: glowController,
            onSelect: changeTab,
          ),
        ),
      ),
    );
  }
}

class _CurvedNavigation extends StatelessWidget {
  final int selectedIndex;
  final AnimationController glowController;
  final ValueChanged<int> onSelect;

  const _CurvedNavigation({
    required this.selectedIndex,
    required this.glowController,
    required this.onSelect,
  });

  static const List<IconData> icons = [
    Icons.auto_awesome_rounded,
    Icons.water_drop_rounded,
    Icons.medication_rounded,
    Icons.insights_rounded,
    Icons.person_rounded,
  ];

  static const List<String> labels = [
    AppStrings.today,
    AppStrings.water,
    AppStrings.pills,
    AppStrings.insights,
    AppStrings.profile,
  ];

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: glowController,
      builder: (context, child) {
        final glow = .12 + glowController.value * .12;

        return SizedBox(
          height: 88,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Curved background with a smooth dip at the selected tab
              Positioned.fill(
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(
                    end: (selectedIndex * 2 + 1) / 10,
                  ),
                  duration: const Duration(milliseconds: 480),
                  curve: Curves.easeInOutCubic,
                  builder: (context, centerFraction, _) {
                    return CustomPaint(
                      painter: _NavBackgroundPainter(
                        glow: glow,
                        centerFraction: centerFraction,
                      ),
                    );
                  },
                ),
              ),

              // Navigation items
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(5, 24, 5, 5),
                  child: Row(
                    children: List.generate(5, (i) {
                      return Expanded(
                        child: _NavButton(
                          icon: icons[i],
                          label: labels[i],
                          selected: selectedIndex == i,
                          onTap: () => onSelect(i),
                        ),
                      );
                    }),
                  ),
                ),
              ),

              // Floating active indicator sitting in the dip
              AnimatedAlign(
                duration: const Duration(milliseconds: 480),
                curve: Curves.easeInOutCubic,
                alignment: Alignment(
                  -1 + selectedIndex * .5,
                  -1,
                ),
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
                              color: AppColors.aquaBright
                                  .withValues(alpha: glow + .12),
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
                          icons[selectedIndex],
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
}

class _NavButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _NavButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          mainAxisSize: MainAxisSize.max,
          children: [
            AnimatedOpacity(
              duration: const Duration(milliseconds: 220),
              opacity: selected ? 0 : 1,
              child: AnimatedScale(
                duration: const Duration(milliseconds: 350),
                scale: selected ? .65 : 1,
                curve: Curves.easeOutBack,
                child: Icon(
                  icon,
                  size: 21,
                  color: AppColors.periwinkle,
                ),
              ),
            ),
            const SizedBox(height: 5),
            AnimatedOpacity(
              duration: const Duration(milliseconds: 250),
              opacity: selected ? 1 : .75,
              child: AppText(
                label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 9,
                  letterSpacing: .15,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                  color: selected ? AppColors.aquaLight : AppColors.periwinkle,
                ),
              ),
            ),
            const SizedBox(height: 5),
          ],
        ),
      ),
    );
  }
}

class _NavBackgroundPainter extends CustomPainter {
  final double glow;
  final double centerFraction; // 0..1, horizontal center of the dip

  _NavBackgroundPainter({
    required this.glow,
    required this.centerFraction,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w * centerFraction;

    // Width of the smooth dip (half-width)
    final dipHalf = math.min(54.0, math.min(cx, w - cx) * .99);
    // How deep the dip goes
    final dipDepth = 26.0;
    // Top edge of the bar (flat part)
    final top = 32.0;

    final path = Path()
      ..moveTo(0, top)
      ..lineTo(cx - dipHalf, top)
      // Smooth concave dip (cubic bezier)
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

    // Shadow
    canvas.drawPath(
      path.shift(const Offset(0, 7)),
      Paint()
        ..color = AppColors.navShadow.withValues(alpha: .23)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 17),
    );

    // Royal gradient
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.navTop,
            AppColors.navMiddle,
            AppColors.navBottom,
          ],
        ).createShader(Offset.zero & size),
    );

    // Top glass reflection
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.white.withValues(alpha: .17)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    // Subtle aqua lower glow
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
