import 'package:flutter/material.dart';
import 'package:pill_reminder/core/theme/app_gradients.dart';
import 'package:pill_reminder/core/theme/app_colors.dart';
import 'package:pill_reminder/core/routing/app_routes.dart';
import 'package:go_router/go_router.dart';

import 'package:pill_reminder/core/state/app_store.dart';
import 'package:pill_reminder/features/medicine/domain/models/medicine_entry.dart';

import 'package:pill_reminder/core/widgets/app_text.dart';

class MedicinesScreen extends StatefulWidget {
  const MedicinesScreen({super.key});

  @override
  State<MedicinesScreen> createState() => _MedicinesScreenState();
}

class _MedicinesScreenState extends State<MedicinesScreen> {
  final TextEditingController _searchController = TextEditingController();

  final AppStore _store = AppStore.instance;

  final List<MedicineEntry> _medicines = [];

  String _filter = 'All';

  @override
  void initState() {
    super.initState();

    _syncFromStore();
    _store.addListener(_syncFromStore);
  }

  @override
  void dispose() {
    _store.removeListener(_syncFromStore);
    _searchController.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------
  // DATA MANAGEMENT
  // ---------------------------------------------------------

  void _syncFromStore() {
    if (!mounted) {
      _medicines
        ..clear()
        ..addAll(_store.medicines.map(MedicineEntry.fromMap));
      return;
    }

    final latest = _store.medicines.map(MedicineEntry.fromMap).toList();

    setState(() {
      _medicines
        ..clear()
        ..addAll(latest);
    });
  }

  Future<void> _persist() async {
    try {
      await _store.replaceMedicines(
        _medicines.map((medicine) => medicine.toMap()).toList(growable: false),
      );
    } catch (error) {
      if (!mounted) return;

      _showMessage('Unable to save medicine changes.');
      debugPrint('Medicine persistence error: $error');
    }
  }

  List<MedicineEntry> get _filteredMedicines {
    final query = _searchController.text.trim().toLowerCase();

    return _medicines.where((medicine) {
      final matchesSearch = medicine.name.toLowerCase().contains(query);

      final matchesFilter = _filter == 'All' ||
          (_filter == 'Low stock' &&
              medicine.stock != null &&
              medicine.stock! <= 10);

      return matchesSearch && matchesFilter;
    }).toList();
  }

  int get _totalDoses {
    return _medicines.fold(
      0,
      (sum, medicine) => sum + medicine.times.length,
    );
  }

  int get _takenDoses {
    return _medicines.fold(0, (sum, medicine) {
      final validSlots = medicine.takenSlots
          .where((index) => index >= 0 && index < medicine.times.length)
          .toSet();

      return sum + validSlots.length;
    });
  }

  // ---------------------------------------------------------
  // MEDICINE ACTIONS
  // ---------------------------------------------------------

  Future<void> _addMedicine() async {
    final result = await context.push<MedicineEntry>(
      AppRoutes.addMedicine,
    );

    if (!mounted || result == null) return;

    setState(() {
      _medicines.add(result);
    });

    await _persist();
  }

  Future<void> _editMedicine(MedicineEntry medicine) async {
    final index = _medicines.indexOf(medicine);

    if (index == -1) return;

    final result = await context.push<MedicineEntry>(
      AppRoutes.editMedicine,
      extra: medicine,
    );

    if (!mounted || result == null) return;

    if (index >= _medicines.length) return;

    setState(() {
      _medicines[index] = result;
    });

    await _persist();
  }

  Future<void> _deleteMedicine(MedicineEntry medicine) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: AppText(
            'Remove medicine?',
            style: TextStyle(
              color: AppColors.ink,
              fontWeight: FontWeight.w800,
            ),
          ),
          content: AppText(
            'Remove ${medicine.name} from your medicine list?',
            style: TextStyle(
              color: AppColors.muted,
              height: 1.5,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: AppText(
                'Cancel',
                style: TextStyle(color: AppColors.muted),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const AppText(
                'Remove',
                style: TextStyle(
                  color: AppColors.danger,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (confirm != true || !mounted) return;

    setState(() {
      _medicines.remove(medicine);
    });

    await _persist();

    if (!mounted) return;

    _showMessage('${medicine.name} removed.');
  }

  // ---------------------------------------------------------
  // DOSE TRACKING
  // ---------------------------------------------------------

  Future<void> _markSlotTaken(
    MedicineEntry medicine,
    int index,
  ) async {
    if (index < 0 || index >= medicine.times.length) return;

    if (medicine.takenSlots.contains(index)) return;

    await _store.markMedicineDoseTaken(
      medicineId: medicine.id,
      slotIndex: index,
    );

    if (!mounted) return;

    _showMessage('${medicine.name} marked as taken.');
  }

  Future<void> _undoTaken(
    MedicineEntry medicine,
    int index,
  ) async {
    if (index < 0 || index >= medicine.times.length) return;

    final time = medicine.times[index].format(context);

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: AppText(
            'Undo taken status?',
            style: TextStyle(
              color: AppColors.ink,
              fontWeight: FontWeight.w800,
            ),
          ),
          content: AppText(
            'Mark the $time dose of ${medicine.name} as not taken?',
            style: TextStyle(
              color: AppColors.muted,
              height: 1.5,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: AppText(
                'Keep taken',
                style: TextStyle(color: AppColors.muted),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const AppText('Yes, undo'),
            ),
          ],
        );
      },
    );

    if (confirm != true || !mounted) return;

    await _store.undoMedicineDose(medicineId: medicine.id, slotIndex: index);
  }

  // ---------------------------------------------------------
  // HELPERS
  // ---------------------------------------------------------

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: AppText(message),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
          margin: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      );
  }

  void _clearSearch() {
    setState(() {
      _searchController.clear();
      _filter = 'All';
    });
  }

  // ---------------------------------------------------------
  // MAIN BUILD
  // ---------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final filteredMedicines = _filteredMedicines;

    final totalDoses = _totalDoses;
    final takenDoses = _takenDoses;

    final progress =
        totalDoses == 0 ? 0.0 : (takenDoses / totalDoses).clamp(0.0, 1.0);

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        child: CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            // HEADER
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
              sliver: SliverToBoxAdapter(
                child: _header(),
              ),
            ),

