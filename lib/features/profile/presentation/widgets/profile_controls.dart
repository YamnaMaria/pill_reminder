import 'package:flutter/material.dart';
import 'package:pill_reminder/core/theme/index.dart';
import 'package:pill_reminder/core/widgets/index.dart';

class SettingsSection extends StatelessWidget {
  const SettingsSection({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppSectionHeader.labeled(title, subtitle: subtitle),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
            radius: 22,
            child: child,
          ),
        ],
      );
}

class TimePill extends StatelessWidget {
  const TimePill(this.value, {super.key});
  final String value;

  @override
  Widget build(BuildContext context) => AppBadge(
        label: value,
        color: AppColors.ink,
        backgroundColor: AppColors.lilac,
        radius: 12,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        fontSize: 11,
        fontWeight: FontWeight.w800,
      );
}

class ChoicePill extends StatelessWidget {
  const ChoicePill({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final String value;
  final List<String> options;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: AppColors.lilac,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: options.map((option) {
            final selected = option == value;
            return GestureDetector(
              onTap: () => onChanged(option),
              child: AnimatedContainer(
                duration: AppAnimations.quick,
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  color: selected ? AppColors.white : AppColors.transparent,
                  borderRadius: BorderRadius.circular(9),
                  boxShadow: selected
                      ? [
                          BoxShadow(
                            color: AppColors.ink.withValues(alpha: .07),
                            blurRadius: 5,
                          ),
                        ]
                      : null,
                ),
                child: AppText.caption.bold(
                  option,
                  color: selected ? AppColors.ink : AppColors.muted,
                ),
              ),
            );
          }).toList(),
        ),
      );
}

class CompactDropdown<T> extends StatelessWidget {
  const CompactDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.label,
    required this.onChanged,
  });

  final T value;
  final List<T> items;
  final String Function(T) label;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isDense: true,
          borderRadius: BorderRadius.circular(14),
          style: AppTypography.label.copyWith(
            color: AppColors.ink,
            fontWeight: FontWeight.w800,
          ),
          items: items
              .map(
                (item) =>
                    DropdownMenuItem<T>(value: item, child: Text(label(item))),
              )
              .toList(),
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      );
}
