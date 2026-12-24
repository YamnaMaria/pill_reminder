import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'notification_ids.dart';

enum PermissionScope { all, water, medicine }

enum PermissionIssueKind {
  notificationsBlocked,
  pillChannelMuted,
  waterChannelMuted,
  exactAlarmsBlocked,
  batteryOptimizationActive,
}

class PermissionIssue {
  const PermissionIssue({
    required this.kind,
    required this.title,
    required this.description,
    required this.actionLabel,
    required this.isCritical,
  });

  final PermissionIssueKind kind;
  final String title;
  final String description;
  final String actionLabel;
  final bool isCritical;
}

class AndroidReliabilityStatus {
  const AndroidReliabilityStatus({
    required this.notificationsEnabled,
    required this.canScheduleExactAlarms,
    required this.isIgnoringBatteryOptimizations,
    required this.askCount,
    required this.permanentlyDenied,
    required this.sdkInt,
    required this.channelImportances,
  });

  final bool notificationsEnabled;
  final bool canScheduleExactAlarms;
  final bool isIgnoringBatteryOptimizations;
  final int askCount;
  final bool permanentlyDenied;
  final int sdkInt;
  final Map<String, int> channelImportances;

  bool get isAndroid13OrNewer => sdkInt >= 33;
  bool get isAndroid12OrNewer => sdkInt >= 31;
  bool get needsExactAlarmPermission =>
      isAndroid12OrNewer && !canScheduleExactAlarms;
  bool get needsBatteryOptimizationExemption =>
      sdkInt >= 23 && !isIgnoringBatteryOptimizations;

  /// Android Importance.none == 0. (-1 means channel not yet created).
  bool get isPillCriticalChannelMuted {
    final importance = channelImportances[NotificationIds.channelPillCritical];
    return importance != null && importance == 0;
  }

  bool get isWaterChannelMuted {
    final importance =
        channelImportances[NotificationIds.channelWaterReminders];
    return importance != null && importance == 0;
  }

  bool get hasCriticalBlocker =>
      !notificationsEnabled || isPillCriticalChannelMuted;

  bool get hasWarning =>
      hasCriticalBlocker ||
      needsExactAlarmPermission ||
      needsBatteryOptimizationExemption;

  bool hasIssuesFor(PermissionScope scope) => issuesFor(scope).isNotEmpty;

  List<PermissionIssue> issuesFor(PermissionScope scope) {
    final issues = <PermissionIssue>[];

    if (!notificationsEnabled) {
      final canPrompt = isAndroid13OrNewer && !permanentlyDenied;
      issues.add(
        PermissionIssue(
          kind: PermissionIssueKind.notificationsBlocked,
          title: 'Notifications are disabled',
          description: isAndroid13OrNewer
              ? 'Notification permission is required on Android 13+ so reminders can alert you.'
              : 'App notifications are turned off in Android settings. Re-enable them to receive reminders.',
          actionLabel: canPrompt ? 'Allow' : 'Open Settings',
          isCritical: true,
        ),
      );
    }

    if (scope != PermissionScope.water && isPillCriticalChannelMuted) {
      issues.add(
        const PermissionIssue(
          kind: PermissionIssueKind.pillChannelMuted,
          title: 'Critical Pill Alarms channel is muted',
          description:
              'Unmute the pill alarm channel in Android settings so medication alerts can ring.',
          actionLabel: 'Unmute',
          isCritical: true,
        ),
      );
    }

    if (scope != PermissionScope.medicine && isWaterChannelMuted) {
      issues.add(
        const PermissionIssue(
          kind: PermissionIssueKind.waterChannelMuted,
          title: 'Water Reminders channel is muted',
          description:
              'Unmute the water reminder channel in Android settings so hydration check-ins appear.',
          actionLabel: 'Unmute',
          isCritical: true,
        ),
      );
    }

    if (scope != PermissionScope.water && needsExactAlarmPermission) {
      issues.add(
        const PermissionIssue(
          kind: PermissionIssueKind.exactAlarmsBlocked,
          title: 'Alarms & reminders permission missing',
          description:
              'Required on Android 12+ so pill doses fire at the exact scheduled minute.',
          actionLabel: 'Allow Alarms',
          isCritical: true,
        ),
      );
    }

    if (needsBatteryOptimizationExemption) {
      issues.add(
        const PermissionIssue(
          kind: PermissionIssueKind.batteryOptimizationActive,
          title: 'Battery optimization may delay reminders',
          description:
              'Allow unrestricted battery usage so Android does not delay or drop scheduled reminders.',
          actionLabel: 'Disable',
          isCritical: false,
        ),
      );
    }

    return issues;
  }

  static const fallback = AndroidReliabilityStatus(
    notificationsEnabled: true,
    canScheduleExactAlarms: true,
    isIgnoringBatteryOptimizations: true,
    askCount: 0,
    permanentlyDenied: false,
    sdkInt: 34,
    channelImportances: {},
  );
}

