import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:pill_reminder/core/index.dart';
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
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  int _index = 0;
  final Set<int> _visitedTabs = <int>{0};
  bool _exitDialogOpen = false;

  AndroidReliabilityStatus _reliabilityStatus =
      AndroidReliabilityStatus.fallback;

  late final AnimationController _glowController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  )..repeat(reverse: true);

  late final List<Widget> _pages = [
    HomeScreen(
      onViewAllMedicines: () => _changeTab(2),
      onOpenMenu: _openDrawer,
    ),
    const WaterScreen(),
    const MedicinesScreen(),
    const InsightsScreen(),
    const HealthScreen(),
  ];

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);
    NotificationService.instance.routeIntent.addListener(
      _handleRouteIntent,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Keep non-visual startup work off the first interactive frame.
      unawaited(_initializeNotifications());
      unawaited(_refreshReliability());
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _onResumed();
    }
  }

  Future<void> _initializeNotifications() async {
    await NotificationService.instance.initialize();
    await NotificationService.instance.checkLaunchDetailsAfterFirstFrame();
    await NotificationService.instance.reconcile();
  }

  Future<void> _onResumed() async {
    await Future.wait<void>([
      AppStore.instance.reloadFromStorage(),
      _refreshReliability(),
    ]);
    await AppStore.instance.touchLastActive();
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
    if (value < 0 || value >= _pages.length || value == _index) return;

    _visitedTabs.add(value);
    HapticFeedback.selectionClick();
    NotificationService.instance.currentTabIndex = value;
    setState(() => _index = value);
  }

  void _openDrawer() {
    _scaffoldKey.currentState?.openDrawer();
  }

  Future<void> _openSettings() async {
    Navigator.of(context).pop();

    await context.push(AppRoutes.settings);

    if (mounted) {
      await _refreshReliability();
    }
  }

  Future<void> _handleBackPress(bool didPop, dynamic _) async {
    if (didPop) return;

    if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
      _scaffoldKey.currentState?.closeDrawer();
      return;
    }

    if (_index != 0) {
      _changeTab(0);
      return;
    }

    if (_exitDialogOpen || !mounted) return;
    _exitDialogOpen = true;
    try {
      final shouldExit = await AppDialog.show<bool>(
        context,
        barrierDismissible: true,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: AppColors.surface,
          surfaceTintColor: AppColors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.large),
          ),
          titlePadding: const EdgeInsets.fromLTRB(22, 22, 22, 8),
          contentPadding: const EdgeInsets.fromLTRB(22, 6, 22, 16),
          actionsPadding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
          title: Row(
            children: [
              AppIcon.box(
                Icons.exit_to_app_rounded,
                boxSize: 40,
                size: 20,
                color: AppColors.primary,
                background: AppColors.blush,
                radius: 13,
              ),
              const AppGap.horizontal(12),
              Expanded(
                child: AppText.title.ink(
                  'Exit HydroDose?',
                  weight: FontWeight.w800,
                ),
              ),
            ],
          ),
          content: AppText.body.muted(
            'Your medication and hydration reminders will continue running in the background.',
            height: 1.45,
          ),
          actions: [
            AppButton.secondary(
              'Stay',
              foregroundColor: AppColors.muted,
              onPressed: () => Navigator.pop(dialogContext, false),
            ),
            AppButton.primary(
              'Exit App',
              expand: false,
              height: 42,
              radius: 12,
              backgroundColor: AppColors.primary,
              onPressed: () => Navigator.pop(dialogContext, true),
            ),
          ],
        ),
      );

      if (shouldExit == true && mounted) {
        await SystemNavigator.pop();
      }
    } finally {
      _exitDialogOpen = false;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    NotificationService.instance.routeIntent.removeListener(
      _handleRouteIntent,
    );
    _glowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: false,
        onPopInvokedWithResult: _handleBackPress,
        child: Scaffold(
          key: _scaffoldKey,
          extendBody: true,
          backgroundColor: AppColors.canvas,
          drawerEnableOpenDragGesture: true,
          drawer: _AppDrawer(
            hasBlocker: _reliabilityStatus.hasCriticalBlocker,
            hasWarning: _reliabilityStatus.hasWarning,
            onSettingsTap: _openSettings,
          ),
          body: FlowingBackground(
            child: SafeArea(
              bottom: false,
              child: IndexedStack(
                index: _index,
                children: List.generate(
                  _pages.length,
                  (i) => _visitedTabs.contains(i)
                      ? TickerMode(
                          enabled: _index == i,
                          child: IgnorePointer(
                            ignoring: _index != i,
                            child: _pages[i],
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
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
        ),
      );
}

class _AppDrawer extends StatelessWidget {
  const _AppDrawer({
    required this.hasBlocker,
    required this.hasWarning,
    required this.onSettingsTap,
  });

  final bool hasBlocker;
  final bool hasWarning;
  final VoidCallback onSettingsTap;

  @override
  Widget build(BuildContext context) {
    final hasAlert = hasBlocker || hasWarning;

    return Drawer(
      width: 300,
      backgroundColor: AppColors.canvas,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 18,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(15),
                    child: AppImage(
                      'assets/images/icon.png',
                      width: 48,
                      height: 48,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const AppGap.horizontal(12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText.title('HydroDose'),
                        const AppGap.xs(),
                        AppText.bodySmall(
                          'Your daily wellness companion',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const AppGap.vertical(28),
              const AppSectionHeader('PREFERENCES'),
              const AppGap.vertical(10),
              Material(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  onTap: onSettingsTap,
                  borderRadius: BorderRadius.circular(18),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [
                                AppColors.mauve,
                                AppColors.primaryDeep,
                              ],
                            ),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.settings_rounded,
                            color: AppColors.white,
                            size: 22,
                          ),
                        ),
                        const AppGap.horizontal(13),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AppText.body('Settings'),
                              const AppGap.xs(),
                              AppText.bodySmall(
                                'Manage your app preferences',
                              ),
                            ],
                          ),
                        ),
                        if (hasAlert)
                          Container(
                            width: 9,
                            height: 9,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: hasBlocker
                                  ? AppColors.danger
                                  : AppColors.warm,
                            ),
                          )
                        else
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.muted,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              const Spacer(),
              AppText.label(
                'TAKE CARE OF YOURSELF',
              ),
              const AppGap.sm(),
              AppText.bodySmall(
                'Small habits make a healthier you.',
              ),
              const AppGap.vertical(12),
            ],
          ),
        ),
      ),
    );
  }
}
