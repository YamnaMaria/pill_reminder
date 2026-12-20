import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:pill_reminder/core/notifications/index.dart';
import 'package:pill_reminder/core/routing/app_routes.dart';
import 'package:pill_reminder/core/state/app_store.dart';
import 'package:pill_reminder/core/theme/index.dart';
import 'package:pill_reminder/core/widgets/index.dart';
import 'package:pill_reminder/features/health/index.dart';
import 'package:pill_reminder/features/home/index.dart';
import 'package:pill_reminder/features/insights/index.dart';
import 'package:pill_reminder/features/medicine/index.dart';
import 'package:pill_reminder/features/water/index.dart';

import 'widgets/curved_navigation.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  int _index = 0;
  AndroidReliabilityStatus _reliabilityStatus =
      AndroidReliabilityStatus.fallback;

  late final AnimationController _glowController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  )..repeat(reverse: true);

  late final List<Widget> _pages = [
    HomeScreen(onViewAllMedicines: () => _changeTab(2)),
    const WaterScreen(),
    const MedicinesScreen(),
    const InsightsScreen(),
    const HealthScreen(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    NotificationService.instance.routeIntent.addListener(_handleRouteIntent);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _refreshReliability();
      await NotificationService.instance.checkLaunchDetailsAfterFirstFrame();
      await NotificationService.instance.reconcile();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _onResumed();
    }
  }

  Future<void> _onResumed() async {
    await AppStore.instance.reloadFromStorage();
    await AppStore.instance.touchLastActive();
    await _refreshReliability();
    await NotificationService.instance.reconcile();
  }

  Future<void> _refreshReliability() async {
    final status = await AndroidReliabilityService.instance.getStatus();
    if (!mounted) return;
    setState(() => _reliabilityStatus = status);
  }

  void _handleRouteIntent() {
    final intent = NotificationService.instance.routeIntent.value;
    if (intent == null || !mounted) return;
    NotificationService.instance.routeIntent.value = null;
    _changeTab(intent.tabIndex.clamp(0, _pages.length - 1));
  }

  void _changeTab(int value) {
    if (value == _index) return;
    HapticFeedback.selectionClick();
    NotificationService.instance.currentTabIndex = value;
    setState(() => _index = value);
  }

  Future<void> _openSettings() async {
    await context.push(AppRoutes.settings);
    if (mounted) {
      await _refreshReliability();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    NotificationService.instance.routeIntent.removeListener(_handleRouteIntent);
    _glowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    extendBody: true,
    backgroundColor: AppColors.canvas,
    body: FlowingBackground(
      child: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            IndexedStack(
              index: _index,
              children: List.generate(
                _pages.length,
                (i) => TickerMode(
                  enabled: _index == i,
                  child: IgnorePointer(
                    ignoring: _index != i,
                    child: _pages[i],
                  ),
                ),
              ),
            ),
            Positioned(
              top: 12,
              right: 16,
              child: _TopSettingsButton(
                hasBlocker: _reliabilityStatus.hasCriticalBlocker,
                hasWarning: _reliabilityStatus.hasWarning,
                onTap: _openSettings,
              ),
            ),
          ],
        ),
      ),
    ),
    bottomNavigationBar: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(13, 0, 13, 10),
        child: CurvedNavigation(
          selectedIndex: _index,
          glowController: _glowController,
          onSelect: _changeTab,
        ),
      ),
    ),
  );
}

class _TopSettingsButton extends StatelessWidget {
  const _TopSettingsButton({
    required this.hasBlocker,
    required this.hasWarning,
    required this.onTap,
  });

  final bool hasBlocker;
  final bool hasWarning;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.surface.withValues(alpha: 0.92),
    borderRadius: BorderRadius.circular(16),
    elevation: 2,
    shadowColor: AppColors.primary.withValues(alpha: 0.14),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 44,
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppColors.primary.withValues(alpha: 0.10),
          ),
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            const Icon(
              Icons.tune_rounded,
              size: 21,
              color: AppColors.ink,
            ),
            if (hasBlocker || hasWarning)
              Positioned(
                top: -3,
                right: -3,
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: hasBlocker ? AppColors.danger : AppColors.warm,
                    border: Border.all(color: AppColors.surface, width: 1.5),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
