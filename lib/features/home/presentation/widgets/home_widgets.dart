import 'package:flutter/material.dart';
import 'package:pill_reminder/core/theme/index.dart';
import 'package:pill_reminder/core/widgets/index.dart';
import 'package:pill_reminder/features/water/domain/water_tracker.dart';

class HomeHeroCard extends StatelessWidget {
  const HomeHeroCard({super.key, required this.tracker});
  final WaterTracker tracker;

  @override
  Widget build(BuildContext context) {
    final progress = tracker.progress;
    return AppCard.luxe(
      gradient: AppGradients.homeHero,
      padding: const EdgeInsets.fromLTRB(20, 20, 17, 19),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText.label.lavenderTint.bold(
                      'YOUR DAILY RITUAL',
                      letterSpacing: 1.7,
                    ),
                    const AppGap.vertical(10),
                    AppText.h1.white.w700(
                      'Hydration,\nin harmony.',
                      size: 24,
                      height: 1.13,
                    ),
                    const AppGap.md(),
                    AppText.h1.aqua(tracker.consumedText, size: 26),
                    AppText.helper.white60(
                      'of ${tracker.goalText} daily intention',
                    ),
                  ],
                ),
              ),
              AnimatedOrb(size: 138, progress: progress),
            ],
          ),
          const AppGap.vertical(17),
          Row(
            children: [
              Expanded(
                child: AppProgress.linear(
                  value: progress,
                  height: 5,
                  borderRadius: 20,
                  backgroundColor: AppColors.white24,
                  color: AppColors.water,
                ),
              ),
              const AppGap.horizontal(12),
              AppText.label.white.bold('${(progress * 100).round()}%'),
            ],
          ),
          const AppGap.vertical(15),
          Row(
            children: [
              const Icon(Icons.auto_awesome, color: AppColors.water, size: 14),
              const AppGap.horizontal(7),
              Expanded(
                child: AppText.helper.white70(
                  'A little at a time is still progress.',
                ),
              ),
              GestureDetector(
                onTap: tracker.addOneGlass,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.water,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: AppText.label.primaryDeep.heavy(
                    tracker.unit == WaterUnit.glasses
                        ? '+ Add 1 glass'
                        : '+ Add ${tracker.glassSizeMl} ml',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class HomeMetricCard extends StatelessWidget {
  const HomeMetricCard({
    super.key,
    required this.icon,
    required this.value,
    required this.label,
    required this.tint,
    required this.iconColor,
  });

  final IconData icon;
  final String value;
  final String label;
  final Color tint;
  final Color iconColor;

  @override
  Widget build(BuildContext context) => AppCard.luxe(
        padding: const EdgeInsets.all(15),
        child: Row(
          children: [
            AppIcon.box(
              icon,
              boxSize: 38,
              size: 19,
              color: iconColor,
              background: tint,
              radius: 14,
            ),
            const AppGap.horizontal(9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText.title.ink(value),
                  AppText.helper.muted(label)
                ],
              ),
            ),
          ],
        ),
      );
}

class HomeRitualRow extends StatelessWidget {
  const HomeRitualRow({
    super.key,
    required this.time,
    required this.period,
    required this.title,
    required this.subtitle,
    required this.done,
    required this.onTap,
  });

  final String time;
  final String period;
  final String title;
  final String subtitle;
  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          SizedBox(
            width: 47,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText.subtitle.ink.bold(time, size: 13),
                AppText.label.muted(period),
              ],
            ),
          ),
          AppIcon.box(
            done ? Icons.check_rounded : Icons.spa_rounded,
            boxSize: 42,
            size: 22,
            color: done ? AppColors.sageDark : AppColors.mauve,
            radius: 14,
            gradient: LinearGradient(
              colors: done
                  ? const [AppColors.sageLight, AppColors.sageTint]
                  : const [AppColors.lilac, AppColors.blush],
            ),
          ),
          const AppGap.horizontal(11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText.cardTitle(title, size: 12),
                AppText.helper.muted(subtitle),
              ],
            ),
          ),
          GestureDetector(
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
              decoration: BoxDecoration(
                color: done ? AppColors.sageLight : AppColors.surface,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: AppColors.line),
              ),
              child: AppText.label.bold(
                done ? 'Done' : 'Mark',
                color: done ? AppColors.sageDark : AppColors.mauve,
              ),
            ),
          ),
        ],
      );
}
