import 'package:flutter/material.dart';

import '../theme/index.dart';

class AppDivider extends StatelessWidget {
  const AppDivider({
    super.key,
    this.color = AppColors.line,
    this.height = 1,
    this.thickness = 1,
    this.indent = 0,
    this.endIndent = 0,
  });

  /// Subtle indented divider used between settings tiles.
  const AppDivider.soft({super.key, this.indent = 51})
      : color = AppColors.line,
        height = 1,
        thickness = 0.7,
        endIndent = 0;

  final Color color;
  final double height;
  final double thickness;
  final double indent;
  final double endIndent;

  @override
  Widget build(BuildContext context) => Divider(
        height: height,
        thickness: thickness,
        color: color,
        indent: indent,
        endIndent: endIndent,
      );
}
