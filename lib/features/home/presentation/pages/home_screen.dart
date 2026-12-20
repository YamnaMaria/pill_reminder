import 'package:flutter/material.dart';
import 'package:pill_reminder/core/state/app_store.dart';
import 'package:pill_reminder/core/theme/index.dart';
import 'package:pill_reminder/core/utils/date_keys.dart';
import 'package:pill_reminder/core/widgets/index.dart';
import 'package:pill_reminder/features/medicine/domain/models/medicine_entry.dart';
import 'package:pill_reminder/features/water/domain/water_tracker.dart';

import '../widgets/home_widgets.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, this.onViewAllMedicines});

  final VoidCallback? onViewAllMedicines;

  Future<void> _toggleDose(
    BuildContext context, {
    required AppStore store,
    required MedicineEntry medicine,
    required int slot,
    required bool currentlyTaken,
  }) async {
    final timeLabel = medicine.times[slot].format(context);
    final confirmed = await AppDialog.confirm(
      context,
      title: currentlyTaken ? 'Undo this dose?' : 'Mark dose as taken?',
      message: currentlyTaken
          ? 'Mark the $timeLabel dose of ${medicine.name} as not taken?'
          : 'Confirm that you have taken ${medicine.name} scheduled for $timeLabel.',
      confirm: currentlyTaken ? 'Undo dose' : 'Confirm taken',
    );
    if (!confirmed) return;

    if (currentlyTaken) {
      await store.undoMedicineDose(medicineId: medicine.id, slotIndex: slot);
    } else {
      await store.markMedicineDoseTaken(
        medicineId: medicine.id,
        slotIndex: slot,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;
    final tracker = WaterTracker.instance;

    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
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

        return ListView(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 120),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText.label.mauve.bold(
                        formatLongUpperDate(),
                        letterSpacing: 1.8,
                      ),
                      const AppGap.sm(),
                      AppText.display('A softer way\nto feel your best.'),
                    ],
                  ),
                ),
                AppImage(
                  'assets/images/icon.png',
                  width: 52,
                  height: 52,
                  fit: BoxFit.cover,
                  radius: 16,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: .12),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
              ],
            ),
            const AppGap.vertical(23),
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
              'Your next little rituals',
              action: 'View all',
              onTap: onViewAllMedicines,
            ),
            AppCard.luxe(
              child: medicines.isEmpty
                  ? const AppEmptyState(
                      title: 'No medicines added yet. Add a medicine to see your daily schedule.',
                      padding: EdgeInsets.symmetric(vertical: 18),
                    )
                  : Column(
                      children: [
                        for (var m = 0; m < medicines.length; m++) ...[
                          if (m > 0) const AppGap.lg(),
                          for (
                            var slot = 0;
                            slot < medicines[m].times.length;
                            slot++
                          ) ...[
                            if (medicines[m].times.length > 1 && slot > 0)
                              const Padding(
                                padding: EdgeInsets.only(left: 57),
                                child: AppDivider(height: 20),
                              ),
                            HomeRitualRow(
                              time: medicines[m].times[slot]
                                  .format(context)
                                  .split(' ')
                                  .first,
                              period: medicines[m].times[slot].period.name
                                  .toUpperCase(),
                              title: medicines[m].name,
                              subtitle:
                                  '${medicines[m].dosage} · ${medicines[m].frequency}',
                              done: medicines[m].takenSlots.contains(slot),
                              onTap: () => _toggleDose(
                                context,
                                store: store,
                                medicine: medicines[m],
                                slot: slot,
                                currentlyTaken: medicines[m].takenSlots
                                    .contains(slot),
                              ),
                            ),
                          ],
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
        );
      },
    );
  }
}
