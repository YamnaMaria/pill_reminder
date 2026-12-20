import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:pill_reminder/core/routing/app_routes.dart';
import 'package:pill_reminder/core/theme/index.dart';
import 'package:pill_reminder/core/widgets/index.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.canvas,
        body: FlowingBackground(
          child: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 32),
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: AppColors.ink,
                      ),
                    ),
                    const Expanded(
                      child: AppPageHeader(
                        title: 'Settings',
                        subtitle: 'Everything in its place.',
                      ),
                    ),
                  ],
                ),
                const AppGap.lg(),
                _SettingsRow(
                    icon: Icons.notifications_outlined,
                    tint: AppColors.ice,
                    color: AppColors.waterDeep,
                    title: 'Notifications',
                    subtitle: 'Manage reminders and permissions',
                    onTap: () => context.push(AppRoutes.notificationSettings)),
                _SettingsRow(
                    icon: Icons.water_drop_outlined,
                    tint: AppColors.ice,
                    color: AppColors.waterDeep,
                    title: 'Water',
                    subtitle: 'Manage your hydration preferences',
                    onTap: () => context.push(AppRoutes.waterSettings)),
                _SettingsRow(
                    icon: Icons.medication_outlined,
                    tint: AppColors.lilac,
                    color: AppColors.mauve,
                    title: 'Medication',
                    subtitle: 'Manage medication reminders and alerts',
                    onTap: () => context.push(AppRoutes.medicationSettings)),
                _SettingsRow(
                    icon: Icons.favorite_border_rounded,
                    tint: AppColors.warmTint,
                    color: AppColors.warm,
                    title: 'Health',
                    subtitle: 'Manage your basic health information',
                    onTap: () => context.push(AppRoutes.healthSettings)),
                _SettingsRow(
                    icon: Icons.tune_rounded,
                    tint: AppColors.surface,
                    color: AppColors.muted,
                    title: 'App & Data',
                    subtitle: 'Manage app preferences and stored information',
                    onTap: () => context.push(AppRoutes.appDataSettings)),
              ],
            ),
          ),
        ),
      );
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow(
      {required this.icon,
      required this.tint,
      required this.color,
      required this.title,
      required this.subtitle,
      required this.onTap});
  final IconData icon;
  final Color tint;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 7),
        child: AppTile(
          title: title,
          subtitle: subtitle,
          onTap: onTap,
          leading: AppIcon.box(icon,
              color: color, background: tint, boxSize: 42, size: 20),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          showChevronWhenNoTrailing: true,
        ),
      );
}
