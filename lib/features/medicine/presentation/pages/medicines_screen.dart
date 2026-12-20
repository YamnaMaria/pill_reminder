
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:pill_reminder/core/routing/app_routes.dart';
import 'package:pill_reminder/core/state/app_store.dart';
import 'package:pill_reminder/core/theme/index.dart';
import 'package:pill_reminder/core/widgets/index.dart';

import '../../domain/models/medicine_entry.dart';
import '../widgets/medicine_card.dart';

class MedicinesScreen extends StatefulWidget {
  const MedicinesScreen({super.key});

  @override
  State<MedicinesScreen> createState() => _MedicinesScreenState();
}

class _MedicinesScreenState extends State<MedicinesScreen> {
  final _searchController = TextEditingController();
  final _store = AppStore.instance;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<MedicineEntry> _readMedicines() =>
      _store.medicines.map(MedicineEntry.fromMap).toList();

  List<MedicineEntry> _searchMedicines(
      List<MedicineEntry> medicines,
      ) {
    final query = _searchController.text.trim().toLowerCase();

    if (query.isEmpty) return medicines;

    return medicines
        .where((medicine) => medicine.name.toLowerCase().contains(query))
        .toList();
  }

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

    final current = _readMedicines()
        .where((item) => item.id != medicine.id)
        .toList();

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

    if (!isTaken) {
      await _store.markMedicineDoseTaken(
        medicineId: medicine.id,
        slotIndex: slotIndex,
      );

      if (mounted) {
        AppToast.show(context, '${medicine.name} marked as taken.');
      }
      return;
    }

    final time = medicine.times[slotIndex].format(context);

    final confirmed = await AppDialog.confirm(
      context,
      title: 'Undo taken status?',
      message: 'Mark the $time dose of ${medicine.name} as not taken?',
      cancel: 'Keep taken',
      confirm: 'Yes, undo',
    );

    if (!confirmed || !mounted) return;

