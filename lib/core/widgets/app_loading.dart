import 'package:flutter/material.dart';
import '../../core/theme/index.dart';

class AppLoading extends StatelessWidget {
  const AppLoading({super.key, this.size = 26, this.color = AppColors.primary});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Center(
        child: SizedBox(
            width: size,
            height: size,
            child: CircularProgressIndicator(strokeWidth: 2.4, color: color)),
      );
}
