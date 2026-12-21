import 'dart:async';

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
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  )..forward();

  late final Animation<double> _fade = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );
  late final Animation<double> _scale = Tween<double>(
    begin: .88,
    end: 1,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

  bool _failed = false;
  bool _starting = false;

  @override
  void initState() {
    super.initState();
    // Let the native launch screen hand off to a rendered Flutter frame first.
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  Future<void> _start() async {
    if (_starting) return;
    _starting = true;
    try {
      await AppStore.instance.initialize();
      if (mounted) context.go(AppRoutes.home);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
      _starting = false;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.canvas,
        body: Center(
          child: FadeTransition(
            opacity: _fade,
            child: ScaleTransition(
              scale: _scale,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const AppImage('assets/images/icon.png', width: 112, height: 112),
                  const AppGap.vertical(22),
                  AppText.display.ink(AppStrings.appName, letterSpacing: .5),
                  const AppGap.vertical(7),
                  AppText.bodySmall.muted(AppStrings.appSubtitle),
                  const AppGap.vertical(28),
                  if (_failed)
                    AppButton.primary(
                      'Try again',
                      expand: false,
                      onPressed: _start,
                    )
                  else
                    SizedBox(
                      width: 32,
                      child: AppProgress.linear(
                        value: null,
                        height: 3,
                        borderRadius: 10,
                        backgroundColor: AppColors.blush.withValues(alpha: .35),
                        color: AppColors.primary,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
}
