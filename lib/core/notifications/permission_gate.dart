import 'package:flutter/material.dart';
import 'package:pill_reminder/core/theme/index.dart';
import 'package:pill_reminder/core/widgets/index.dart';

import 'android_reliability_service.dart';
import 'notification_ids.dart';
import 'notification_service.dart';

/// Strict Permission Strategy helper:
/// - Explains why before OS popup
/// - Hard-gates activating/saving reminders when notifications are disabled
/// - Handles Android 13+ runtime prompt vs Android < 13 / 2-strike settings redirect
/// - Flags muted channels (`pill_critical`, `water_reminders`) and Android 12+ exact alarms
class PermissionGate {
  PermissionGate._();

  static Future<bool> ensureWaterReminderAccess(
    BuildContext context, {
    String reason =
        'HydroDose needs notification permission to send your hydration reminders on time.',
  }) =>
      ensureNotificationAccess(
        context,
        reason: reason,
        scope: PermissionScope.water,
      );

  static Future<bool> ensureMedicineReminderAccess(
    BuildContext context, {
    String reason =
        'HydroDose needs notification permission to alert you on time for your medicines.',
    bool requireExactAlarmPrompt = true,
  }) async {
    final ok = await ensureNotificationAccess(
      context,
      reason: reason,
      scope: PermissionScope.medicine,
    );
    if (!ok || !context.mounted) return false;

    if (requireExactAlarmPrompt) {
      final status = await AndroidReliabilityService.instance.getStatus();
      if (status.needsExactAlarmPermission && context.mounted) {
        final open = await AppDialog.confirm(
          context,
          title: 'Allow Exact Alarms?',
          message:
              'On Android 12+, "Alarms & reminders" permission ensures your medicine doses ring at the exact scheduled minute instead of being delayed.',
          confirm: 'Open Settings',
          cancel: 'Later',
        );
        if (open) {
          await AndroidReliabilityService.instance.openExactAlarmSettings();
          await AndroidReliabilityService.instance.getStatus();
        }
      }
    }
    return true;
  }

  /// Returns true if notifications are enabled (or user grants them now).
  /// Returns false if still denied, blocking reminder activation.
  static Future<bool> ensureNotificationAccess(
    BuildContext context, {
    String reason =
        'HydroDose needs notification permission to alert you on time for your medicines and hydration.',
    PermissionScope scope = PermissionScope.all,
  }) async {
    final reliability = AndroidReliabilityService.instance;
    var status = await reliability.getStatus();
    if (status.notificationsEnabled) {
      if (scope != PermissionScope.water &&
          status.isPillCriticalChannelMuted &&
          context.mounted) {
        await _showChannelMutedDialog(
          context,
          channelId: NotificationIds.channelPillCritical,
          title: 'Critical Pill Channel is Muted',
          message:
              'App notifications are allowed, but the "Critical Pill Alarms" channel is muted in Android settings. Unmute it so pill alarms can ring.',
        );
      }
      if (scope != PermissionScope.medicine &&
          status.isWaterChannelMuted &&
          context.mounted) {
        await _showChannelMutedDialog(
          context,
          channelId: NotificationIds.channelWaterReminders,
          title: 'Water Reminders Channel is Muted',
          message:
              'App notifications are allowed, but the "Water Reminders" channel is muted in Android settings. Unmute it to receive hydration check-ins.',
        );
      }
      await reliability.getStatus();
      return true;
    }
    if (!context.mounted) return false;

    final mustOpenSettings =
        !status.isAndroid13OrNewer || status.permanentlyDenied;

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
              mustOpenSettings
                  ? 'Notifications are currently turned off in Android settings. Tap "Open Settings" to enable them so your reminders can fire.'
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
            mustOpenSettings ? 'Open Settings' : 'Allow',
            expand: false,
            height: 42,
            onPressed: () => Navigator.pop(dialogContext, true),
          ),
        ],
      ),
    );

    if (shouldAsk != true) return false;

    if (mustOpenSettings) {
      await reliability.openAppNotificationSettings();
      status = await reliability.getStatus();
      if (status.notificationsEnabled) {
        await NotificationService.instance.reconcile(force: true);
        return true;
      }
      return false;
    }

    final granted = await reliability.requestPostNotifications();
    if (granted) {
      await reliability.getStatus();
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

  static Future<void> _showChannelMutedDialog(
    BuildContext context, {
    required String channelId,
    required String title,
    required String message,
  }) async {
    final open = await AppDialog.confirm(
      context,
      title: title,
      message: message,
      confirm: 'Open Channel Settings',
      cancel: 'Later',
    );
    if (open) {
      await AndroidReliabilityService.instance.openChannelSettings(channelId);
    }
  }
}
