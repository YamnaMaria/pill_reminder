import 'package:flutter/material.dart';

/// Reusable TextFormField that leaves validation and form semantics to its caller.
class AppTextField extends StatelessWidget {
  const AppTextField(
      {super.key,
      this.controller,
      this.initialValue,
      this.focusNode,
      this.decoration,
      this.validator,
      this.onChanged,
      this.onFieldSubmitted,
      this.keyboardType,
      this.textInputAction,
      this.obscureText = false,
      this.maxLines = 1,
      this.enabled,
      this.autofillHints});
  final TextEditingController? controller;
  final String? initialValue;
  final FocusNode? focusNode;
  final InputDecoration? decoration;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onFieldSubmitted;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final bool obscureText;
  final int? maxLines;
  final bool? enabled;
  final Iterable<String>? autofillHints;
  @override
  Widget build(BuildContext context) => TextFormField(
      controller: controller,
      initialValue: initialValue,
      focusNode: focusNode,
      decoration: decoration,
      validator: validator,
      onChanged: onChanged,
      onFieldSubmitted: onFieldSubmitted,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      obscureText: obscureText,
      maxLines: maxLines,
      enabled: enabled,
      autofillHints: autofillHints);
}
