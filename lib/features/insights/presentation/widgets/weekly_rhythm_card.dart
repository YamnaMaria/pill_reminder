import 'package:flutter/material.dart';
import 'package:pill_reminder/core/theme/index.dart';
import 'package:pill_reminder/core/widgets/index.dart';

import '../../domain/insights_calculator.dart';

class WeeklyRhythmCard extends StatelessWidget {
  const WeeklyRhythmCard({
    super.key,
    required this.week,
    required this.hasActivity,
  });

  final List<InsightDay> week;
  final bool hasActivity;

  @override
  Widget build(BuildContext context) => AppCard.luxe(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppText.cardTitle('Last 7 days'),
            const AppGap.vertical(22),
            SizedBox(
              height: 145,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [for (final day in week) _DayBars(day: day)],
              ),
            ),
            const AppGap.lg(),
            const Wrap(
              alignment: WrapAlignment.center,
              spacing: 18,
              runSpacing: 10,
              children: [
                _Legend(color: AppColors.primary, label: 'Medicine'),
                _Legend(color: AppColors.waterMid, label: 'Water'),
                _Legend(color: AppColors.line, label: 'No activity'),
              ],
            ),
            const AppGap.md(),
            AppText.helper.muted(
              hasActivity
                  ? 'Each day compares logged medicine doses and hydration against their daily goals.'
                  : 'Your weekly medicine and hydration progress will appear here as you log activity.',
              height: 1.4,
            ),
          ],
        ),
      );
}

class _DayBars extends StatelessWidget {
  const _DayBars({required this.day});
  final InsightDay day;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 31,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _BarFill(
                    value: day.medicineProgress,
                    gradient: AppGradients.medicine,
                    hasData: day.hasMedicineData,
                  ),
                  const AppGap.horizontal(4),
                  _BarFill(
                    value: day.waterProgress,
                    gradient: AppGradients.water,
                    hasData: day.hasWaterData,
                  ),
                ],
              ),
            ),
            const AppGap.sm(),
            AppText.label.bold(
              day.label,
              color: day.isToday ? AppColors.primary : AppColors.muted,
            ),
          ],
        ),
      );
}

class _BarFill extends StatelessWidget {
  const _BarFill({
    required this.value,
    required this.gradient,
    required this.hasData,
  });

  final double value;
  final Gradient gradient;
  final bool hasData;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 11,
        height: 108,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.small),
          child: ColoredBox(
            color: AppColors.line,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: AnimatedFractionallySizedBox(
                duration: AppAnimations.emphasis,
                curve: AppAnimations.standardCurve,
                heightFactor: hasData ? value.clamp(0.0, 1.0).toDouble() : 0.0,
                widthFactor: 1,
                alignment: Alignment.bottomCenter,
                child: SizedBox.expand(
                  child: DecoratedBox(
                    decoration: BoxDecoration(gradient: gradient),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const AppGap.horizontal(6),
          AppText.caption.semiBold.muted(label),
        ],
      );
}
