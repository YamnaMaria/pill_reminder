import 'package:flutter/material.dart';
import 'package:pill_reminder/core/theme/index.dart';
import 'package:pill_reminder/core/widgets/index.dart';

import 'android_reliability_service.dart';
import 'notification_ids.dart';
import 'notification_service.dart';

/// Strict Permission Strategy helper:
/// - Explains why before OS popup
/// - Hard-gates activating/saving reminders when POST_NOTIFICATIONS is denied
/// - Handles 2-strike redirect to Android App Notification Settings
/// - Flags muted `pill_critical` channel or missing exact-alarm permission
class PermissionGate {
  PermissionGate._();

  /// Returns true if notifications are enabled (or user grants them now).
  /// Returns false if still denied, blocking reminder activation.
  static Future<bool> ensureNotificationAccess(
    BuildContext context, {
    String reason =
        'HydroDose needs notification permission to alert you on time for your medicines and hydration.',
  }) async {
    final reliability = AndroidReliabilityService.instance;
    var status = await reliability.getStatus();
    if (status.notificationsEnabled) {
      if (status.isPillCriticalChannelMuted && context.mounted) {
        await _showChannelMutedDialog(context);
      }
      return true;
    }
    if (!context.mounted) return false;

    final shouldAsk = await AppDialog.show<bool>(
      context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Row(
          children: [
            const Icon(
              Icons.notifications_active_rounded,
              color: AppColors.primary,
            ),
            const AppGap.horizontal(10),
            Expanded(child: AppText.title('Allow reminders')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppText.bodySmall(reason),
            const AppGap.md(),
            AppText.caption(
              status.permanentlyDenied
                  ? 'Notifications were blocked previously. Tap "Open Settings" to enable them so your reminders can fire.'
                  : 'You can still view BMI, history, and settings without it, but new reminders cannot be activated until allowed.',
            ),
          ],
        ),
        actions: [
          AppButton.secondary(
            'Not now',
            onPressed: () => Navigator.pop(dialogContext, false),
          ),
          AppButton.primary(
            status.permanentlyDenied ? 'Open Settings' : 'Allow',
            expand: false,
            height: 42,
            onPressed: () => Navigator.pop(dialogContext, true),
          ),
        ],
      ),
    );

    if (shouldAsk != true) return false;

    if (status.permanentlyDenied) {
      await reliability.openAppNotificationSettings();
      return false;
    }

    final granted = await reliability.requestPostNotifications();
    if (granted) {
      await NotificationService.instance.reconcile(force: true);
      return true;
    }

    status = await reliability.getStatus();
    if (status.notificationsEnabled) {
      await NotificationService.instance.reconcile(force: true);
      return true;
    }
    return false;
  }

  static Future<void> _showChannelMutedDialog(BuildContext context) async {
    final open = await AppDialog.confirm(
      context,
      title: 'Critical Pill Channel is Muted',
      message:
          'App notifications are allowed, but the "Critical Pill Alarms" channel is muted in Android settings. Unmute it so pill alarms can ring.',
      confirm: 'Open Channel Settings',
      cancel: 'Later',
    );
    if (open) {
      await AndroidReliabilityService.instance.openChannelSettings(
        NotificationIds.channelPillCritical,
      );
    }
  }
}