            // PROGRESS
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverToBoxAdapter(
                child: _progressCard(
                  progress,
                  takenDoses,
                  totalDoses,
                ),
              ),
            ),

            // SEARCH AND FILTERS
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 26, 20, 14),
              sliver: SliverToBoxAdapter(
                child: _searchAndFilters(),
              ),
            ),

            // MEDICINE LIST / EMPTY STATE
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                20,
                6,
                20,
                filteredMedicines.isEmpty ? 110 : 14,
              ),
              sliver: filteredMedicines.isEmpty
                  ? SliverToBoxAdapter(
                      child: _emptyState(),
                    )
                  : SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final medicine = filteredMedicines[index];

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: _medicineCard(medicine),
                          );
                        },
                        childCount: filteredMedicines.length,
                      ),
                    ),
            ),

            // BOTTOM ADD BUTTON
            if (_medicines.isNotEmpty && filteredMedicines.isNotEmpty)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 110),
                sliver: SliverToBoxAdapter(
                  child: _bottomAddButton(),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------
  // HEADER
  // ---------------------------------------------------------

  Widget _header() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText(
                'Your wellness',
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.3,
                ),
              ),
              const SizedBox(height: 5),
              AppText(
                'My Medicines',
                style: TextStyle(
                  color: AppColors.ink,
                  fontSize: 25,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.6,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(width: 12),

        // COMPACT ADD BUTTON
        FilledButton.icon(
          onPressed: _addMedicine,
          icon: const Icon(
            Icons.add_rounded,
            size: 19,
          ),
          label: const AppText('Add'),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.white,
            elevation: 0,
            minimumSize: const Size(0, 44),
            padding: const EdgeInsets.symmetric(
              horizontal: 15,
              vertical: 11,
            ),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            visualDensity: VisualDensity.standard,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            textStyle: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------
  // PROGRESS CARD
  // ---------------------------------------------------------

  Widget _progressCard(
    double progress,
    int takenDoses,
    int totalDoses,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppGradients.medicineHero,
        borderRadius: BorderRadius.circular(23),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.18),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            height: 72,
            width: 72,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox.expand(
                  child: CircularProgressIndicator(
                    value: progress,
                    strokeWidth: 7,
                    backgroundColor: AppColors.white.withValues(alpha: 0.18),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.champagne,
                    ),
                    strokeCap: StrokeCap.round,
                  ),
                ),
                AppText(
                  '${(progress * 100).round()}%',
                  style: const TextStyle(
                    color: AppColors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 17,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const AppText(
                  'Dose progress',
                  style: TextStyle(
                    color: AppColors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 6),
                AppText(
                  '$takenDoses of $totalDoses scheduled doses marked taken',
                  style: TextStyle(
                    color: AppColors.white.withValues(alpha: 0.85),
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 9),
                AppText(
                  '${_medicines.length} medicines added',
                  style: const TextStyle(
                    color: AppColors.champagne,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------
  // SEARCH AND FILTERS
  // ---------------------------------------------------------

  Widget _searchAndFilters() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 54,
          child: TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            textInputAction: TextInputAction.search,
            style: TextStyle(
              color: AppColors.ink,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
            decoration: InputDecoration(
              hintText: 'Search medicines...',
              hintStyle: TextStyle(
                color: AppColors.muted,
                fontSize: 13,
              ),
              prefixIcon: Icon(
                Icons.search_rounded,
                color: AppColors.muted,
                size: 21,
              ),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      onPressed: () {
                        setState(() {
                          _searchController.clear();
                        });
                      },
                      icon: Icon(
                        Icons.close_rounded,
                        color: AppColors.muted,
                        size: 19,
                      ),
                    )
                  : null,
              filled: true,
              fillColor: AppColors.surface,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: AppColors.line),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: AppColors.line),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(
                  color: AppColors.primary,
                  width: 1.4,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 13),
        Row(
          children: [
            _filterChip('All'),
            const SizedBox(width: 9),
            _filterChip('Low stock'),
          ],
        ),
      ],
    );
  }

  Widget _filterChip(String value) {
    final selected = _filter == value;

    return ChoiceChip(
      label: AppText(value),
      selected: selected,
      onSelected: (_) {
        setState(() {
          _filter = value;
        });
      },
      selectedColor: AppColors.blush,
      backgroundColor: AppColors.surface,
      side: BorderSide(
        color: selected ? AppColors.primary : AppColors.line,
      ),
      showCheckmark: false,
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 5,
      ),
      labelStyle: TextStyle(
        color: AppColors.ink,
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }

  // ---------------------------------------------------------
  // MEDICINE CARD
  // ---------------------------------------------------------

  Widget _medicineCard(MedicineEntry medicine) {
    final color = _typeColor(medicine.type);
    final icon = _typeIcon(medicine.type);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(21),
        border: Border.all(color: AppColors.line),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.035),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // MEDICINE INFORMATION AND ACTIONS
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                height: 48,
                width: 48,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: 24,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      medicine.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.ink,
                        fontSize: 15,
                        height: 1.3,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 5),
                    AppText(
                      '${medicine.dosage} • ${medicine.type}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 10),

              // EDIT BUTTON
              _actionIcon(
                icon: Icons.edit_rounded,
                color: AppColors.primary,
                tooltip: 'Edit medicine',
                onTap: () => _editMedicine(medicine),
              ),

              const SizedBox(width: 8),

              // DELETE BUTTON
              _actionIcon(
                icon: Icons.delete_outline_rounded,
                color: AppColors.toneffd66d91,
                tooltip: 'Delete medicine',
                onTap: () => _deleteMedicine(medicine),
              ),
            ],
          ),

          // DOSE SCHEDULE
          if (medicine.times.isNotEmpty) ...[
            const SizedBox(height: 17),
            Wrap(
              spacing: 9,
              runSpacing: 9,
              children: List.generate(
                medicine.times.length,
                (index) {
                  final isTaken = medicine.takenSlots.contains(index);

                  return _doseChip(
                    medicine: medicine,
                    index: index,
                    isTaken: isTaken,
                  );
                },
              ),
            ),
          ] else ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 15,
                  color: AppColors.muted,
                ),
                const SizedBox(width: 7),
                AppText(
                  'As needed • No fixed reminders',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // ---------------------------------------------------------
  // EDIT / DELETE BUTTONS
  // ---------------------------------------------------------

  Widget _actionIcon({
    required IconData icon,
    required Color color,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return IconButton(
      onPressed: onTap,
      tooltip: tooltip,
      icon: Icon(
        icon,
        size: 18,
        color: color,
      ),
      style: IconButton.styleFrom(
        fixedSize: const Size(40, 40),
        padding: EdgeInsets.zero,
        backgroundColor: color.withValues(alpha: 0.09),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  // ---------------------------------------------------------
  // DOSE CHIP
  // ---------------------------------------------------------

  Widget _doseChip({
    required MedicineEntry medicine,
    required int index,
    required bool isTaken,
  }) {
    final chipColor = isTaken ? AppColors.sageLight : AppColors.blush;
    final borderColor = isTaken ? AppColors.sage : AppColors.rose;
    final iconColor = isTaken ? AppColors.primaryDeep : AppColors.primary;

    return Material(
      color: chipColor,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: () {
          if (isTaken) {
            _undoTaken(medicine, index);
          } else {
            _markSlotTaken(medicine, index);
          }
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          constraints: const BoxConstraints(minHeight: 40),
          padding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 9,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isTaken ? Icons.check_circle_rounded : Icons.schedule_rounded,
                size: 14,
                color: iconColor,
              ),
              const SizedBox(width: 7),
              AppText(
                medicine.times[index].format(context),
                style: TextStyle(
                  color: AppColors.ink,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 7),
              AppText(
                isTaken ? 'Taken' : 'Mark taken',
                style: TextStyle(
                  color: iconColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------
  // BOTTOM ADD BUTTON
  // ---------------------------------------------------------

  Widget _bottomAddButton() {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: OutlinedButton.icon(
        onPressed: _addMedicine,
        icon: const Icon(
          Icons.add_rounded,
          size: 19,
        ),
        label: const AppText('Add another medicine'),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          side: BorderSide(
            color: AppColors.primary.withValues(alpha: 0.4),
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          textStyle: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------
  // EMPTY STATE
  // ---------------------------------------------------------

  Widget _emptyState() {
    final hasNoMedicines = _medicines.isEmpty;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 24,
        vertical: 32,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        children: [
          Container(
            height: 72,
            width: 72,
            decoration: BoxDecoration(
              color: AppColors.blush.withValues(alpha: 0.45),
              shape: BoxShape.circle,
            ),
            child: Icon(
              hasNoMedicines
                  ? Icons.medication_outlined
                  : Icons.search_off_rounded,
              color: AppColors.rose,
              size: 36,
            ),
          ),
          const SizedBox(height: 16),
          AppText(
            hasNoMedicines
                ? 'Your medicine list is empty'
                : 'No medicines found',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.ink,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          AppText(
            hasNoMedicines
                ? 'Add your first medicine to start managing your daily reminders.'
                : 'Try another search or change your filter.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 12,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 19),
          if (hasNoMedicines)
            FilledButton.icon(
              onPressed: _addMedicine,
              icon: const Icon(
                Icons.add_rounded,
                size: 18,
              ),
              label: const AppText('Add your first medicine'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 13,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
            )
          else
            TextButton.icon(
              onPressed: _clearSearch,
              icon: const Icon(
                Icons.refresh_rounded,
                size: 17,
              ),
              label: const AppText('Clear filters'),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primary,
              ),
            ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------
  // MEDICINE TYPE STYLING
  // ---------------------------------------------------------

  Color _typeColor(String type) {
    switch (type) {
      case 'Tablet':
        return AppColors.medicineAccent;
      case 'Capsule':
        return AppColors.blue;
      case 'Syrup':
        return AppColors.teal;
      case 'Drops':
        return AppColors.cyan;
      case 'Injection':
        return AppColors.rose;
      default:
        return AppColors.lavenderMuted;
    }
  }

  IconData _typeIcon(String type) {
    switch (type) {
      case 'Tablet':
        return Icons.medication_rounded;
      case 'Capsule':
        return Icons.vaccines_rounded;
      case 'Syrup':
        return Icons.local_drink_rounded;
      case 'Drops':
        return Icons.water_drop_rounded;
      case 'Injection':
        return Icons.colorize_rounded;
      default:
        return Icons.medical_services_rounded;
    }
  }
}
