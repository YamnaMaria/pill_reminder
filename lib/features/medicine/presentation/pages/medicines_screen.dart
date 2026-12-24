import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:pill_reminder/core/notifications/index.dart';
import 'package:pill_reminder/core/routing/app_routes.dart';
import 'package:pill_reminder/core/state/app_store.dart';
import 'package:pill_reminder/core/theme/index.dart';
import 'package:pill_reminder/core/widgets/index.dart';

import '../../domain/models/dose_status.dart';
import '../../domain/models/medicine_entry.dart';
import '../widgets/medicine_card.dart';

class MedicinesScreen extends StatefulWidget {
  const MedicinesScreen({super.key});

  @override
  State<MedicinesScreen> createState() => _MedicinesScreenState();
}

class _MedicinesScreenState extends State<MedicinesScreen> {
  final _store = AppStore.instance;

  List<MedicineEntry> _readMedicines() =>
      _store.medicines.map(MedicineEntry.fromMap).toList();

  Future<void> _persist(List<MedicineEntry> updated) async {
    try {
      await _store.replaceMedicines(
        updated.map((medicine) => medicine.toMap()).toList(),
      );
    } catch (error) {
      if (mounted) {
        AppToast.error(context, 'Unable to save medicine changes.');
      }
      debugPrint('Medicine persistence error: $error');
    }
  }

  Future<void> _addMedicine() async {
    final result = await context.push<MedicineEntry>(
      AppRoutes.addMedicine,
    );

    if (!mounted || result == null) return;

    await _persist([..._readMedicines(), result]);
  }

  Future<void> _editMedicine(MedicineEntry medicine) async {
    final result = await context.push<MedicineEntry>(
      AppRoutes.editMedicine,
      extra: medicine,
    );

    if (!mounted || result == null) return;

    final current = List<MedicineEntry>.of(_readMedicines());
    final index = current.indexWhere((item) => item.id == medicine.id);

    if (index == -1) return;

    current[index] = result;
    await _persist(current);
  }

  Future<void> _deleteMedicine(MedicineEntry medicine) async {
    final confirmed = await AppDialog.confirm(
      context,
      title: 'Remove medicine?',
      message: 'Remove ${medicine.name} from your medicine list?',
      confirm: 'Remove',
      destructive: true,
      useFilledConfirm: false,
    );

    if (!confirmed || !mounted) return;

    final current =
        _readMedicines().where((item) => item.id != medicine.id).toList();

    await _persist(current);

    if (mounted) {
      AppToast.show(context, '${medicine.name} removed.');
    }
  }

  Future<void> _handleSlotTap(
    MedicineEntry medicine,
    int slotIndex,
    bool isTaken,
  ) async {
    if (slotIndex < 0 || slotIndex >= medicine.times.length) return;
    final slotTime = medicine.times[slotIndex];
    final timeLabel = slotTime.format(context);

    // Check only when marking untaken (undo) or taking a future dose early.
    if (isTaken) {
      final confirmed = await AppDialog.confirm(
        context,
        title: 'Undo taken status?',
        message: 'Mark the $timeLabel dose of ${medicine.name} as not taken?',
        cancel: 'Keep taken',
        confirm: 'Yes, undo',
      );
      if (!confirmed || !mounted) return;

      await _store.undoMedicineDose(
        medicineId: medicine.id,
        slotIndex: slotIndex,
      );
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
      if (!confirmed || !mounted) return;
    }

    await _store.markMedicineDoseTaken(
      medicineId: medicine.id,
      slotIndex: slotIndex,
    );

    if (mounted) {
      AppToast.show(context, '${medicine.name} marked as taken.');
    }
  }

