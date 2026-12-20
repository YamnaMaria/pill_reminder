import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/index.dart';
import 'app_gap.dart';
import 'app_text.dart';

/// Centralized text input with shared border, fill, error, and label styling.
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    this.label,
    this.helper,
    this.hint,
    this.controller,
    this.initialValue,
    this.focusNode,
    this.prefixIcon,
    this.suffixIcon,
    this.suffixText,
    this.helperText,
    this.validator,
    this.onChanged,
    this.onFieldSubmitted,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.inputFormatters,
    this.obscureText = false,
    this.autofocus = false,
    this.maxLines = 1,
    this.enabled,
    this.autofillHints,
    this.fillColor = AppColors.surface,
    this.radius = 16,
    this.contentPadding = const EdgeInsets.symmetric(
      horizontal: 16,
      vertical: 17,
    ),
    this.style,
    this.hintStyle,
    this.labelSpacing = 8,
  });

  factory AppTextField.search({
    Key? key,
    TextEditingController? controller,
    FocusNode? focusNode,
    String hint = 'Search...',
    ValueChanged<String>? onChanged,
    VoidCallback? onClear,
    ValueChanged<String>? onFieldSubmitted,
  }) =>
      AppTextField(
        key: key,
        controller: controller,
        focusNode: focusNode,
        hint: hint,
        prefixIcon: Icons.search_rounded,
        onChanged: onChanged,
        onFieldSubmitted: onFieldSubmitted,
        textInputAction: TextInputAction.search,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        style: const TextStyle(
          color: AppColors.ink,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        hintStyle: const TextStyle(color: AppColors.muted, fontSize: 13),
        suffixIcon: controller != null && controller.text.isNotEmpty
            ? IconButton(
                onPressed: onClear,
                icon: const Icon(
                  Icons.close_rounded,
                  color: AppColors.muted,
                  size: 19,
                ),
              )
            : null,
      );

  factory AppTextField.email({
    Key? key,
    String? label,
    String? hint,
    TextEditingController? controller,
    FocusNode? focusNode,
    FormFieldValidator<String>? validator,
    ValueChanged<String>? onChanged,
    ValueChanged<String>? onFieldSubmitted,
  }) =>
      AppTextField(
        key: key,
        label: label,
        hint: hint,
        prefixIcon: Icons.email_outlined,
        controller: controller,
        focusNode: focusNode,
        keyboardType: TextInputType.emailAddress,
        textInputAction: TextInputAction.next,
        autofillHints: const [AutofillHints.email],
        validator: validator,
        onChanged: onChanged,
        onFieldSubmitted: onFieldSubmitted,
      );

  factory AppTextField.password({
    Key? key,
    String? label,
    String? hint,
    TextEditingController? controller,
    FocusNode? focusNode,
    FormFieldValidator<String>? validator,
    ValueChanged<String>? onChanged,
    ValueChanged<String>? onFieldSubmitted,
  }) =>
      AppTextField(
        key: key,
        label: label,
        hint: hint,
        prefixIcon: Icons.lock_outline_rounded,
        controller: controller,
        focusNode: focusNode,
        obscureText: true,
        autofillHints: const [AutofillHints.password],
        validator: validator,
        onChanged: onChanged,
        onFieldSubmitted: onFieldSubmitted,
      );

  factory AppTextField.number({
    Key? key,
    String? label,
    String? helper,
    String? hint,
    String? suffixText,
    String? helperText,
    IconData? prefixIcon,
    TextEditingController? controller,
    FocusNode? focusNode,
    FormFieldValidator<String>? validator,
    ValueChanged<String>? onChanged,
    ValueChanged<String>? onFieldSubmitted,
    TextInputAction? textInputAction,
    bool autofocus = false,
    bool decimal = false,
    Color fillColor = AppColors.surface,
    double radius = 16,
    EdgeInsetsGeometry contentPadding = const EdgeInsets.symmetric(
      horizontal: 16,
      vertical: 17,
    ),
    double labelSpacing = 8,
  }) =>
      AppTextField(
        key: key,
        label: label,
        helper: helper,
        hint: hint,
        suffixText: suffixText,
        helperText: helperText,
        prefixIcon: prefixIcon,
        controller: controller,
        focusNode: focusNode,
        keyboardType: TextInputType.numberWithOptions(
          decimal: decimal,
          signed: false,
        ),
        textInputAction: textInputAction,
        autofocus: autofocus,
        validator: validator,
        onChanged: onChanged,
        onFieldSubmitted: onFieldSubmitted,
        fillColor: fillColor,
        radius: radius,
        contentPadding: contentPadding,
        labelSpacing: labelSpacing,
      );

  factory AppTextField.multiline({
    Key? key,
    String? label,
    String? hint,
    TextEditingController? controller,
    FocusNode? focusNode,
    int maxLines = 4,
    FormFieldValidator<String>? validator,
    ValueChanged<String>? onChanged,
  }) =>
      AppTextField(
        key: key,
        label: label,
        hint: hint,
        controller: controller,
        focusNode: focusNode,
        maxLines: maxLines,
        keyboardType: TextInputType.multiline,
        validator: validator,
        onChanged: onChanged,
      );

  final String? label;
  final String? helper;
  final String? hint;
  final TextEditingController? controller;
  final String? initialValue;
  final FocusNode? focusNode;
  final IconData? prefixIcon;
  final Widget? suffixIcon;
  final String? suffixText;
  final String? helperText;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onFieldSubmitted;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final List<TextInputFormatter>? inputFormatters;
  final bool obscureText;
  final bool autofocus;
  final int? maxLines;
  final bool? enabled;
  final Iterable<String>? autofillHints;
  final Color fillColor;
  final double radius;
  final EdgeInsetsGeometry contentPadding;
  final TextStyle? style;
  final TextStyle? hintStyle;
  final double labelSpacing;

  OutlineInputBorder _border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(radius),
        borderSide: BorderSide(color: color, width: width),
      );

  @override
  Widget build(BuildContext context) {
    final field = TextFormField(
      controller: controller,
      initialValue: initialValue,
      focusNode: focusNode,
      validator: validator,
      onChanged: onChanged,
      onFieldSubmitted: onFieldSubmitted,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      textCapitalization: textCapitalization,
      inputFormatters: inputFormatters,
      obscureText: obscureText,
      autofocus: autofocus,
      maxLines: maxLines,
      enabled: enabled,
      autofillHints: autofillHints,
      style: style,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle:
            hintStyle ?? const TextStyle(color: AppColors.muted, fontSize: 13),
        suffixText: suffixText,
        helperText: helperText,
        prefixIcon: prefixIcon != null
            ? Icon(prefixIcon, color: AppColors.muted, size: 20)
            : null,
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: fillColor,
        contentPadding: contentPadding,
        border: _border(AppColors.line),
        enabledBorder: _border(AppColors.line),
        focusedBorder: _border(AppColors.primary, 1.5),
        errorBorder: _border(AppColors.danger),
        focusedErrorBorder: _border(AppColors.danger, 1.5),
      ),
    );

    if (label == null && helper == null) return field;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) AppText.body.ink.w700(label!, size: 13),
        if (helper != null) ...[
          const AppGap.vertical(5),
          AppText.helper(helper!, height: 1.4),
        ],
        AppGap.vertical(labelSpacing),
        field,
      ],
    );
  }
}
