import 'package:flutter/material.dart';

import '../theme/index.dart';
import 'app_text.dart';

enum _ButtonKind { primary, secondary, outline, danger, icon }

/// Centralized button component supporting primary, secondary, outline,
/// danger, and compact icon actions with consistent sizing and loading state.
class AppButton extends StatelessWidget {
  const AppButton._({
    super.key,
    required _ButtonKind kind,
    this.label,
    this.iconData,
    required this.onPressed,
    this.isLoading = false,
    this.expand = true,
    this.gradient,
    this.backgroundColor,
    this.foregroundColor,
    this.borderColor,
    this.height,
    this.radius,
    this.padding,
    this.fontSize,
    this.iconSize,
    this.tooltip,
    this.boxSize,
  }) : _kind = kind;

  factory AppButton.primary(
    String label, {
    Key? key,
    required VoidCallback? onPressed,
    IconData? icon,
    bool isLoading = false,
    bool expand = true,
    Gradient? gradient,
    Color? backgroundColor,
    Color? foregroundColor,
    double? height,
    double radius = AppRadius.medium,
    EdgeInsetsGeometry? padding,
    double fontSize = 13,
    double iconSize = 19,
  }) =>
      AppButton._(
        key: key,
        kind: _ButtonKind.primary,
        label: label,
        iconData: icon,
        onPressed: onPressed,
        isLoading: isLoading,
        expand: expand,
        gradient: gradient,
        backgroundColor: backgroundColor ?? AppColors.primary,
        foregroundColor: foregroundColor ?? AppColors.white,
        height: height ?? AppDimensions.buttonHeight,
        radius: radius,
        padding: padding,
        fontSize: fontSize,
        iconSize: iconSize,
      );

  factory AppButton.secondary(
    String label, {
    Key? key,
    required VoidCallback? onPressed,
    IconData? icon,
    bool isLoading = false,
    bool expand = false,
    Color foregroundColor = AppColors.primary,
    double? fontSize,
    double iconSize = 17,
    EdgeInsetsGeometry? padding,
  }) =>
      AppButton._(
        key: key,
        kind: _ButtonKind.secondary,
        label: label,
        iconData: icon,
        onPressed: onPressed,
        isLoading: isLoading,
        expand: expand,
        foregroundColor: foregroundColor,
        fontSize: fontSize,
        iconSize: iconSize,
        padding: padding,
      );

  factory AppButton.outline(
    String label, {
    Key? key,
    required VoidCallback? onPressed,
    IconData? icon,
    bool isLoading = false,
    bool expand = true,
    Color foregroundColor = AppColors.primary,
    Color? borderColor,
    double height = 50,
    double radius = 15,
    EdgeInsetsGeometry? padding,
    double fontSize = 12,
  }) =>
      AppButton._(
        key: key,
        kind: _ButtonKind.outline,
        label: label,
        iconData: icon,
        onPressed: onPressed,
        isLoading: isLoading,
        expand: expand,
        foregroundColor: foregroundColor,
        borderColor: borderColor ?? foregroundColor.withValues(alpha: 0.4),
        height: height,
        radius: radius,
        padding:
            padding ?? const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        fontSize: fontSize,
      );

  factory AppButton.danger(
    String label, {
    Key? key,
    required VoidCallback? onPressed,
    IconData? icon,
    bool isLoading = false,
    bool expand = false,
    bool filled = false,
  }) =>
      AppButton._(
        key: key,
        kind: _ButtonKind.danger,
        label: label,
        iconData: icon,
        onPressed: onPressed,
        isLoading: isLoading,
        expand: expand,
        backgroundColor: filled ? AppColors.danger : null,
        foregroundColor: filled ? AppColors.white : AppColors.danger,
      );

