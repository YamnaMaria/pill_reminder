import 'package:flutter/material.dart';

import '../theme/index.dart';

/// Immutable fluent builder powering `AppText.h1.bold.white('Hello')`.
class AppTextBuilder {
  const AppTextBuilder(this._style);

  final TextStyle _style;

  AppText call(
    String data, {
    Key? key,
    Color? color,
    double? size,
    FontWeight? weight,
    double? height,
    double? letterSpacing,
    TextAlign? textAlign,
    TextOverflow? overflow,
    int? maxLines,
    bool? softWrap,
    TextScaler? textScaler,
    String? semanticsLabel,
  }) =>
      AppText(
        data,
        key: key,
        style: _style,
        color: color,
        size: size,
        weight: weight,
        height: height,
        letterSpacing: letterSpacing,
        textAlign: textAlign,
        overflow: overflow,
        maxLines: maxLines,
        softWrap: softWrap,
        textScaler: textScaler,
        semanticsLabel: semanticsLabel,
      );

  // Weight modifiers
  AppTextBuilder get regular => weight(FontWeight.w400);
  AppTextBuilder get medium => weight(FontWeight.w500);
  AppTextBuilder get semiBold => weight(FontWeight.w600);
  AppTextBuilder get w700 => weight(FontWeight.w700);
  AppTextBuilder get bold => weight(FontWeight.w800);
  AppTextBuilder get heavy => weight(FontWeight.w900);

  // Color modifiers
  AppTextBuilder get black => color(AppColors.ink);
  AppTextBuilder get ink => color(AppColors.ink);
  AppTextBuilder get muted => color(AppColors.muted);
  AppTextBuilder get white => color(AppColors.white);
  AppTextBuilder get white60 => color(AppColors.white60);
  AppTextBuilder get white70 => color(AppColors.white70);
  AppTextBuilder get primary => color(AppColors.primary);
  AppTextBuilder get primaryDeep => color(AppColors.primaryDeep);
  AppTextBuilder get mauve => color(AppColors.mauve);
  AppTextBuilder get danger => color(AppColors.danger);
  AppTextBuilder get success => color(AppColors.success);
  AppTextBuilder get aqua => color(AppColors.aquaTint);
  AppTextBuilder get champagne => color(AppColors.champagne);
  AppTextBuilder get water => color(AppColors.water);
  AppTextBuilder get sageDark => color(AppColors.sageDark);
  AppTextBuilder get lavenderTint => color(AppColors.lavenderTint);

  // Fine-grained overrides
  AppTextBuilder color(Color value) =>
      AppTextBuilder(_style.copyWith(color: value));
  AppTextBuilder size(double value) =>
      AppTextBuilder(_style.copyWith(fontSize: value));
  AppTextBuilder weight(FontWeight value) =>
      AppTextBuilder(_style.copyWith(fontWeight: value));
  AppTextBuilder height(double value) =>
      AppTextBuilder(_style.copyWith(height: value));
  AppTextBuilder spacing(double value) =>
      AppTextBuilder(_style.copyWith(letterSpacing: value));
}

/// Centralized text widget with semantic fluent typography presets.
class AppText extends StatelessWidget {
  const AppText(
    this.data, {
    super.key,
    this.style,
    this.color,
    this.size,
    this.weight,
    this.height,
    this.letterSpacing,
    this.textAlign,
    this.overflow,
    this.maxLines,
    this.softWrap,
    this.textScaler,
    this.semanticsLabel,
  });

  // Fluent semantic presets
  static const display = AppTextBuilder(AppTypography.display);
  static const h1 = AppTextBuilder(AppTypography.headline);
  static const heading = AppTextBuilder(AppTypography.headline);
  static const title = AppTextBuilder(AppTypography.title);
  static const subtitle = AppTextBuilder(AppTypography.subtitle);
  static const cardTitle = AppTextBuilder(AppTypography.cardTitle);
  static const body = AppTextBuilder(AppTypography.body);
  static const bodySmall = AppTextBuilder(AppTypography.bodySmall);
  static const label = AppTextBuilder(AppTypography.label);
  static const helper = AppTextBuilder(AppTypography.helper);
  static const caption = AppTextBuilder(AppTypography.caption);
  static const sectionLabel = AppTextBuilder(AppTypography.sectionLabel);
  static const overline = AppTextBuilder(AppTypography.overline);
  static const button = AppTextBuilder(AppTypography.button);

  final String data;
  final TextStyle? style;
  final Color? color;
  final double? size;
  final FontWeight? weight;
  final double? height;
  final double? letterSpacing;
  final TextAlign? textAlign;
  final TextOverflow? overflow;
  final int? maxLines;
  final bool? softWrap;
  final TextScaler? textScaler;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final hasOverrides = color != null ||
        size != null ||
        weight != null ||
        height != null ||
        letterSpacing != null;
    final resolved = hasOverrides
        ? (style ?? const TextStyle()).copyWith(
            color: color,
            fontSize: size,
            fontWeight: weight,
            height: height,
            letterSpacing: letterSpacing,
          )
        : style;

    return Text(
      data,
      style: resolved,
      textAlign: textAlign,
      overflow: overflow,
      maxLines: maxLines,
      softWrap: softWrap,
      textScaler: textScaler,
      semanticsLabel: semanticsLabel,
    );
  }
}
