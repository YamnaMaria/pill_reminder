import 'package:flutter/material.dart';
import 'package:pill_reminder/core/state/app_store.dart';
import 'package:pill_reminder/core/theme/index.dart';
import 'package:pill_reminder/core/widgets/index.dart';

import '../../domain/insights_calculator.dart';
import '../widgets/weekly_rhythm_card.dart';

class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;

    return ListenableBuilder(
      listenable: store.insightsChanges,
      builder: (context, _) {
        final scheduledDoses = InsightsCalculator.scheduledDosesToday(store);
        final consistency = InsightsCalculator.doseConsistency(store);
        final week = InsightsCalculator.weeklyRhythm(store);
        final activities = InsightsCalculator.recentActivities(context, store);

        final hasActivity = week.any((day) => day.hasWaterData) ||
            store.medicineScheduleHistory.isNotEmpty;

        return AppPadding.screen(
          child: ListView(
            children: [
              AppPageHeader(
                title: 'Your quiet\nprogress.',
                subtitle:
                    'A clear view of your habits, health and daily consistency.',
              ),
              const AppGap.xxl(),
              AppCard.luxe(
                gradient: AppGradients.insightsHero,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText.label.water.heavy(
                      'YOUR WELLNESS RHYTHM',
                      letterSpacing: 1.5,
                    ),
                    const AppGap.vertical(10),
                    AppText.h1.white(
                      'Progress that reflects\nyour real routine.',
                      size: 23,
                      height: 1.15,
                    ),
                    const AppGap.vertical(18),
                    Row(
                      children: [
                        _BigNumber(
                          value: '$consistency%',
                          label: 'Today’s dose completion',
                        ),
                        const AppGap.horizontal(28),
                        _BigNumber(
                          value: '${store.wellnessStreak}',
                          label: 'Hydration goal streak',
                        ),
                      ],
                    ),
                    if (scheduledDoses == 0) ...[
                      const AppGap.md(),
                      AppText.caption.white70(
                        'Add medicine reminders to see dose completion here.',
                      ),
                    ],
                  ],
                ),
              ),
              const AppGap.xxl(),
              const AppSectionHeader('Your weekly rhythm'),
              WeeklyRhythmCard(
                week: week,
                hasActivity: hasActivity,
              ),
              const AppGap.vertical(22),
              const AppSectionHeader('Recent activity'),
              AppCard.luxe(
                child: activities.isEmpty
                    ? const AppEmptyState(
                        title:
                            'No activity yet. Your medicine and water logs will appear here.',
                        padding: EdgeInsets.symmetric(vertical: 16),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: activities.length,
                        separatorBuilder: (_, __) => const AppDivider(height: 20),
                        itemBuilder: (context, index) {
                          final activity = activities[index];
                          return AppTile(
                            padding: EdgeInsets.zero,
                            title: activity.title,
                            titleSize: 11,
                            subtitle: activity.detail,
                            subtitleSize: 9,
                            leading: AppIcon.box(
                              activity.icon,
                              boxSize: 39,
                              size: 18,
                              color: activity.iconColor,
                              background: activity.color,
                              radius: 13,
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _BigNumber extends StatelessWidget {
  const _BigNumber({
    required this.value,
    required this.label,
  });

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText.display.aqua(value, size: 28),
          AppText.caption.white60(label, size: 9),
        ],
      );
}