/// Bridges Flutter to native Android reliability APIs in MainActivity.kt.
class AndroidReliabilityService {
  AndroidReliabilityService._();
  static final AndroidReliabilityService instance =
      AndroidReliabilityService._();

  static const _channel = MethodChannel(
    'com.yumcore.pill_reminder/android_reliability',
  );

  final ValueNotifier<AndroidReliabilityStatus> statusNotifier =
      ValueNotifier<AndroidReliabilityStatus>(
    AndroidReliabilityStatus.fallback,
  );

  AndroidReliabilityStatus? _cachedStatus;
  DateTime? _statusFetchedAt;
  static const _statusCacheDuration = Duration(seconds: 7);

  Future<AndroidReliabilityStatus> getStatus({bool forceRefresh = false}) async {
    final cached = _cachedStatus;
    final fetchedAt = _statusFetchedAt;
    if (!forceRefresh && cached != null && fetchedAt != null &&
        DateTime.now().difference(fetchedAt) < _statusCacheDuration) {
      statusNotifier.value = cached;
      return cached;
    }
    if (!Platform.isAndroid) {
      statusNotifier.value = AndroidReliabilityStatus.fallback;
      _cachedStatus = AndroidReliabilityStatus.fallback;
      _statusFetchedAt = DateTime.now();
      return AndroidReliabilityStatus.fallback;
    }
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>(
        'getReliabilityStatus',
      );
      if (raw == null) {
        statusNotifier.value = AndroidReliabilityStatus.fallback;
        _cachedStatus = AndroidReliabilityStatus.fallback;
        _statusFetchedAt = DateTime.now();
        return AndroidReliabilityStatus.fallback;
      }
      final rawChannels = raw['channelImportances'] as Map? ?? const {};
      final channels = <String, int>{
        for (final entry in rawChannels.entries)
          entry.key.toString(): (entry.value as num).toInt(),
      };
      final status = AndroidReliabilityStatus(
        notificationsEnabled: raw['notificationsEnabled'] == true,
        canScheduleExactAlarms: raw['canScheduleExactAlarms'] == true,
        isIgnoringBatteryOptimizations:
            raw['isIgnoringBatteryOptimizations'] == true,
        askCount: (raw['askCount'] as num?)?.toInt() ?? 0,
        permanentlyDenied: raw['permanentlyDenied'] == true,
        sdkInt: (raw['sdkInt'] as num?)?.toInt() ?? 34,
        channelImportances: channels,
      );
      statusNotifier.value = status;
      _cachedStatus = status;
      _statusFetchedAt = DateTime.now();
      return status;
    } catch (_) {
      statusNotifier.value = AndroidReliabilityStatus.fallback;
      _cachedStatus = AndroidReliabilityStatus.fallback;
      _statusFetchedAt = DateTime.now();
      return AndroidReliabilityStatus.fallback;
    }
  }

  Future<void> resolveIssue(PermissionIssueKind kind) async {
    switch (kind) {
      case PermissionIssueKind.notificationsBlocked:
        final current = statusNotifier.value;
        if (current.isAndroid13OrNewer && !current.permanentlyDenied) {
          await requestPostNotifications();
        } else {
          await openAppNotificationSettings();
        }
      case PermissionIssueKind.pillChannelMuted:
        await openChannelSettings(NotificationIds.channelPillCritical);
      case PermissionIssueKind.waterChannelMuted:
        await openChannelSettings(NotificationIds.channelWaterReminders);
      case PermissionIssueKind.exactAlarmsBlocked:
        await openExactAlarmSettings();
      case PermissionIssueKind.batteryOptimizationActive:
        await requestIgnoreBatteryOptimizations();
    }
    await getStatus(forceRefresh: true);
  }

  Future<bool> requestPostNotifications() async {
    if (!Platform.isAndroid) return true;
    try {
      return await _channel.invokeMethod<bool>('requestPostNotifications') ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<void> openAppNotificationSettings() async {
    if (!Platform.isAndroid) return;
    await _channel.invokeMethod('openAppNotificationSettings');
  }

  Future<void> openChannelSettings(String channelId) async {
    if (!Platform.isAndroid) return;
    await _channel.invokeMethod('openChannelSettings', {
      'channelId': channelId,
    });
  }

  Future<void> openExactAlarmSettings() async {
    if (!Platform.isAndroid) return;
    await _channel.invokeMethod('openExactAlarmSettings');
  }

  Future<void> requestIgnoreBatteryOptimizations() async {
    if (!Platform.isAndroid) return;
    await _channel.invokeMethod('requestIgnoreBatteryOptimizations');
  }

  Future<bool> consumePendingReconcile() async {
    if (!Platform.isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>('consumePendingReconcile') ??
          false;
    } catch (_) {
      return false;
    }
  }
}
