import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:pill_reminder/core/routing/app_routes.dart';
import 'package:pill_reminder/core/theme/index.dart';
import 'package:pill_reminder/core/widgets/luxe_card.dart';

import 'package:pill_reminder/core/widgets/app_text.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 120),
        children: [
          AppText(
            'A space for\nyou.',
            style: Theme.of(context).textTheme.headlineLarge,
          ),
          const SizedBox(height: AppSpacing.xl),
          LuxeCard(
            gradient: AppGradients.profileHero,
            child: Column(
              children: [
                Container(
                  width: 78,
                  height: 78,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: AppGradients.profileAvatar,
                    border: Border.all(color: AppColors.white, width: 4),
                  ),
                  child: const Icon(
                    Icons.person_rounded,
                    color: AppColors.white,
                    size: 38,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                AppText(
                  'Your profile',
                  style: AppTypography.title.copyWith(fontSize: 19),
                ),
                const SizedBox(height: AppSpacing.xs),
                AppText(
                  'Making space for better days',
                  style: AppTypography.caption,
                ),
                const SizedBox(height: AppSpacing.lg),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 15,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.white.withValues(alpha: .7),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: AppText(
                    '✦  YOUR WELLNESS JOURNEY  ✦',
                    style: AppTypography.overline.copyWith(fontSize: 8),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          _ProfileOption(
            icon: Icons.tune_rounded,
            title: 'Daily intentions',
            subtitle: 'Set your hydration and care goals',
          ),
          _ProfileOption(
            icon: Icons.notifications_active_outlined,
            title: 'Reminders',
            subtitle: 'Your gentle nudges throughout the day',
          ),
          _ProfileOption(
            icon: Icons.settings_outlined,
            title: 'Preferences',
            subtitle: 'Personalize your experience',
            onTap: () => context.push(AppRoutes.settings),
          ),
          _ProfileOption(
            icon: Icons.shield_outlined,
            title: 'Privacy & security',
            subtitle: 'Your information, your choice',
          ),
          _ProfileOption(
            icon: Icons.favorite_border_rounded,
            title: 'About HydroDose',
            subtitle: 'A little care, every day',
          ),
        ],
      );
}

class _ProfileOption extends StatelessWidget {
  const _ProfileOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: GestureDetector(
          onTap: onTap,
          child: LuxeCard(
            padding: const EdgeInsets.all(15),
            child: Row(
              children: [
                Container(
                  width: 41,
                  height: 41,
                  decoration: BoxDecoration(
                    color: AppColors.lilac,
                    borderRadius: BorderRadius.circular(AppRadius.medium),
                  ),
                  child: Icon(icon, color: AppColors.mauve, size: 19),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        title,
                        style: AppTypography.cardTitle.copyWith(fontSize: 12),
                      ),
                      AppText(subtitle, style: AppTypography.caption),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.muted,
                ),
              ],
            ),
          ),
        ),
      );
}
