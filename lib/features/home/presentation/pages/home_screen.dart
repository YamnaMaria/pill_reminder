import 'package:flutter/material.dart';
import 'package:pill_reminder/core/state/app_store.dart';
import 'package:pill_reminder/core/theme/index.dart';
import 'package:pill_reminder/core/utils/date_keys.dart';
import 'package:pill_reminder/core/widgets/index.dart';
import 'package:pill_reminder/features/medicine/domain/models/dose_status.dart';
import 'package:pill_reminder/features/medicine/domain/models/medicine_entry.dart';
import 'package:pill_reminder/features/water/domain/water_tracker.dart';

import '../widgets/home_widgets.dart';

class _ScheduledDoseItem {
  const _ScheduledDoseItem({
    required this.medicine,
    required this.slotIndex,
    required this.time,
    required this.status,
  });

  final MedicineEntry medicine;
  final int slotIndex;
  final TimeOfDay time;
  final DoseStatus status;

  int get minutesOfDay => time.hour * 60 + time.minute;
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    this.onViewAllMedicines,
    this.onOpenMenu,
  });

  final VoidCallback? onViewAllMedicines;
  final VoidCallback? onOpenMenu;

  Future<void> _toggleDose(
    BuildContext context, {
    required AppStore store,
    required MedicineEntry medicine,
    required int slot,
    required bool currentlyTaken,
  }) async {
    final slotTime = medicine.times[slot];
    final timeLabel = slotTime.format(context);

    // Check only when marking untaken (undo) or taking a future dose early.
    if (currentlyTaken) {
      final confirmed = await AppDialog.confirm(
        context,
        title: 'Undo this dose?',
        message: 'Mark the $timeLabel dose of ${medicine.name} as not taken?',
        cancel: 'Keep taken',
        confirm: 'Undo dose',
      );
      if (!confirmed || !context.mounted) return;
      await store.undoMedicineDose(medicineId: medicine.id, slotIndex: slot);
      return;
    }

    if (isFutureDoseTime(slotTime)) {
      final confirmed = await AppDialog.confirm(
        context,
        title: 'Take upcoming dose early?',
        message:
            'The $timeLabel dose of ${medicine.name} is scheduled for later today. Mark it as taken now?',
        cancel: 'Not yet',
        confirm: 'Mark taken',
      );
      if (!confirmed || !context.mounted) return;
    }

    await store.markMedicineDoseTaken(
      medicineId: medicine.id,
      slotIndex: slot,
    );
    if (context.mounted) {
      AppToast.show(context, '${medicine.name} marked as taken.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;
    final tracker = WaterTracker.instance;

    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final now = DateTime.now();
        final medicines = store.medicines.map(MedicineEntry.fromMap).toList();
        final takenCount = medicines.fold<int>(
          0,
          (sum, m) => sum + m.takenSlots.length,
        );
        final doseCount = medicines.fold<int>(
          0,
          (sum, m) => sum + m.times.length,
        );
        final streak = store.wellnessStreak;

        final scheduleItems = <_ScheduledDoseItem>[];
        for (final med in medicines) {
          for (var slot = 0; slot < med.times.length; slot++) {
            final t = med.times[slot];
            scheduleItems.add(
              _ScheduledDoseItem(
                medicine: med,
                slotIndex: slot,
                time: t,
                status: evaluateDoseStatus(
                  t,
                  isTaken: med.takenSlots.contains(slot),
                  isSkipped: med.skippedSlots.contains(slot),
                  now: now,
                ),
              ),
            );
          }
        }
        scheduleItems.sort((a, b) => a.minutesOfDay.compareTo(b.minutesOfDay));

        final nextUpcomingIndex = scheduleItems.indexWhere(
          (item) =>
              item.status == DoseStatus.due ||
              item.status == DoseStatus.upcoming,
        );

        return AppPadding.screen(
          child: ListView(
            children: [
              AppPageHeader(
                eyebrow: formatLongUpperDate(),
                title: 'A softer way\nto feel your best.',
                actionIcon: Icons.settings_rounded,
                onAction: onOpenMenu,
              ),
              const AppGap.vertical(23),
              const HomePermissionBanner(),
              HomeHeroCard(tracker: tracker),
              const AppGap.vertical(25),
              const AppSectionHeader('Today, gently'),
              Row(
                children: [
                  Expanded(
                    child: HomeMetricCard(
                      icon: Icons.medication_liquid_rounded,
                      value: '$takenCount/$doseCount',
                      label: 'Doses completed',
                      tint: AppColors.lilac,
                      iconColor: AppColors.mauve,
                    ),
                  ),
                  const AppGap.horizontal(12),
                  Expanded(
                    child: HomeMetricCard(
                      icon: Icons.local_fire_department_rounded,
                      value: '$streak ${streak == 1 ? 'day' : 'days'}',
                      label: 'Goal streak',
                      tint: AppColors.blush,
                      iconColor: AppColors.rose,
                    ),
                  ),
                ],
              ),
              const AppGap.vertical(25),
              AppSectionHeader(
                'Today’s pills & schedule',
                action: 'View all',
                onTap: onViewAllMedicines,
              ),
              AppCard.luxe(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: AppColors.lilac,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: const Icon(Icons.calendar_today_rounded,
                              size: 16, color: AppColors.primary),
                        ),
                        const AppGap.horizontal(9),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AppText.label.ink.heavy('DAILY TIMELINE',
                                  letterSpacing: 1),
                              AppText.helper.muted(
                                  '$takenCount of $doseCount doses completed'),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: doseCount > 0 && takenCount == doseCount
                                ? AppColors.sageLight
                                : AppColors.canvas,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: AppText.label.bold(
                            doseCount > 0 && takenCount == doseCount
                                ? 'Complete'
                                : '${(doseCount - takenCount).clamp(0, doseCount)} left',
                            color: doseCount > 0 && takenCount == doseCount
                                ? AppColors.success
                                : AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                    const AppGap.vertical(12),
                    if (scheduleItems.isEmpty)
                      const AppEmptyState(
                        title:
                            'No medicines scheduled yet. Add a medicine to see your daily timeline.',
                        padding: EdgeInsets.symmetric(vertical: 18),
                      )
                    else
                      for (var i = 0; i < scheduleItems.length; i++) ...[
                            if (i > 0) const AppGap.vertical(10),
                            HomeRitualRow(
                              time: scheduleItems[i]
                                  .time
                                  .format(context)
                                  .split(' ')
                                  .first,
                              period: scheduleItems[i]
                                  .time
                                  .period
                                  .name
                                  .toUpperCase(),
                              title: scheduleItems[i].medicine.name,
                              subtitle:
                                  '${scheduleItems[i].medicine.dosage} · ${scheduleItems[i].medicine.type}',
                              typeSpec: scheduleItems[i].medicine.typeSpec,
                              status: scheduleItems[i].status,
                              isNextUpcoming: i == nextUpcomingIndex,
                              onTap: () => _toggleDose(
                                context,
                                store: store,
                                medicine: scheduleItems[i].medicine,
                                slot: scheduleItems[i].slotIndex,
                                currentlyTaken:
                                    scheduleItems[i].status == DoseStatus.taken,
                              ),
                            ),
                      ],
                  ],
                ),
              ),
              const AppGap.vertical(22),
              AppCard.luxe(
                color: AppColors.sageLight,
                child: Row(
                  children: [
                    const Icon(
                      Icons.eco_rounded,
                      color: AppColors.sageDark,
                      size: 25,
                    ),
                    const AppGap.horizontal(12),
                    Expanded(
                      child: AppText.bodySmall.ink.semiBold(
                        'Pause. Breathe. Sip. Your wellbeing is built in the quiet moments.',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
