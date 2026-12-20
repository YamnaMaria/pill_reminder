import 'package:flutter/material.dart';
import '../../core/theme/index.dart';

class AppProgressBar extends StatelessWidget {
  const AppProgressBar({
    required this.value,
    super.key,
    this.height = 8,
    this.trackColor = AppColors.line,
    this.gradient = AppGradients.medicine,
    this.borderRadius = AppRadius.pill,
  });

  final double value;
  final double height;
  final Color trackColor;
  final Gradient gradient;
  final double borderRadius;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: SizedBox(
          height: height,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(color: trackColor),
              Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: value.clamp(0.0, 1.0).toDouble(),
                  heightFactor: 1,
                  child: DecoratedBox(
                      decoration: BoxDecoration(gradient: gradient)),
                ),
              ),
            ],
          ),
        ),
      );
}
