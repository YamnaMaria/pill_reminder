import 'package:flutter/material.dart';
import 'package:pill_reminder/core/theme/app_gradients.dart';
import 'package:pill_reminder/core/theme/app_colors.dart';

import 'package:pill_reminder/core/theme/index.dart';
import 'package:pill_reminder/core/utils/date_keys.dart';
import 'package:pill_reminder/core/state/app_store.dart';
import 'package:pill_reminder/core/widgets/luxe_card.dart';
import 'package:pill_reminder/core/widgets/section_title.dart';

import 'package:pill_reminder/core/widgets/app_text.dart';

class InsightsScreen extends StatefulWidget {
  const InsightsScreen({super.key});

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  final AppStore store = AppStore.instance;

  @override
  void initState() {
    super.initState();
    store.addListener(_refresh);
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    store.removeListener(_refresh);
    super.dispose();
  }

  int get _scheduledDoses {
    final today = dateKey(DateTime.now());
    final snapshot =
        store.medicineScheduleHistory.where((item) => item['date'] == today);
    return snapshot.isEmpty
        ? store.medicines.fold<int>(
            0,
            (total, medicine) =>
                total + ((medicine['times'] as List?)?.length ?? 0))
        : (snapshot.first['scheduledDoses'] as num?)?.toInt() ?? 0;
  }

  int get _takenToday => store.medicineDoseLogs.where((log) {
        return log['day'] == dateKey(DateTime.now()) &&
            log['status'] == 'taken';
      }).length;

  int get _doseConsistency => _scheduledDoses == 0
      ? 0
      : (_takenToday / _scheduledDoses * 100).round().clamp(0, 100).toInt();

  List<_InsightDay> get _week {
    final waterByDate = {
      for (final entry in store.waterHistory) entry['date'].toString(): entry,
    };
    final scheduledByDate = {
      for (final item in store.medicineScheduleHistory)
        item['date'].toString(): (item['scheduledDoses'] as num?)?.toInt() ?? 0,
    };
    final takenByDate = <String, int>{};
    for (final log in store.medicineDoseLogs) {
      if (log['status'] == 'taken') {
        final date = log['day']?.toString();
        if (date != null)
          takenByDate.update(date, (value) => value + 1, ifAbsent: () => 1);
      }
    }

    final today = DateTime.now();
    return List.generate(7, (index) {
      final date = DateTime(today.year, today.month, today.day)
          .subtract(Duration(days: 6 - index));
      final key = dateKey(date);
      final water = waterByDate[key];
      final consumed = (water?['ml'] as num?)?.toInt() ?? 0;
      final waterGoal = (water?['goalMl'] as num?)?.toInt() ?? store.targetMl;
      final medicineTaken = takenByDate[key] ?? 0;
      final scheduled = scheduledByDate[key] ?? 0;
      final hasMedicineData = scheduledByDate.containsKey(key);
      final medicineProgress = scheduled <= 0
          ? 0.0
          : (medicineTaken / scheduled).clamp(0.0, 1.0).toDouble();
      final waterProgress = waterGoal <= 0
          ? 0.0
          : (consumed / waterGoal).clamp(0.0, 1.0).toDouble();
      return _InsightDay(
        label: _weekdayLabel(date.weekday),
        medicineProgress: medicineProgress,
        waterProgress: waterProgress,
        hasMedicineData: hasMedicineData,
        hasWaterData: water != null,
        isToday: index == 6,
      );
    });
  }

  String _weekdayLabel(int weekday) =>
      const ['M', 'T', 'W', 'T', 'F', 'S', 'S'][weekday - 1];

  String _formatTime(dynamic raw) {
    final date = DateTime.tryParse(raw?.toString() ?? '');
    if (date == null) return 'Time unavailable';
    return TimeOfDay.fromDateTime(date).format(context);
  }

  List<_Activity> get _recentActivities {
    final activities = <_Activity>[];
    for (final entry in store.waterActivityLogs) {
      final time = DateTime.tryParse(entry['time']?.toString() ?? '');
      if (time == null) continue;
      final glasses = store.entryGlasses(entry);
      final amount = glasses == null
          ? '${store.entryMl(entry)} ml'
          : '${glasses % 1 == 0 ? glasses.toInt() : glasses} glasses · ${store.entryMl(entry)} ml';
      activities.add(_Activity(
        time: time,
        title: 'Water logged',
        detail: '$amount · ${_formatTime(entry['time'])}',
        icon: Icons.water_drop_rounded,
        color: AppColors.ice,
        iconColor: AppColors.blue,
      ));
    }
    for (final log in store.medicineDoseLogs) {
      final time = DateTime.tryParse(log['time']?.toString() ?? '');
      if (time == null) continue;
      activities.add(_Activity(
        time: time,
        title: '${log['medicineName'] ?? 'Medicine'} taken',
        detail: 'Dose completed · ${_formatTime(log['time'])}',
        icon: Icons.medication_rounded,
        color: AppColors.lilac,
        iconColor: AppColors.primary,
      ));
    }
    activities.sort((a, b) => b.time.compareTo(a.time));
    return activities.take(8).toList();
  }

