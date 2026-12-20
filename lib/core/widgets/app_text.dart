import 'package:flutter/material.dart';
import '../../core/theme/index.dart';

class AppText extends StatelessWidget {
  const AppText(
    this.data, {
    super.key,
    this.style = AppTypography.body,
    this.color,
    this.size,
    this.weight,
    this.textAlign,
    this.maxLines,
    this.overflow,
  });

  final String data;
  final TextStyle style;
  final Color? color;
  final double? size;
  final FontWeight? weight;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  factory AppText.h1(String value, {Key? key, Color? color}) => AppText(value, key: key, style: AppTypography.headline, color: color);
  factory AppText.title(String value, {Key? key, Color? color}) => AppText(value, key: key, style: AppTypography.title, color: color);
  factory AppText.heading(String value, {Key? key, Color? color}) => AppText(value, key: key, style: AppTypography.headline, color: color);
  factory AppText.body(String value, {Key? key, Color? color}) => AppText(value, key: key, style: AppTypography.body, color: color);
  factory AppText.caption(String value, {Key? key, Color? color}) => AppText(value, key: key, style: AppTypography.caption, color: color);

  @override
  Widget build(BuildContext context) => Text(
        data,
        textAlign: textAlign,
        maxLines: maxLines,
        overflow: overflow,
        style: style.copyWith(color: color, fontSize: size, fontWeight: weight),
      );
}
