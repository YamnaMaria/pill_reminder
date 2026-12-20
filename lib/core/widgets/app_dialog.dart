import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../theme/index.dart';
import 'app_button.dart';
import 'app_text.dart';

/// Shared dialog launcher and confirmation dialog matching app visual styling.
abstract final class AppDialog {
  static Future<T?> show<T>(
    BuildContext context, {
    required WidgetBuilder builder,
    bool barrierDismissible = true,
  }) =>
      showDialog<T>(
        context: context,
        builder: builder,
        barrierDismissible: barrierDismissible,
      );

  static Future<bool> confirm(
    BuildContext context, {
    required String title,
    required String message,
    String cancel = AppStrings.cancel,
    String confirm = 'Confirm',
    bool destructive = false,
    bool useFilledConfirm = true,
  }) async =>
      (await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.large),
          ),
          title: AppText.title.ink(title, weight: FontWeight.w800),
          content: AppText.body.muted(message, height: 1.5),
          actions: [
            AppButton.secondary(
              cancel,
              foregroundColor: AppColors.muted,
              onPressed: () => Navigator.pop(dialogContext, false),
            ),
            if (destructive && !useFilledConfirm)
              AppButton.danger(
                confirm,
                onPressed: () => Navigator.pop(dialogContext, true),
              )
            else
              AppButton.primary(
                confirm,
                expand: false,
                height: 40,
                radius: 12,
                backgroundColor:
                    destructive ? AppColors.danger : AppColors.primary,
                onPressed: () => Navigator.pop(dialogContext, true),
              ),
          ],
        ),
      )) ??
      false;
}
