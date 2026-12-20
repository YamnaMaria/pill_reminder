import 'package:flutter/material.dart';

class AppProgress extends StatelessWidget {
  const AppProgress.linear(
      {super.key,
      required this.value,
      this.color,
      this.backgroundColor,
      this.height = 6,
      this.borderRadius = 99});
  final double value;
  final Color? color;
  final Color? backgroundColor;
  final double height;
  final double borderRadius;
  @override
  Widget build(BuildContext context) => ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: SizedBox(
          height: height,
          child: LinearProgressIndicator(
              value: value.clamp(0, 1),
              color: color,
              backgroundColor: backgroundColor)));
}
