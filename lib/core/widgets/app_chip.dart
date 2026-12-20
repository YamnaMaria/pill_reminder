import 'package:flutter/material.dart';

import '../theme/index.dart';
import 'app_text.dart';

/// Shared selectable pill chip used by water serving, frequency, and filters.
class AppChip extends StatelessWidget {
  const AppChip({
    super.key,
    required this.label,
    this.selected = false,
    this.onSelected,
    this.icon,
    this.selectedColor = AppColors.blush,
    this.backgroundColor = AppColors.surface,
    this.selectedBorderColor = AppColors.primary,
    this.borderColor = AppColors.line,
    this.selectedTextColor = AppColors.ink,
    this.textColor = AppColors.ink,
    this.fontSize = 12,
    this.selectedWeight = FontWeight.w800,
    this.unselectedWeight = FontWeight.w600,
    this.radius = 12,
    this.padding = const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    this.showCheckmark = false,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool>? onSelected;
  final Widget? icon;
  final Color selectedColor;
  final Color backgroundColor;
  final Color selectedBorderColor;
  final Color borderColor;
  final Color selectedTextColor;
  final Color textColor;
  final double fontSize;
  final FontWeight selectedWeight;
  final FontWeight unselectedWeight;
  final double radius;
  final EdgeInsetsGeometry padding;
  final bool showCheckmark;

  @override
  Widget build(BuildContext context) => ChoiceChip(
        label: AppText(label),
        selected: selected,
        onSelected: onSelected,
        avatar: icon,
        showCheckmark: showCheckmark,
        selectedColor: selectedColor,
        backgroundColor: backgroundColor,
        padding: padding,
        side: BorderSide(color: selected ? selectedBorderColor : borderColor),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius)),
        labelStyle: TextStyle(
          color: selected ? selectedTextColor : textColor,
          fontSize: fontSize,
          fontWeight: selected ? selectedWeight : unselectedWeight,
        ),
      );
}