  @override
  Widget build(BuildContext context) {
    final week = _week;
    final activities = _recentActivities;
    final hasWater = week.any((day) => day.hasWaterData);
    final hasMedicine = store.medicineScheduleHistory.isNotEmpty;

    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 120),
      children: [
        AppText('Your quiet\nprogress.',
            style: Theme.of(context).textTheme.headlineLarge),
        const SizedBox(height: 7),
        const AppText('A clear view of the habits you have logged.',
            style: TextStyle(color: AppColors.muted, fontSize: 12)),
        const SizedBox(height: 23),
        LuxeCard(
          gradient: AppGradients.insightsHero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AppText('YOUR WELLNESS RHYTHM',
                  style: TextStyle(
                      color: AppColors.water,
                      fontSize: 11,
                      letterSpacing: 1.5,
                      fontWeight: FontWeight.w900)),
              const SizedBox(height: 10),
              const AppText('Progress that reflects\nyour real routine.',
                  style: TextStyle(
                      color: AppColors.white,
                      fontSize: 23,
                      height: 1.15,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 18),
              Row(children: [
                _BigNumber(
                    value: '$_doseConsistency%',
                    label: 'Today’s dose completion'),
                const SizedBox(width: 28),
                _BigNumber(
                    value: '${store.wellnessStreak}',
                    label: 'Hydration goal streak'),
              ]),
              if (_scheduledDoses == 0) ...[
                const SizedBox(height: 12),
                const AppText(
                    'Add medicine reminders to see dose completion here.',
                    style: TextStyle(color: AppColors.white70, fontSize: 10)),
              ],
            ],
          ),
        ),
        const SizedBox(height: 24),
        const SectionTitle('Your weekly rhythm'),
        LuxeCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AppText('Last 7 days',
                  style: TextStyle(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w800,
                      fontSize: 14)),
              const SizedBox(height: 22),
              SizedBox(
                height: 145,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [for (final day in week) _DayBars(day: day)],
                ),
              ),
              const SizedBox(height: 16),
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
              const SizedBox(height: 12),
              AppText(
                hasWater || hasMedicine
                    ? 'Each day compares logged medicine doses and hydration against their daily goals.'
                    : 'Your weekly medicine and hydration progress will appear here as you log activity.',
                style: const TextStyle(
                    color: AppColors.muted, fontSize: 11, height: 1.4),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        const SectionTitle('Recent activity'),
        LuxeCard(
          child: activities.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: AppText(
                      'No activity yet. Your medicine and water logs will appear here.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.muted, fontSize: 11)),
                )
              : Column(
                  children: [
                    for (var index = 0; index < activities.length; index++) ...[
                      if (index > 0)
                        const Divider(height: 20, color: AppColors.line),
                      _Moment(activity: activities[index]),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}

class _InsightDay {
  const _InsightDay({
    required this.label,
    required this.medicineProgress,
    required this.waterProgress,
    required this.hasMedicineData,
    required this.hasWaterData,
    required this.isToday,
  });

  final String label;
  final double medicineProgress;
  final double waterProgress;
  final bool hasMedicineData;
  final bool hasWaterData;
  final bool isToday;
}

class _Activity {
  const _Activity(
      {required this.time,
      required this.title,
      required this.detail,
      required this.icon,
      required this.color,
      required this.iconColor});
  final DateTime time;
  final String title;
  final String detail;
  final IconData icon;
  final Color color;
  final Color iconColor;
}

class _DayBars extends StatelessWidget {
  const _DayBars({required this.day});
  final _InsightDay day;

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
                      hasData: day.hasMedicineData),
                  const SizedBox(width: 4),
                  _BarFill(
                      value: day.waterProgress,
                      gradient: AppGradients.water,
                      hasData: day.hasWaterData),
                ],
              ),
            ),
            const SizedBox(height: 8),
            AppText(day.label,
                style: TextStyle(
                    color: day.isToday ? AppColors.primary : AppColors.muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w800)),
          ],
        ),
      );
}

class _BarFill extends StatelessWidget {
  const _BarFill(
      {required this.value, required this.gradient, required this.hasData});
  final double value;
  final Gradient gradient;
  final bool hasData;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 11,
        height: 108,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              height: 108,
              decoration: const BoxDecoration(color: AppColors.line),
              child: Align(
                alignment: Alignment.bottomCenter,
                child: AnimatedFractionallySizedBox(
                  duration: AppAnimations.emphasis,
                  curve: AppAnimations.standardCurve,
                  heightFactor:
                      hasData ? value.clamp(0.0, 1.0).toDouble() : 0.0,
                  widthFactor: 1,
                  alignment: Alignment.bottomCenter,
                  child: SizedBox.expand(
                      child: DecoratedBox(
                          decoration: BoxDecoration(gradient: gradient))),
                ),
              ),
            ),
          ),
        ),
      );
}

class _BigNumber extends StatelessWidget {
  const _BigNumber({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText(value,
              style: const TextStyle(
                  color: AppColors.aquaTint,
                  fontSize: 28,
                  fontWeight: FontWeight.w800)),
          AppText(label,
              style: const TextStyle(color: AppColors.white60, fontSize: 9)),
        ],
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
                  color: color, borderRadius: BorderRadius.circular(3))),
          const SizedBox(width: 6),
          AppText(label,
              style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 10,
                  fontWeight: FontWeight.w600)),
        ],
      );
}

class _Moment extends StatelessWidget {
  const _Moment({required this.activity});
  final _Activity activity;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Container(
              width: 39,
              height: 39,
              decoration: BoxDecoration(
                  color: activity.color,
                  borderRadius: BorderRadius.circular(13)),
              child: Icon(activity.icon, color: activity.iconColor, size: 18)),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(activity.title,
                    style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 11,
                        fontWeight: FontWeight.w800)),
                AppText(activity.detail,
                    style:
                        const TextStyle(color: AppColors.muted, fontSize: 9)),
              ],
            ),
          ),
        ],
      );
}