    await _store.undoMedicineDose(
      medicineId: medicine.id,
      slotIndex: slotIndex,
    );
  }

  void _clearSearch() {
    setState(() {
      _searchController.clear();
    });
  }

  Widget _buildSearch() => SizedBox(
    height: 50,
    child: AppTextField.search(
      controller: _searchController,
      hint: 'Search medicines...',
      onChanged: (_) => setState(() {}),
      onClear: () => setState(_searchController.clear),
    ),
  );

  Widget _buildEmptyState(bool hasNoMedicines) => AppCard.soft(
    padding: EdgeInsets.zero,
    radius: 22,
    child: SizedBox(
      width: double.infinity,
      child: AppEmptyState(
        padding: const EdgeInsets.symmetric(
          horizontal: 24,
          vertical: 28,
        ),
        icon: hasNoMedicines
            ? Icons.medication_outlined
            : Icons.search_off_rounded,
        iconColor: AppColors.rose,
        iconBackground: AppColors.blush.withValues(alpha: 0.45),
        iconSize: 36,
        title: hasNoMedicines
            ? 'Your medicine list is empty'
            : 'No medicines found',
        message: hasNoMedicines
            ? 'Add your first medicine to start managing your daily reminders.'
            : 'Try another medicine name.',
        action: hasNoMedicines
            ? AppButton.primary(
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
        )
            : AppButton.secondary(
          'Clear search',
          icon: Icons.refresh_rounded,
          onPressed: _clearSearch,
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _store,
    builder: (context, _) {
      final medicines = _readMedicines();
      final filtered = _searchMedicines(medicines);

      final totalDoses = medicines.fold<int>(
        0,
            (sum, medicine) => sum + medicine.times.length,
      );

      final takenDoses = medicines.fold<int>(
        0,
            (sum, medicine) =>
        sum +
            medicine.takenSlots
                .where(
                  (i) => i >= 0 && i < medicine.times.length,
            )
                .toSet()
                .length,
      );

      final remainingDoses =
      (totalDoses - takenDoses).clamp(0, totalDoses);

      final progress = totalDoses == 0
          ? 0.0
          : (takenDoses / totalDoses).clamp(0.0, 1.0).toDouble();

      return AppPadding.screen(
        child: ListView(
          keyboardDismissBehavior:
          ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            AppPageHeader(
              title: 'My Medicines',
              subtitle: 'Your daily medication routine.',
              actionIcon: Icons.add_rounded,
              onAction: _addMedicine,
            ),

            const AppGap.lg(),

            _MedicineProgressCard(
              progress: progress,
              takenDoses: takenDoses,
              totalDoses: totalDoses,
            ),

            const AppGap.md(),

            Row(
              children: [
                Expanded(
                  child: _MedicineStatCard(
                    icon: Icons.medication_outlined,
                    label: 'MEDICINES',
                    value: '${medicines.length}',
                    color: AppColors.medicineAccent,
                  ),
                ),
                const AppGap.horizontal(10),
                Expanded(
                  child: _MedicineStatCard(
                    icon: Icons.check_circle_outline_rounded,
                    label: 'TAKEN',
                    value: '$takenDoses',
                    color: AppColors.success,
                  ),
                ),
                const AppGap.horizontal(10),
                Expanded(
                  child: _MedicineStatCard(
                    icon: Icons.schedule_rounded,
                    label: 'REMAINING',
                    value: '$remainingDoses',
                    color: AppColors.warm,
                  ),
                ),
              ],
            ),

            const AppGap.lg(),

            _buildSearch(),

            const AppGap.md(),

            Row(
              children: [
                AppText.title('Your medicines', size: 17),
                const Spacer(),
                AppText.label
                    .color(AppColors.muted)
                    .bold('${filtered.length} items'),
              ],
            ),

            const AppGap.sm(),

            if (filtered.isEmpty)
              _buildEmptyState(medicines.isEmpty)
            else
              ...[
                for (final medicine in filtered) ...[
                  MedicineCard(
                    medicine: medicine,
                    onEdit: () => _editMedicine(medicine),
                    onDelete: () => _deleteMedicine(medicine),
                    onToggleSlot: (slot, isTaken) =>
                        _handleSlotTap(medicine, slot, isTaken),
                  ),
                  const AppGap.sm(),
                ],
                AppButton.outline(
                  'Add another medicine',
                  icon: Icons.add_rounded,
                  onPressed: _addMedicine,
                ),
              ],
          ],
        ),
      );
    },
  );
}

class _MedicineProgressCard extends StatelessWidget {
  const _MedicineProgressCard({
    required this.progress,
    required this.takenDoses,
    required this.totalDoses,
  });

  final double progress;
  final int takenDoses;
  final int totalDoses;

  @override
  Widget build(BuildContext context) {
    final remaining = (totalDoses - takenDoses).clamp(0, totalDoses);

    return AppCard(
    padding: const EdgeInsets.all(18),
    radius: 23,
    gradient: AppGradients.medicineHero,
    shadow: [
      BoxShadow(
        color: AppColors.primary.withValues(alpha: 0.14),
        blurRadius: 20,
        offset: const Offset(0, 7),
      ),
    ],
    child: Row(
      children: [
        AppProgress.ring(
          value: progress,
          backgroundColor: AppColors.white.withValues(alpha: 0.20),
          center: AppText.title.white.heavy(
            '${(progress * 100).round()}%',
            size: 17,
          ),
        ),
        const AppGap.horizontal(16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText.label.white.bold("TODAY'S PROGRESS"),
              const AppGap.vertical(6),
              AppText.title.white(
                '$takenDoses of $totalDoses doses',
                size: 19,
              ),
              const AppGap.vertical(4),
              AppText.bodySmall.color(
                AppColors.white.withValues(alpha: 0.85),
              )(
                totalDoses == 0
                    ? 'Add medicines to begin tracking.'
                    : '$remaining doses remaining',
              ),
            ],
          ),
        ),
      ],
    ),
        );}
}

class _MedicineStatCard extends StatelessWidget {
  const _MedicineStatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) => AppCard.soft(
    padding: const EdgeInsets.all(12),
    radius: 18,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(
            icon,
            size: 17,
            color: color,
          ),
        ),
        const AppGap.vertical(10),
        AppText.title(value, size: 22),
        const AppGap.vertical(3),
        AppText.label.color(AppColors.muted).bold(
          label,
          size: 10,
        ),
      ],
    ),
  );
}
