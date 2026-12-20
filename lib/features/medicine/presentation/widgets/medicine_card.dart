import 'package:flutter/material.dart';
import 'package:pill_reminder/core/theme/index.dart';
import 'package:pill_reminder/core/widgets/index.dart';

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

    return AppCard.soft(
      shadow: [
        BoxShadow(
          color: AppColors.ink.withValues(alpha: 0.035),
          blurRadius: 14,
          offset: const Offset(0, 5),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppIcon.box(
                spec.icon,
                boxSize: 48,
                size: 24,
                color: spec.color,
                background: spec.color.withValues(alpha: 0.13),
                radius: 15,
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
                      height: 1.3,
                      weight: FontWeight.w800,
                    ),
                    const AppGap.vertical(5),
                    AppText.label.muted.semiBold(
                      '${medicine.dosage} • ${medicine.type}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const AppGap.horizontal(10),
              AppButton.icon(
                Icons.edit_rounded,
                color: AppColors.primary,
                backgroundColor: AppColors.primary.withValues(alpha: 0.09),
                tooltip: 'Edit medicine',
                onPressed: onEdit,
              ),
              const AppGap.horizontal(8),
              AppButton.icon(
                Icons.delete_outline_rounded,
                color: AppColors.toneffd66d91,
                backgroundColor: AppColors.toneffd66d91.withValues(alpha: 0.09),
                tooltip: 'Delete medicine',
                onPressed: onDelete,
              ),
            ],
          ),
          if (medicine.times.isNotEmpty) ...[
            const AppGap.vertical(17),
            Wrap(
              spacing: 9,
              runSpacing: 9,
              children: List.generate(medicine.times.length, (index) {
                final isTaken = medicine.takenSlots.contains(index);
                return _DoseChip(
                  timeLabel: medicine.times[index].format(context),
                  isTaken: isTaken,
                  onTap: () => onToggleSlot(index, isTaken),
                );
              }),
            ),
          ] else ...[
            const AppGap.vertical(14),
            Row(
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  size: 15,
                  color: AppColors.muted,
                ),
                const AppGap.horizontal(7),
                AppText.label.muted.semiBold('As needed • No fixed reminders'),
              ],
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
    required this.isTaken,
    required this.onTap,
  });

  final String timeLabel;
  final bool isTaken;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bgColor = isTaken ? AppColors.sageLight : AppColors.blush;
    final borderColor = isTaken ? AppColors.sage : AppColors.rose;
    final accentColor = isTaken ? AppColors.primaryDeep : AppColors.primary;

    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          constraints: const BoxConstraints(minHeight: 40),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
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
                color: accentColor,
              ),
              const AppGap.horizontal(7),
              AppText.label.ink.bold(timeLabel),
              const AppGap.horizontal(7),
              AppText.label.w700(
                isTaken ? 'Taken' : 'Mark taken',
                color: accentColor,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
