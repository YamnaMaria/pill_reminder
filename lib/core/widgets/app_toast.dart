import 'package:flutter/material.dart';

import '../theme/index.dart';
import 'app_text.dart';

/// Shared floating snack-bar feedback helper.
abstract final class AppToast {
  static void show(
    BuildContext context,
    String message, {
    Duration duration = const Duration(seconds: 2),
  }) =>
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: AppText(message),
            behavior: SnackBarBehavior.floating,
            duration: duration,
            margin: const EdgeInsets.all(AppSpacing.lg),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.medium),
            ),
          ),
        );

  static void success(BuildContext context, String message) =>
      show(context, message);
  static void error(BuildContext context, String message) =>
      show(context, message);
  static void info(BuildContext context, String message) =>
      show(context, message);
}
