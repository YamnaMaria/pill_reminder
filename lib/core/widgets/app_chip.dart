import 'package:flutter/material.dart';

import 'app_text.dart';

class AppChip extends StatelessWidget {
  const AppChip(
      {super.key,
      required this.label,
      this.selected = false,
      this.onSelected,
      this.icon});
  final String label;
  final bool selected;
  final ValueChanged<bool>? onSelected;
  final Widget? icon;
  @override
  Widget build(BuildContext context) => ChoiceChip(
      label: AppText(label),
      selected: selected,
      onSelected: onSelected,
      avatar: icon);
}