  Widget _buildEmptyState() => AppCard.soft(
        padding: EdgeInsets.zero,
        radius: 22,
        child: SizedBox(
          width: double.infinity,
          child: AppEmptyState(
            padding: const EdgeInsets.symmetric(
              horizontal: 24,
              vertical: 32,
            ),
            icon: Icons.medication_outlined,
            iconColor: AppColors.rose,
            iconBackground: AppColors.blush.withValues(alpha: 0.45),
            iconSize: 36,
            title: 'Your medicine list is empty',
            message:
                'Add your first medicine to start managing your daily reminders.',
            action: AppButton.primary(
              'Add your first medicine',
              icon: Icons.add_rounded,
              iconSize: 18,
              expand: false,
              height: 44,
              radius: 13,
              padding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 13,
              ),
              onPressed: _addMedicine,
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _store.medicineScreenChanges,
        builder: (context, _) {
          final medicines = _readMedicines();

          final totalDoses = medicines.fold<int>(
            0,
            (sum, medicine) => sum + medicine.times.length,
          );

          final takenDoses = medicines.fold<int>(
            0,
            (sum, medicine) =>
                sum +
                medicine.takenSlots
                    .where((i) => i >= 0 && i < medicine.times.length)
                    .toSet()
                    .length,
          );

          final progress = totalDoses == 0
              ? 0.0
              : (takenDoses / totalDoses).clamp(0.0, 1.0).toDouble();

          return AppPadding.screen(
            child: ListView.builder(
              cacheExtent: 500,
              itemCount: medicines.isEmpty ? 7 : medicines.length + 7,
              itemBuilder: (context, index) {
                switch (index) {
                  case 0:
                    return AppPageHeader(
                      title: 'My Medicines',
                      subtitle: 'Manage your daily medication routine.',
                      actionIcon: Icons.add_rounded,
                      onAction: _addMedicine,
                    );
                  case 1:
                    return const AppGap.xxl();
                  case 2:
                    if (!(_store.preferences['medicineReminders'] ?? true)) {
                      return const SizedBox.shrink();
                    }
                    return ValueListenableBuilder<AndroidReliabilityStatus>(
                      valueListenable: AndroidReliabilityService.instance.statusNotifier,
                      builder: (_, status, __) {
                        if (!status.hasIssuesFor(PermissionScope.medicine)) {
                          return const SizedBox.shrink();
                        }
                        return const Padding(
                          padding: EdgeInsets.only(bottom: 18),
                          child: PermissionDangerZone(
                            scope: PermissionScope.medicine,
                            compact: true,
                          ),
                        );
                      },
                    );
                  case 3:
                    return _ProgressHeroCard(
                      progress: progress,
                      takenDoses: takenDoses,
                      totalDoses: totalDoses,
                      medicineCount: medicines.length,
                    );
                  case 4:
                    return const AppGap.xxl();
                  case 5:
                    if (medicines.isEmpty) return const SizedBox.shrink();
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const AppSectionHeader('All medicines'),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.lilac,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: AppText.label.primary.bold('${medicines.length} total'),
                            ),
                          ],
                        ),
                        const AppGap.md(),
                      ],
                    );
                  case 6:
                    if (medicines.isEmpty) return _buildEmptyState();
                    return RepaintBoundary(
                      child: MedicineCard(
                      medicine: medicines[0],
                      onEdit: () => _editMedicine(medicines[0]),
                      onDelete: () => _deleteMedicine(medicines[0]),
                      onToggleSlot: (slot, isTaken) => _handleSlotTap(medicines[0], slot, isTaken),
                      ),
                    );
                  default:
                    if (index < 6 + medicines.length) {
                      final medicine = medicines[index - 6];
                      return Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: RepaintBoundary(
                          child: MedicineCard(
                          medicine: medicine,
                          onEdit: () => _editMedicine(medicine),
                          onDelete: () => _deleteMedicine(medicine),
                          onToggleSlot: (slot, isTaken) => _handleSlotTap(medicine, slot, isTaken),
                          ),
                        ),
                      );
                    }
                    return Padding(
                      padding: const EdgeInsets.only(top: 12, bottom: 20),
                      child: AppButton.outline(
                        'Add another medicine',
                        icon: Icons.add_rounded,
                        onPressed: _addMedicine,
                      ),
                    );
                }
              },
            ),
          );
        },
      );
}

class _ProgressHeroCard extends StatelessWidget {
  const _ProgressHeroCard({
    required this.progress,
    required this.takenDoses,
    required this.totalDoses,
    required this.medicineCount,
  });

  final double progress;
  final int takenDoses;
  final int totalDoses;
  final int medicineCount;

  @override
  Widget build(BuildContext context) => AppCard(
        padding: const EdgeInsets.all(20),
        radius: 23,
        gradient: AppGradients.medicineHero,
        shadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.18),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
        child: Row(
          children: [
            AppProgress.ring(
              value: progress,
              backgroundColor: AppColors.white.withValues(alpha: 0.18),
              center: AppText.title.white.heavy(
                '${(progress * 100).round()}%',
                size: 17,
              ),
            ),
            const AppGap.horizontal(18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText.title.white('Dose progress', size: 16),
                  const AppGap.vertical(6),
                  AppText.bodySmall.color(
                    AppColors.white.withValues(alpha: 0.85),
                  )(
                    '$takenDoses of $totalDoses scheduled doses marked taken',
                  ),
                  const AppGap.vertical(9),
                  AppText.label.champagne.bold(
                    '$medicineCount ${medicineCount == 1 ? 'medicine' : 'medicines'} active',
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}
