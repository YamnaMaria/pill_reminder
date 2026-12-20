import 'package:flutter/material.dart';
import 'package:pill_reminder/core/l10n/app_strings.dart';
import 'package:pill_reminder/core/theme/app_gradients.dart';
import 'package:pill_reminder/core/theme/app_colors.dart';

import 'package:pill_reminder/core/water_tracker.dart';
import 'package:pill_reminder/core/state/app_store.dart';
import 'package:pill_reminder/features/medicine/domain/models/medicine_entry.dart';
import 'package:pill_reminder/core/widgets/luxe_card.dart';
import 'package:pill_reminder/core/widgets/animated_orb.dart';
import 'package:pill_reminder/core/widgets/section_title.dart';

import 'package:pill_reminder/core/widgets/app_text.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback? onViewAllMedicines;

  const HomeScreen({super.key, this.onViewAllMedicines});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String get _todayLabel {
    const weekdays = [
      'MONDAY',
      'TUESDAY',
      'WEDNESDAY',
      'THURSDAY',
      'FRIDAY',
      'SATURDAY',
      'SUNDAY'
    ];
    const months = [
      'JANUARY',
      'FEBRUARY',
      'MARCH',
      'APRIL',
      'MAY',
      'JUNE',
      'JULY',
      'AUGUST',
      'SEPTEMBER',
      'OCTOBER',
      'NOVEMBER',
      'DECEMBER'
    ];
    final now = DateTime.now();
    return '${weekdays[now.weekday - 1]}, ${now.day} ${months[now.month - 1]}';
  }

  final waterTracker = WaterTracker.instance;

  final AppStore store = AppStore.instance;
  List<MedicineEntry> get _medicines =>
      store.medicines.map(MedicineEntry.fromMap).toList();
  int get _takenCount =>
      _medicines.fold(0, (sum, item) => sum + item.takenSlots.length);
  int get _doseCount =>
      _medicines.fold(0, (sum, item) => sum + item.times.length);

  Future<void> _toggleDose(
    String medicineId,
    int slot,
    String medicineName,
    TimeOfDay scheduledTime,
    bool currentlyTaken,
  ) async {
    final timeLabel = scheduledTime.format(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: AppText(
          currentlyTaken ? 'Undo this dose?' : 'Mark dose as taken?',
          style: const TextStyle(
              color: AppColors.ink, fontWeight: FontWeight.w800),
        ),
        content: AppText(
          currentlyTaken
              ? 'Mark the $timeLabel dose of $medicineName as not taken?'
              : 'Confirm that you have taken $medicineName scheduled for $timeLabel.',
          style: const TextStyle(color: AppColors.muted, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const AppText(AppStrings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            child: AppText(currentlyTaken ? 'Undo dose' : 'Confirm taken'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    if (currentlyTaken) {
      await store.undoMedicineDose(medicineId: medicineId, slotIndex: slot);
    } else {
      await store.markMedicineDoseTaken(
          medicineId: medicineId, slotIndex: slot);
    }
  }

  @override
  void initState() {
    super.initState();
    store.addListener(_onWaterChanged);
  }

  void _onWaterChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    store.removeListener(_onWaterChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final progress = waterTracker.progress;

    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 120),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    _todayLabel,
                    style: TextStyle(
                      fontSize: 11,
                      letterSpacing: 1.8,
                      color: AppColors.mauve,
                      fontWeight: FontWeight.w800,
                      fontFamily: 'sans-serif',
                    ),
                  ),
                  const SizedBox(height: 8),
                  AppText(
                    'A softer way\nto feel your best.',
                    style: Theme.of(context).textTheme.headlineLarge,
                  ),
                ],
              ),
            ),
            Container(
              width: 52,
              height: 52,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: AppColors.transparent,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: .12),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Image.asset(
                'assets/images/icon.png',
                fit: BoxFit.cover,
              ),
            ),
          ],
        ),
        const SizedBox(height: 23),
        LuxeCard(
          gradient: AppGradients.homeHero,
          padding: const EdgeInsets.fromLTRB(20, 20, 17, 19),
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const AppText(
                          'YOUR DAILY RITUAL',
                          style: TextStyle(
                            color: AppColors.lavenderTint,
                            fontSize: 11,
                            letterSpacing: 1.7,
                            fontWeight: FontWeight.w800,
                            fontFamily: 'sans-serif',
                          ),
                        ),
                        const SizedBox(height: 10),
                        const AppText(
                          'Hydration,\nin harmony.',
                          style: TextStyle(
                            color: AppColors.white,
                            fontSize: 24,
                            height: 1.13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 12),
                        AppText(
                          waterTracker.consumedText,
                          style: const TextStyle(
                            color: AppColors.aquaTint,
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        AppText(
                          'of ${waterTracker.goalText} daily intention',
                          style: const TextStyle(
                            color: AppColors.white60,
                            fontSize: 11,
                            fontFamily: 'sans-serif',
                          ),
                        ),
                      ],
                    ),
                  ),
                  AnimatedOrb(
                    size: 138,
                    progress: progress,
                  ),
                ],
              ),
              const SizedBox(height: 17),
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 5,
                        backgroundColor: AppColors.white24,
                        color: AppColors.water,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  AppText(
                    '${(progress * 100).round()}%',
                    style: const TextStyle(
                      color: AppColors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 15),
              Row(
                children: [
                  const Icon(
                    Icons.auto_awesome,
                    color: AppColors.water,
                    size: 14,
                  ),
                  const SizedBox(width: 7),
                  const Expanded(
                    child: AppText(
                      'A little at a time is still progress.',
                      style: TextStyle(
                        color: AppColors.white70,
                        fontSize: 11,
                        fontFamily: 'sans-serif',
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      waterTracker.addOneGlass();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.water,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: AppText(
                        waterTracker.unit == WaterUnit.glasses
                            ? '+ Add 1 glass'
                            : '+ Add ${waterTracker.glassSizeMl} ml',
                        style: const TextStyle(
                          color: AppColors.primaryDeep,
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          fontFamily: 'sans-serif',
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 25),
        const SectionTitle('Today, gently'),
        Row(
          children: [
            Expanded(
              child: _Metric(
                icon: Icons.medication_liquid_rounded,
                value: '$_takenCount/$_doseCount',
                label: 'Doses completed',
                tint: AppColors.lilac,
                iconColor: AppColors.mauve,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _Metric(
                icon: Icons.local_fire_department_rounded,
                value:
                    '${store.wellnessStreak} ${store.wellnessStreak == 1 ? 'day' : 'days'}',
                label: 'Goal streak',
                tint: AppColors.blush,
                iconColor: AppColors.rose,
              ),
            ),
          ],
        ),
        const SizedBox(height: 25),
        SectionTitle(
          'Your next little rituals',
          action: 'View all',
          onTap: widget.onViewAllMedicines,
        ),
        LuxeCard(
          child: _medicines.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 18),
                  child: AppText(
                      'No medicines added yet. Add a medicine to see your daily schedule.',
                      style: TextStyle(color: AppColors.muted, fontSize: 12)),
                )
              : Column(
                  children: [
                    for (var medicineIndex = 0;
                        medicineIndex < _medicines.length;
                        medicineIndex++) ...[
                      if (medicineIndex > 0) const SizedBox(height: 16),
                      for (var slot = 0;
                          slot < _medicines[medicineIndex].times.length;
                          slot++) ...[
                        if (_medicines[medicineIndex].times.length > 1 &&
                            slot > 0)
                          const Padding(
                            padding: EdgeInsets.only(left: 57),
                            child: Divider(height: 20, color: AppColors.line),
                          ),
                        _Ritual(
                          time: _medicines[medicineIndex]
                              .times[slot]
                              .format(context)
                              .split(' ')
                              .first,
                          am: _medicines[medicineIndex]
                              .times[slot]
                              .period
                              .name
                              .toUpperCase(),
                          title: _medicines[medicineIndex].name,
                          sub:
                              '${_medicines[medicineIndex].dosage} · ${_medicines[medicineIndex].frequency}',
                          done: _medicines[medicineIndex]
                              .takenSlots
                              .contains(slot),
                          onTap: () => _toggleDose(
                            _medicines[medicineIndex].id,
                            slot,
                            _medicines[medicineIndex].name,
                            _medicines[medicineIndex].times[slot],
                            _medicines[medicineIndex].takenSlots.contains(slot),
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
        ),
        const SizedBox(height: 22),
        LuxeCard(
          color: AppColors.sageLight,
          child: const Row(
            children: [
              Icon(
                Icons.eco_rounded,
                color: AppColors.sageDark,
                size: 25,
              ),
              SizedBox(width: 12),
              Expanded(
                child: AppText(
                  'Pause. Breathe. Sip. Your wellbeing is built in the quiet moments.',
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 12,
                    height: 1.5,
                    fontWeight: FontWeight.w600,
                    fontFamily: 'sans-serif',
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color tint;
  final Color iconColor;

  const _Metric({
    required this.icon,
    required this.value,
    required this.label,
    required this.tint,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return LuxeCard(
      padding: const EdgeInsets.all(15),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: tint,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              icon,
              color: iconColor,
              size: 19,
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  value,
                  style: const TextStyle(
                    fontSize: 18,
                    color: AppColors.ink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                AppText(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.muted,
                    fontFamily: 'sans-serif',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Ritual extends StatelessWidget {
  final String time;
  final String am;
  final String title;
  final String sub;
  final bool done;
  final VoidCallback onTap;

  const _Ritual({
    required this.time,
    required this.am,
    required this.title,
    required this.sub,
    required this.done,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 47,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText(
                time,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.ink,
                  fontWeight: FontWeight.w800,
                  fontFamily: 'sans-serif',
                ),
              ),
              AppText(
                am,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.muted,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'sans-serif',
                ),
              ),
            ],
          ),
        ),
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: done
                  ? [AppColors.sageLight, AppColors.sageTint]
                  : [AppColors.lilac, AppColors.blush],
            ),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(
            done ? Icons.check_rounded : Icons.spa_rounded,
            color: done ? AppColors.sageDark : AppColors.mauve,
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText(
                title,
                style: const TextStyle(
                  color: AppColors.ink,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                  fontFamily: 'sans-serif',
                ),
              ),
              AppText(
                sub,
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 11,
                  fontFamily: 'sans-serif',
                ),
              ),
            ],
          ),
        ),
        GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 11,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              color: done ? AppColors.sageLight : AppColors.surface,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: AppColors.line),
            ),
            child: AppText(
              done ? 'Done' : 'Mark',
              style: TextStyle(
                color: done ? AppColors.sageDark : AppColors.mauve,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                fontFamily: 'sans-serif',
              ),
            ),
          ),
        ),
      ],
    );
  }
}
