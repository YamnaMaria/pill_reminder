
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:pill_reminder/core/routing/app_routes.dart';
import 'package:pill_reminder/core/theme/index.dart';
import 'package:pill_reminder/core/widgets/index.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const _privacyUrl =
      'https://yamnamaria.github.io/hydrodose-privacy/';

  Future<void> _openPrivacy(BuildContext context) async {
    try {
      final opened = await launchUrl(
        Uri.parse(_privacyUrl),
        mode: LaunchMode.externalApplication,
      );

      if (!opened && context.mounted) {
        _showLinkError(context);
      }
    } catch (_) {
      if (context.mounted) {
        _showLinkError(context);
      }
    }
  }

  void _showLinkError(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Unable to open the privacy policy. Please try again.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _showAbout(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppImage(
              'assets/images/icon.png',
              width: 76,
              height: 76,
            ),
            const AppGap.md(),
            AppText.title('HydroDose'),
            const AppGap.xs(),
            AppText.bodySmall(
              'Your daily medication and hydration companion.',
              textAlign: TextAlign.center,
            ),
            const AppGap.md(),
            Divider(color: AppColors.muted.withValues(alpha: 0.2)),
            const AppGap.sm(),
            _AboutInfoRow(
              icon: Icons.medication_outlined,
              title: 'Medication',
              description: 'Stay on track with daily medicine reminders.',
            ),
            const AppGap.md(),
            _AboutInfoRow(
              icon: Icons.water_drop_outlined,
              title: 'Hydration',
              description: 'Track your water intake and daily goals.',
            ),
            const AppGap.md(),
            _AboutInfoRow(
              icon: Icons.lock_outline_rounded,
              title: 'Your Privacy',
              description: 'Your app information is stored locally on your device.',
            ),
            const AppGap.md(),
            Divider(color: AppColors.muted.withValues(alpha: 0.2)),
            const AppGap.sm(),
            AppText.caption('Version 1.0.0'),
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
              subtitle: 'Reminders and permissions',
              onTap: () =>
                  context.push(AppRoutes.notificationSettings),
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
              onTap: () =>
                  context.push(AppRoutes.medicationSettings),
            ),

            _SettingsRow(
              icon: Icons.tune_rounded,
              tint: AppColors.surface,
              color: AppColors.muted,
              title: 'App & Data',
              subtitle: 'App options and stored information',
              onTap: () =>
                  context.push(AppRoutes.appDataSettings),
            ),

            _SettingsRow(
              icon: Icons.privacy_tip_outlined,
              tint: AppColors.lilac,
              color: AppColors.mauve,
              title: 'Privacy Policy',
              subtitle: 'How your information is handled',
              onTap: () => _openPrivacy(context),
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

class _AboutInfoRow extends StatelessWidget {
  const _AboutInfoRow({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(
        icon,
        color: AppColors.waterDeep,
        size: 21,
      ),
      const AppGap.sm(),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppText.body(title),
            const AppGap.xs(),
            AppText.bodySmall(
              description,
              color: AppColors.muted,
            ),
          ],
        ),
      ),
    ],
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
      leading: AppIcon.box(
        icon,
        color: color,
        background: tint,
        boxSize: 42,
        size: 20,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 14,
      ),
      showChevronWhenNoTrailing: true,
    ),
  );
}
