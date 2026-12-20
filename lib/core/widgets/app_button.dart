import 'package:flutter/material.dart';
import '../../core/theme/index.dart';

import 'app_text.dart';

class AppButton extends StatelessWidget {
  const AppButton({
    required this.label,
    required this.onPressed,
    super.key,
    this.icon,
    this.isLoading = false,
    this.expand = true,
    this.backgroundColor = AppColors.primary,
    this.foregroundColor = AppColors.white,
  });

  factory AppButton.primary(
          {Key? key,
          required String label,
          required VoidCallback? onPressed,
          IconData? icon,
          bool isLoading = false}) =>
      AppButton(
          key: key,
          label: label,
          onPressed: onPressed,
          icon: icon,
          isLoading: isLoading);
  factory AppButton.secondary(
          {Key? key,
          required String label,
          required VoidCallback? onPressed,
          IconData? icon,
          bool isLoading = false}) =>
      AppButton(
          key: key,
          label: label,
          onPressed: onPressed,
          icon: icon,
          isLoading: isLoading,
          backgroundColor: AppColors.surface,
          foregroundColor: AppColors.primary);
  factory AppButton.icon(
          {Key? key,
          required String label,
          required VoidCallback? onPressed,
          required IconData icon,
          bool isLoading = false}) =>
      AppButton(
          key: key,
          label: label,
          onPressed: onPressed,
          icon: icon,
          isLoading: isLoading,
          expand: false);

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final bool expand;
  final Color backgroundColor;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    final button = FilledButton(
      onPressed: isLoading ? null : onPressed,
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, AppDimensions.buttonHeight),
        backgroundColor: backgroundColor,
        foregroundColor: foregroundColor,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.medium)),
        elevation: 0,
      ),
      child: isLoading
          ? SizedBox(
              width: 19,
              height: 19,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: foregroundColor))
          : Row(
              mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 19),
                  const SizedBox(width: AppSpacing.sm)
                ],
                AppText(label, style: AppTypography.button),
              ],
            ),
    );
    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}
