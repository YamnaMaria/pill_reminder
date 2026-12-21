import 'package:flutter/material.dart';
import 'package:pill_reminder/core/theme/index.dart';
import 'package:pill_reminder/core/widgets/index.dart';
import 'package:pill_reminder/features/medicine/domain/models/dose_status.dart';
import 'package:pill_reminder/features/medicine/domain/models/medicine_entry.dart';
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
                onTap: tracker.unit == WaterUnit.glasses
                    ? tracker.addOneGlass
                    : () => tracker.addMilliliters(tracker.glassSizeMl),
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
    required this.typeSpec,
    required this.status,
    required this.onTap,
    this.isNextUpcoming = false,
  });

  final String time;
  final String period;
  final String title;
  final String subtitle;
  final MedicineTypeSpec typeSpec;
  final DoseStatus status;
  final VoidCallback onTap;
  final bool isNextUpcoming;

  @override
  Widget build(BuildContext context) {
    final isDone = status == DoseStatus.taken;
    final isMissed = status == DoseStatus.missed;
    final isSkipped = status == DoseStatus.skipped;
    final isDue = status == DoseStatus.due;
    // final isUpcoming = status == DoseStatus.upcoming;

    final Color accent = isDone
        ? AppColors.success
        : isMissed
            ? AppColors.danger
            : isSkipped
                ? AppColors.muted
                : isDue
                    ? AppColors.primary
                    : AppColors.medicineAccent;

    final String statusText = switch (status) {
      DoseStatus.taken => 'Completed',
      DoseStatus.missed => 'Missed',
      DoseStatus.due => 'Due now',
      DoseStatus.skipped => 'Skipped',
      DoseStatus.upcoming => isNextUpcoming ? 'Next dose' : 'Upcoming',
    };

    final IconData statusIcon = switch (status) {
      DoseStatus.taken => Icons.check_circle_rounded,
      DoseStatus.missed => Icons.error_outline_rounded,
      DoseStatus.due => Icons.notifications_active_outlined,
      DoseStatus.skipped => Icons.remove_circle_outline_rounded,
      DoseStatus.upcoming => Icons.schedule_rounded,
    };

    final Color statusBg = isDone
        ? AppColors.sageLight
        : isMissed
            ? AppColors.dangerTint
            : isDue
                ? AppColors.lilac
                : AppColors.canvas;

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isNextUpcoming
              ? AppColors.primary.withValues(alpha: 0.28)
              : AppColors.line,
        ),
        boxShadow: isNextUpcoming
            ? [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.055),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Row(
        children: [
          // Medicine icon
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: isDone
                  ? AppColors.sageLight
                  : typeSpec.color.withValues(alpha: 0.11),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              typeSpec.icon,
              color: isDone ? AppColors.success : typeSpec.color,
              size: 22,
            ),
          ),

          const SizedBox(width: 12),

          // Medicine information
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText.cardTitle(
                  title,
                  size: 14,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                AppText.helper.muted(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),

                // Status and scheduled time
                Wrap(
                  spacing: 9,
                  runSpacing: 5,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.access_time_rounded,
                          size: 13,
                          color: AppColors.muted,
                        ),
                        const SizedBox(width: 4),
                        AppText.helper.muted(
                          '$time $period',
                          size: 11,
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: statusBg,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            statusIcon,
                            size: 12,
                            color: accent,
                          ),
                          const SizedBox(width: 4),
                          AppText.label.bold(
                            statusText,
                            size: 10,
                            color: accent,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(width: 10),

          // Action button
          _DoseActionButton(
            status: status,
            onTap: onTap,
          ),
        ],
      ),
    );
  }
}

class _DoseActionButton extends StatelessWidget {
  const _DoseActionButton({
    required this.status,
    required this.onTap,
  });

  final DoseStatus status;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDone = status == DoseStatus.taken;

    // final isUpcoming = status == DoseStatus.upcoming;

    final isSkipped = status == DoseStatus.skipped;

    final label = switch (status) {
      DoseStatus.taken => 'Done',
      DoseStatus.missed => 'Take',
      DoseStatus.due => 'Take',
      DoseStatus.skipped => 'Skipped',
      DoseStatus.upcoming => 'Take',
    };

    final icon = switch (status) {
      DoseStatus.taken => Icons.check_rounded,
      DoseStatus.missed => Icons.medication_rounded,
      DoseStatus.due => Icons.medication_rounded,
      DoseStatus.skipped => Icons.remove_rounded,
      DoseStatus.upcoming => Icons.medication_rounded,
    };

    final foreground = isDone
        ? AppColors.success
        : isSkipped
            ? AppColors.muted
            : AppColors.white;

    final background = isDone
        ? AppColors.sageLight
        : isSkipped
            ? AppColors.canvas
            : AppColors.primary;

    return Material(
      color: background,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 9,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: foreground),
              const SizedBox(width: 4),
              AppText.label.bold(
                label,
                size: 11,
                color: foreground,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