  factory AppButton.icon(
    IconData icon, {
    Key? key,
    required VoidCallback? onPressed,
    Color color = AppColors.ink,
    Color? backgroundColor,
    String? tooltip,
    double size = 18,
    double boxSize = 40,
    double radius = 12,
  }) =>
      AppButton._(
        key: key,
        kind: _ButtonKind.icon,
        iconData: icon,
        onPressed: onPressed,
        foregroundColor: color,
        backgroundColor: backgroundColor,
        tooltip: tooltip,
        iconSize: size,
        boxSize: boxSize,
        radius: radius,
        expand: false,
      );

  final _ButtonKind _kind;
  final String? label;
  final IconData? iconData;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool expand;
  final Gradient? gradient;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final Color? borderColor;
  final double? height;
  final double? radius;
  final EdgeInsetsGeometry? padding;
  final double? fontSize;
  final double? iconSize;
  final String? tooltip;
  final double? boxSize;

  @override
  Widget build(BuildContext context) {
    final effectiveTap = isLoading ? null : onPressed;

    if (_kind == _ButtonKind.icon) {
      return IconButton(
        onPressed: effectiveTap,
        tooltip: tooltip,
        icon: Icon(iconData, size: iconSize ?? 18, color: foregroundColor),
        style: IconButton.styleFrom(
          fixedSize: Size(boxSize ?? 40, boxSize ?? 40),
          padding: EdgeInsets.zero,
          backgroundColor: backgroundColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radius ?? 12),
          ),
        ),
      );
    }

    final fg = foregroundColor ?? AppColors.white;
    final r = radius ?? AppRadius.medium;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(r),
    );
    final content = isLoading
        ? SizedBox(
            width: 19,
            height: 19,
            child: CircularProgressIndicator(strokeWidth: 2, color: fg),
          )
        : Row(
            mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (iconData != null) ...[
                Icon(iconData, size: iconSize ?? 18),
                const SizedBox(width: AppSpacing.sm),
              ],
              AppText.button(
                label ?? '',
                size: fontSize,
                color: _kind == _ButtonKind.secondary ||
                        (_kind == _ButtonKind.danger && backgroundColor == null)
                    ? fg
                    : null,
              ),
            ],
          );

    Widget button;
    switch (_kind) {
      case _ButtonKind.primary:
        final inner = FilledButton(
          onPressed: effectiveTap,
          style: FilledButton.styleFrom(
            backgroundColor: gradient != null
                ? AppColors.transparent
                : (backgroundColor ?? AppColors.primary),
            foregroundColor: fg,
            shadowColor: gradient != null ? AppColors.transparent : null,
            elevation: 0,
            minimumSize: Size(0, height ?? AppDimensions.buttonHeight),
            padding: padding,
            tapTargetSize: expand ? null : MaterialTapTargetSize.shrinkWrap,
            shape: shape,
          ),
          child: content,
        );
        button = gradient != null
            ? DecoratedBox(
                decoration: BoxDecoration(
                  gradient: gradient,
                  borderRadius: BorderRadius.circular(r),
                ),
                child: inner,
              )
            : inner;
      case _ButtonKind.secondary:
        button = TextButton(
          onPressed: effectiveTap,
          style: TextButton.styleFrom(
            foregroundColor: fg,
            padding: padding,
            shape: shape,
          ),
          child: content,
        );
      case _ButtonKind.outline:
        button = OutlinedButton(
          onPressed: effectiveTap,
          style: OutlinedButton.styleFrom(
            foregroundColor: fg,
            side: BorderSide(color: borderColor ?? AppColors.line),
            minimumSize: Size(0, height ?? 50),
            padding: padding,
            shape: shape,
          ),
          child: content,
        );
      case _ButtonKind.danger:
        button = backgroundColor != null
            ? FilledButton(
                onPressed: effectiveTap,
                style: FilledButton.styleFrom(
                  backgroundColor: backgroundColor,
                  foregroundColor: fg,
                  elevation: 0,
                  shape: shape,
                ),
                child: content,
              )
            : TextButton(
                onPressed: effectiveTap,
                style: TextButton.styleFrom(foregroundColor: fg),
                child: content,
              );
      case _ButtonKind.icon:
        button = const SizedBox.shrink();
    }

    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}
