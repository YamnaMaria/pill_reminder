import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:pill_reminder/core/routing/app_routes.dart';
import 'package:pill_reminder/core/theme/index.dart';
import 'package:pill_reminder/core/widgets/index.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const _privacyUrl = 'https://yamnamaria.github.io/hydrodose-privacy/';

  Future<void> _showPrivacy(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: AppText.title('Privacy & Legal'),
        content: AppText.body(
          'HydroDose stores your app data locally on this device. Read the privacy policy online:',
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await Clipboard.setData(const ClipboardData(text: _privacyUrl));
              if (dialogContext.mounted) Navigator.pop(dialogContext);
            },
            child: const Text('Copy policy link'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _showAbout(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppImage('assets/images/icon.png', width: 76, height: 76),
            const AppGap.md(),
            AppText.title('HydroDose'),
            const AppGap.xs(),
            AppText.bodySmall(
              'Your daily medication and hydration companion.',
              textAlign: TextAlign.center,
            ),
            const AppGap.md(),
            AppText.caption('Version 1.0.0+1'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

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
                      icon: const Icon(Icons.arrow_back_rounded, color: AppColors.ink),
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
                  subtitle: 'Reminders and permissions',
                  onTap: () => context.push(AppRoutes.notificationSettings),
                ),
                _SettingsRow(
                  icon: Icons.water_drop_outlined,
                  tint: AppColors.ice,
                  color: AppColors.waterDeep,
                  title: 'Water',
                  subtitle: 'Hydration goals and reminders',
                  onTap: () => context.push(AppRoutes.waterSettings),
                ),
                _SettingsRow(
                  icon: Icons.medication_outlined,
                  tint: AppColors.lilac,
                  color: AppColors.mauve,
                  title: 'Medication',
                  subtitle: 'Medicine alerts and preferences',
                  onTap: () => context.push(AppRoutes.medicationSettings),
                ),
                _SettingsRow(
                  icon: Icons.tune_rounded,
                  tint: AppColors.surface,
                  color: AppColors.muted,
                  title: 'App & Data',
                  subtitle: 'App options and stored information',
                  onTap: () => context.push(AppRoutes.appDataSettings),
                ),
                _SettingsRow(
                  icon: Icons.privacy_tip_outlined,
                  tint: AppColors.lilac,
                  color: AppColors.mauve,
                  title: 'Privacy & Legal',
                  subtitle: 'Privacy policy and data practices',
                  onTap: () => _showPrivacy(context),
                ),
                _SettingsRow(
                  icon: Icons.info_outline_rounded,
                  tint: AppColors.surface,
                  color: AppColors.muted,
                  title: 'About HydroDose',
                  subtitle: 'App information and version',
                  onTap: () => _showAbout(context),
                ),
              ],
            ),
          ),
        ),
      );
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.tint,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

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
