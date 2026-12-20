import 'package:flutter/material.dart';
import '../../core/theme/index.dart';

class AppDivider extends StatelessWidget {
  const AppDivider(
      {super.key,
      this.color = AppColors.line,
      this.height = 1,
      this.indent = 0,
      this.endIndent = 0});
  final Color color;
  final double height;
  final double indent;
  final double endIndent;

  @override
  Widget build(BuildContext context) => Divider(
      height: height,
      thickness: height,
      color: color,
      indent: indent,
      endIndent: endIndent);
}
