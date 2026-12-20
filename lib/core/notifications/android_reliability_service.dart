import 'dart:io';

import 'package:flutter/services.dart';

import 'notification_ids.dart';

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
      !canScheduleExactAlarms ||
      !isIgnoringBatteryOptimizations;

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

/// Bridges Flutter to native Android 14-17+ reliability APIs in MainActivity.kt.
class AndroidReliabilityService {
  AndroidReliabilityService._();
  static final AndroidReliabilityService instance =
      AndroidReliabilityService._();

  static const _channel = MethodChannel(
    'com.yumcore.pill_reminder/android_reliability',
  );

  Future<AndroidReliabilityStatus> getStatus() async {
    if (!Platform.isAndroid) return AndroidReliabilityStatus.fallback;
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>(
        'getReliabilityStatus',
      );
      if (raw == null) return AndroidReliabilityStatus.fallback;
      final rawChannels = raw['channelImportances'] as Map? ?? const {};
      final channels = <String, int>{
        for (final entry in rawChannels.entries)
          entry.key.toString(): (entry.value as num).toInt(),
      };
      return AndroidReliabilityStatus(
        notificationsEnabled: raw['notificationsEnabled'] == true,
        canScheduleExactAlarms: raw['canScheduleExactAlarms'] == true,
        isIgnoringBatteryOptimizations:
            raw['isIgnoringBatteryOptimizations'] == true,
        askCount: (raw['askCount'] as num?)?.toInt() ?? 0,
        permanentlyDenied: raw['permanentlyDenied'] == true,
        sdkInt: (raw['sdkInt'] as num?)?.toInt() ?? 34,
        channelImportances: channels,
      );
    } catch (_) {
      return AndroidReliabilityStatus.fallback;
    }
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
