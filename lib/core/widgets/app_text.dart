import 'package:flutter/material.dart';
import '../theme/index.dart';

/// The application's single text-rendering entry point.
///
/// It intentionally mirrors Flutter's Text API so existing typography can be
/// migrated without changing layout, wrapping, semantics, or text scaling.
class AppText extends StatelessWidget {
  const AppText(
    this.data, {
    super.key,
    this.style,
    this.strutStyle,
    this.textAlign,
    this.textDirection,
    this.locale,
    this.softWrap,
    this.overflow,
    this.textScaleFactor,
    this.textScaler,
    this.maxLines,
    this.semanticsLabel,
    this.textWidthBasis,
    this.textHeightBehavior,
    this.selectionColor,
    this.color,
    this.size,
    this.weight,
  });

  final String data;
  final TextStyle? style;
  final StrutStyle? strutStyle;
  final TextAlign? textAlign;
  final TextDirection? textDirection;
  final Locale? locale;
  final bool? softWrap;
  final TextOverflow? overflow;
  @Deprecated('Use textScaler instead.')
  final double? textScaleFactor;
  final TextScaler? textScaler;
  final int? maxLines;
  final String? semanticsLabel;
  final TextWidthBasis? textWidthBasis;
  final TextHeightBehavior? textHeightBehavior;
  final Color? selectionColor;
  final Color? color;
  final double? size;
  final FontWeight? weight;

  factory AppText.h1(String value, {Key? key, Color? color}) =>
      AppText(value, key: key, style: AppTypography.headline, color: color);
  factory AppText.title(String value, {Key? key, Color? color}) =>
      AppText(value, key: key, style: AppTypography.title, color: color);
  factory AppText.heading(String value, {Key? key, Color? color}) =>
      AppText(value, key: key, style: AppTypography.headline, color: color);
  factory AppText.body(String value, {Key? key, Color? color}) =>
      AppText(value, key: key, style: AppTypography.body, color: color);
  factory AppText.caption(String value, {Key? key, Color? color}) =>
      AppText(value, key: key, style: AppTypography.caption, color: color);

  @override
  Widget build(BuildContext context) => Text(
        data,
        style: style == null && color == null && size == null && weight == null
            ? null
            : (style ?? const TextStyle()).copyWith(
                color: color,
                fontSize: size,
                fontWeight: weight,
              ),
        strutStyle: strutStyle,
        textAlign: textAlign,
        textDirection: textDirection,
        locale: locale,
        softWrap: softWrap,
        overflow: overflow,
        textScaleFactor: textScaleFactor,
        textScaler: textScaler,
        maxLines: maxLines,
        semanticsLabel: semanticsLabel,
        textWidthBasis: textWidthBasis,
        textHeightBehavior: textHeightBehavior,
        selectionColor: selectionColor,
      );
}
