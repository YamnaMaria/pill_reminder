import 'package:flutter/material.dart';
import 'package:pill_reminder/features/profile/presentation/pages/profile_screen.dart';

/// Reuses the same settings experience from the settings route and MainShell tab.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) => const ProfileScreen();
}
