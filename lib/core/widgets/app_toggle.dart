import 'package:flutter/material.dart';

class AppToggle extends StatelessWidget {
  const AppToggle(
      {super.key,
      required this.value,
      required this.onChanged,
      this.activeColor});
  final bool value;
  final ValueChanged<bool>? onChanged;
  final Color? activeColor;
  @override
  Widget build(BuildContext context) =>
      Switch(value: value, onChanged: onChanged, activeTrackColor: activeColor);
}
