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
  String _filter = 'All';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<MedicineEntry> _readMedicines() =>
      _store.medicines.map(MedicineEntry.fromMap).toList(growable: false);

  List<MedicineEntry> _applyFilters(List<MedicineEntry> medicines) {
    final query = _searchController.text.trim().toLowerCase();
    return medicines
        .where((m) {
          final matchesSearch = m.name.toLowerCase().contains(query);
          final matchesFilter =
              _filter == 'All' ||
              (_filter == 'Low stock' && m.stock != null && m.stock! <= 10);
          return matchesSearch && matchesFilter;
        })
        .toList(growable: false);
  }

  Future<void> _persist(List<MedicineEntry> updated) async {
    try {
      await _store.replaceMedicines(
        updated.map((m) => m.toMap()).toList(growable: false),
      );
    } catch (error) {
      if (mounted) AppToast.error(context, 'Unable to save medicine changes.');
      debugPrint('Medicine persistence error: $error');
    }
  }

  Future<void> _addMedicine() async {
    final result = await context.push<MedicineEntry>(AppRoutes.addMedicine);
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
    final index = current.indexWhere((m) => m.id == medicine.id);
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
    final current = _readMedicines().where((m) => m.id != medicine.id).toList();
    await _persist(current);
    if (mounted) AppToast.show(context, '${medicine.name} removed.');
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

  void _clearSearch() => setState(() {
    _searchController.clear();
    _filter = 'All';
  });

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _store,
    builder: (context, _) {
      final medicines = _readMedicines();
      final filtered = _applyFilters(medicines);
      final totalDoses = medicines.fold<int>(
        0,
        (sum, m) => sum + m.times.length,
      );
      final takenDoses = medicines.fold<int>(
        0,
        (sum, m) =>
            sum +
            m.takenSlots
                .where((i) => i >= 0 && i < m.times.length)
                .toSet()
                .length,
      );
      final progress = totalDoses == 0
          ? 0.0
          : (takenDoses / totalDoses).clamp(0.0, 1.0).toDouble();

      return Scaffold(
        backgroundColor: AppColors.canvas,
        body: SafeArea(
          child: CustomScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                sliver: SliverToBoxAdapter(child: _buildHeader()),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverToBoxAdapter(
                  child: _ProgressHeroCard(
                    progress: progress,
                    takenDoses: takenDoses,
                    totalDoses: totalDoses,
                    medicineCount: medicines.length,
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 26, 20, 14),
                sliver: SliverToBoxAdapter(child: _buildSearchAndFilters()),
              ),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  6,
                  20,
                  filtered.isEmpty ? 110 : 14,
                ),
                sliver: filtered.isEmpty
                    ? SliverToBoxAdapter(
                        child: _buildEmptyState(medicines.isEmpty),
                      )
                    : SliverList(
                        delegate: SliverChildBuilderDelegate((context, index) {
                          final medicine = filtered[index];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: MedicineCard(
                              medicine: medicine,
                              onEdit: () => _editMedicine(medicine),
                              onDelete: () => _deleteMedicine(medicine),
                              onToggleSlot: (slot, isTaken) =>
                                  _handleSlotTap(medicine, slot, isTaken),
                            ),
                          );
                        }, childCount: filtered.length),
                      ),
              ),
              if (medicines.isNotEmpty && filtered.isNotEmpty)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 110),
                  sliver: SliverToBoxAdapter(
                    child: AppButton.outline(
                      'Add another medicine',
                      icon: Icons.add_rounded,
                      onPressed: _addMedicine,
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );

  Widget _buildHeader() => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppText.bodySmall.muted.semiBold(
              'Your wellness',
              letterSpacing: 0.3,
            ),
            const AppGap.vertical(5),
            AppText.h1.heavy.ink('My Medicines', letterSpacing: -0.6),
          ],
        ),
      ),
      const AppGap.horizontal(12),
      AppButton.primary(
        'Add',
        icon: Icons.add_rounded,
        expand: false,
        height: 44,
        fontSize: 12,
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
        onPressed: _addMedicine,
      ),
    ],
  );

  Widget _buildSearchAndFilters() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SizedBox(
        height: 54,
        child: AppTextField.search(
          controller: _searchController,
          hint: 'Search medicines...',
          onChanged: (_) => setState(() {}),
          onClear: () => setState(_searchController.clear),
        ),
      ),
      const AppGap.vertical(13),
      Row(
        children: [
          _filterChip('All'),
          const AppGap.horizontal(9),
          _filterChip('Low stock'),
        ],
      ),
    ],
  );

  Widget _filterChip(String value) => AppChip(
    label: value,
    selected: _filter == value,
    unselectedWeight: FontWeight.w700,
    onSelected: (_) => setState(() => _filter = value),
  );

  Widget _buildEmptyState(bool hasNoMedicines) => AppCard.soft(
    padding: EdgeInsets.zero,
    radius: 22,
    child: SizedBox(
      width: double.infinity,
      child: AppEmptyState(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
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
            : 'Try another search or change your filter.',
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
                'Clear filters',
                icon: Icons.refresh_rounded,
                onPressed: _clearSearch,
              ),
      ),
    ),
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
              AppText.bodySmall.color(AppColors.white.withValues(alpha: 0.85))(
                '$takenDoses of $totalDoses scheduled doses marked taken',
              ),
              const AppGap.vertical(9),
              AppText.label.champagne.bold('$medicineCount medicines added'),
            ],
          ),
        ),
      ],
    ),
  );
}
