import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pill_reminder/core/theme/index.dart';
import 'package:pill_reminder/core/widgets/index.dart';
import 'package:pill_reminder/features/home/index.dart';
import 'package:pill_reminder/features/insights/index.dart';
import 'package:pill_reminder/features/medicine/index.dart';
import 'package:pill_reminder/features/profile/index.dart';
import 'package:pill_reminder/features/water/index.dart';

import 'widgets/curved_navigation.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell>
    with SingleTickerProviderStateMixin {
  int _index = 0;

  late final AnimationController _glowController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  )..repeat(reverse: true);

  late final List<Widget> _pages = [
    HomeScreen(onViewAllMedicines: () => _changeTab(2)),
    const WaterScreen(),
    const MedicinesScreen(),
    const InsightsScreen(),
    const ProfileScreen(),
  ];

  void _changeTab(int value) {
    if (value == _index) return;
    HapticFeedback.selectionClick();
    setState(() => _index = value);
  }

  @override
  void dispose() {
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
        child: IndexedStack(
          index: _index,
          children: List.generate(
            _pages.length,
            (i) => TickerMode(
              enabled: _index == i,
              child: IgnorePointer(ignoring: _index != i, child: _pages[i]),
            ),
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
  );
}
