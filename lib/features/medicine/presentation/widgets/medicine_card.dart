import 'package:flutter/material.dart';
import 'package:pill_reminder/core/theme/index.dart';
import 'package:pill_reminder/core/widgets/index.dart';

import '../../domain/models/dose_status.dart';
import '../../domain/models/medicine_entry.dart';

class MedicineCard extends StatelessWidget {
  const MedicineCard({
    super.key,
    required this.medicine,
    required this.onEdit,
    required this.onDelete,
    required this.onToggleSlot,
  });

  final MedicineEntry medicine;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final void Function(int slotIndex, bool isTaken) onToggleSlot;

  @override
  Widget build(BuildContext context) {
    final spec = medicine.typeSpec;
    final now = DateTime.now();
    final takenSlots = medicine.takenSlots.toSet();
    final skippedSlots = medicine.skippedSlots.toSet();

    return AppCard.soft(
      padding: const EdgeInsets.all(14),
      radius: 22,
      shadow: [
        BoxShadow(
          color: AppColors.ink.withValues(alpha: 0.04),
          blurRadius: 16,
          offset: const Offset(0, 6),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      spec.color.withValues(alpha: 0.18),
                      spec.color.withValues(alpha: 0.07),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(spec.icon, size: 23, color: spec.color),
              ),
              const AppGap.horizontal(12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText.subtitle.ink(
                      medicine.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      size: 15,
                      height: 1.25,
                      weight: FontWeight.w800,
                    ),
                    const AppGap.vertical(4),
                    AppText.label.muted.semiBold(
                      '${medicine.dosage} · ${medicine.type} · ${medicine.frequency}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const AppGap.horizontal(8),
              AppButton.icon(
                Icons.edit_rounded,
                color: AppColors.primary,
                backgroundColor: AppColors.primary.withValues(alpha: 0.08),
                tooltip: 'Edit medicine',
                onPressed: onEdit,
              ),
              const AppGap.horizontal(6),
              AppButton.icon(
                Icons.delete_outline_rounded,
                color: AppColors.danger,
                backgroundColor: AppColors.dangerTint,
                tooltip: 'Delete medicine',
                onPressed: onDelete,
              ),
            ],
          ),
          if (medicine.times.isNotEmpty) ...[
            const AppGap.vertical(14),
            const AppDivider(height: 1),
            const AppGap.vertical(14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: List.generate(medicine.times.length, (index) {
                final isTaken = takenSlots.contains(index);
                final isSkipped = skippedSlots.contains(index);
                final status = evaluateDoseStatus(
                  medicine.times[index],
                  isTaken: isTaken,
                  isSkipped: isSkipped,
                  now: now,
                );
                return _DoseChip(
                  timeLabel: medicine.times[index].format(context),
                  status: status,
                  onTap: () => onToggleSlot(index, isTaken),
                );
              }),
            ),
          ] else ...[
            const AppGap.vertical(12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.canvas,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    size: 15,
                    color: AppColors.muted,
                  ),
                  const AppGap.horizontal(7),
                  AppText.label.muted
                      .semiBold('As needed · No fixed reminders'),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DoseChip extends StatelessWidget {
  const _DoseChip({
    required this.timeLabel,
    required this.status,
    required this.onTap,
  });

  final String timeLabel;
  final DoseStatus status;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (bgColor, borderColor, accentColor, icon, statusLabel) =
        switch (status) {
      DoseStatus.taken => (
          AppColors.sageLight,
          AppColors.sage,
          AppColors.success,
          Icons.check_circle_rounded,
          'Taken',
        ),
      DoseStatus.missed => (
          AppColors.dangerTint,
          AppColors.danger.withValues(alpha: 0.45),
          AppColors.danger,
          Icons.error_outline_rounded,
          'Missed',
        ),
      DoseStatus.due => (
          AppColors.blush,
          AppColors.primary.withValues(alpha: 0.45),
          AppColors.primary,
          Icons.notifications_active_rounded,
          'Due now',
        ),
      DoseStatus.skipped => (
          AppColors.canvas,
          AppColors.line,
          AppColors.muted,
          Icons.skip_next_rounded,
          'Skipped',
        ),
      DoseStatus.upcoming => (
          AppColors.canvas,
          AppColors.line,
          AppColors.mauve,
          Icons.schedule_rounded,
          'Upcoming',
        ),
    };

    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: Container(
          constraints: const BoxConstraints(minHeight: 38),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: accentColor),
              const AppGap.horizontal(6),
              AppText.label.ink.bold(timeLabel),
              const AppGap.horizontal(6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: AppText.label.w700(
                  statusLabel,
                  color: accentColor,
                  size: 10,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
