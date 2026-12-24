import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:pill_reminder/core/state/app_store.dart';
import 'package:pill_reminder/core/utils/date_keys.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'android_reliability_service.dart';
import 'notification_ids.dart';
import 'notification_payload.dart';
import 'schedule_engine.dart';
import 'package:pill_reminder/features/water/domain/hydration_scheduler.dart';

/// Top-level background entry point invoked by Android when a user taps a
/// notification action button while the app is terminated.
@pragma('vm:entry-point')
Future<void> notificationTapBackground(
  NotificationResponse response,
) async {
  WidgetsFlutterBinding.ensureInitialized();

  await AppStore.instance.initialize();

  await NotificationService.instance.initialize(
    isBackgroundIsolate: true,
  );

  await NotificationService.instance.handleActionResponse(
    response,
    isBackgroundIsolate: true,
  );
}

class NotificationRouteIntent {
  const NotificationRouteIntent({
    required this.tabIndex,
    this.medicineId,
    this.slotIndex,
  });

  /// 0 = Today, 1 = Water, 2 = Pills, 3 = Insights, 4 = Health/BMI
  final int tabIndex;
  final String? medicineId;
  final int? slotIndex;
}

class NotificationService with WidgetsBindingObserver {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  final ScheduleEngine _engine = const ScheduleEngine();

  final ValueNotifier<NotificationRouteIntent?> routeIntent =
      ValueNotifier<NotificationRouteIntent?>(null);

  bool _initialized = false;
  Future<void>? _initFuture;
  bool _tzInitialized = false;
  bool _tzDataInitialized = false;
  bool _resumeReconciliationQueued = false;
  bool _resumeReconciliationRunning = false;
  String _timezoneName = 'UTC';
  String? _lastReconcileHash;
  final Map<int, String> _scheduledSignatures = {};
  bool _reconciling = false;
  bool _reconcileAgain = false;
  bool _reconcileAgainForce = false;

  /// Optional foreground context hint so duplicate loud alerts can be
  /// suppressed when the user is already viewing the exact screen.
  int currentTabIndex = 0;

  Future<void> ensureTimeZoneInitialized() async {
    if (_tzInitialized) return;

    if (!_tzDataInitialized) {
      tz_data.initializeTimeZones();
      _tzDataInitialized = true;
    }

    try {
      final detected = await FlutterTimezone.getLocalTimezone();
      if (detected != _timezoneName || !_tzInitialized) {
        _timezoneName = detected;
        tz.setLocalLocation(tz.getLocation(_timezoneName));
      }
    } catch (_) {
      _timezoneName = 'UTC';
      tz.setLocalLocation(tz.UTC);
    }

    _tzInitialized = true;
  }


  Future<void> _refreshTimeZoneIfChanged() async {
    try {
      final detected = await FlutterTimezone.getLocalTimezone();
      if (detected != _timezoneName) {
        _timezoneName = detected;
        if (!_tzDataInitialized) {
          tz_data.initializeTimeZones();
          _tzDataInitialized = true;
        }
        tz.setLocalLocation(tz.getLocation(_timezoneName));
      }
    } catch (_) {
      if (_timezoneName != 'UTC') {
        _timezoneName = 'UTC';
        tz.setLocalLocation(tz.UTC);
      }
    }
  }

  Future<void> initialize({
    bool isBackgroundIsolate = false,
  }) {
    if (_initialized) return Future<void>.value();

    return _initFuture ??= _initializeInternal(
      isBackgroundIsolate: isBackgroundIsolate,
    );
  }

  Future<void> _initializeInternal({
    required bool isBackgroundIsolate,
  }) async {
    try {
      await ensureTimeZoneInitialized();

      const androidInit = AndroidInitializationSettings(
        '@mipmap/ic_launcher',
      );

      const initSettings = InitializationSettings(
        android: androidInit,
      );

      await _plugin.initialize(
        initSettings,
        onDidReceiveNotificationResponse: _onForegroundOrBackgroundTap,
        onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
      );

      if (Platform.isAndroid) {
        await _createAndroidChannels();
      }

      HydrationScheduler.instance.configure(
        () => reconcile(force: false),
      );

      AppStore.instance.onScheduleDirty =
          () => HydrationScheduler.instance.rebuild();

      if (!isBackgroundIsolate) {
        WidgetsBinding.instance.addObserver(this);
      }

      _initialized = true;

      // Start scheduling immediately after initialization.
      // Do not await this here: the first frame remains responsive.
      if (!isBackgroundIsolate) {
        unawaited(reconcile(force: false));
      }
    } finally {
      if (!_initialized) {
        _initFuture = null;
      }
    }
  }

  Future<void> _createAndroidChannels() async {
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    if (androidPlugin == null) return;

    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        NotificationIds.channelPillCritical,
        'Critical Pill Alarms',
        description:
            'High-priority medication reminders that bypass Doze and alert on time.',
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
        audioAttributesUsage: AudioAttributesUsage.alarm,
      ),
    );

    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        NotificationIds.channelPillFollowup,
        'Pill Follow-up Nudges',
        description: 'Missed-dose and snooze follow-up reminders.',
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
      ),
    );

    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        NotificationIds.channelWaterReminders,
        'Water Reminders',
        description: 'Gentle hydration check-ins during your active hours.',
        importance: Importance.defaultImportance,
        playSound: true,
      ),
    );

    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        NotificationIds.channelHealthEngagement,
        'Health & BMI Insights',
        description:
            'Weekly BMI weight check-ins, low-stock alerts, and daily summaries.',
        importance: Importance.low,
        playSound: false,
      ),
    );
  }

  /// Must be called after the first frame so GoRouter / MainShell is mounted.
  Future<void> checkLaunchDetailsAfterFirstFrame() async {
    if (!_initialized) return;

    final details = await _plugin.getNotificationAppLaunchDetails();

    if (details != null &&
        details.didNotificationLaunchApp &&
        details.notificationResponse != null) {
      await _onForegroundOrBackgroundTap(
        details.notificationResponse!,
      );
    }
  }

  Future<void> _onForegroundOrBackgroundTap(
    NotificationResponse response,
  ) async {
    if (response.actionId != null && response.actionId!.isNotEmpty) {
      await handleActionResponse(
        response,
        isBackgroundIsolate: false,
      );
      return;
    }

    final payload = NotificationPayload.decode(response.payload);

    if (payload == null) return;

    routeIntent.value = _intentForPayload(payload);
  }

  NotificationRouteIntent _intentForPayload(
    NotificationPayload payload,
  ) {
    return switch (payload.type) {
      'pill' || 'pill_followup' || 'low_stock' => NotificationRouteIntent(
          tabIndex: 2,
          medicineId: payload.medicineId,
          slotIndex: payload.slotIndex,
        ),
      'water' => const NotificationRouteIntent(tabIndex: 1),
      'bmi_checkin' => const NotificationRouteIntent(tabIndex: 4),
      'missed_summary' => const NotificationRouteIntent(tabIndex: 3),
      'daily_overview' => const NotificationRouteIntent(tabIndex: 0),
      _ => const NotificationRouteIntent(tabIndex: 0),
    };
  }

  Future<void> handleActionResponse(
    NotificationResponse response, {
    required bool isBackgroundIsolate,
  }) async {
    final payload = NotificationPayload.decode(response.payload);
    final actionId = response.actionId ?? '';
    final store = AppStore.instance;

    if (payload == null) return;

    switch (actionId) {
      case 'pill_taken':
        if (payload.medicineId != null && payload.slotIndex != null) {
          await store.markMedicineDoseTaken(
            medicineId: payload.medicineId!,
            slotIndex: payload.slotIndex!,
            triggerReconcile: false,
          );

          if (payload.blockId != null) {
            await cancelDoseFollowupsAndSnoozes(
              blockId: payload.blockId!,
              dayOffset: payload.dayOffset ?? 0,
              slotIndex: payload.slotIndex!,
            );
          }
        }

      case 'pill_skip':
        if (payload.medicineId != null && payload.slotIndex != null) {
          await store.markMedicineDoseSkipped(
            medicineId: payload.medicineId!,
            slotIndex: payload.slotIndex!,
            triggerReconcile: false,
          );

          if (payload.blockId != null) {
            await cancelDoseFollowupsAndSnoozes(
              blockId: payload.blockId!,
              dayOffset: payload.dayOffset ?? 0,
              slotIndex: payload.slotIndex!,
            );
          }
        }

      case 'pill_snooze':
        if (payload.medicineId != null &&
            payload.blockId != null &&
            payload.slotIndex != null) {
          await _schedulePillSnooze(
            payload: payload,
            minutes: store.medicineSnoozeMinutes,
          );
        }

      case 'water_add_250':
        final amount = payload.amountMl ?? store.glassMl;

        if (store.waterUnit == 'glasses') {
          final glasses = store.glassMl > 0 ? amount / store.glassMl : 1.0;

          await store.addGlasses(
            glasses,
            triggerReconcile: false,
          );

          if (store.waterProgress >= 1.0) {
            await cancelTodayWaterSlots();
          }
        } else {
          await store.addWater(amount, false);

          if (store.waterMl >= store.targetMl) {
            await cancelTodayWaterSlots();
          }
        }

      case 'water_snooze':
        await _scheduleWaterSnooze(
          amountMl: payload.amountMl ?? store.glassMl,
          minutes: 20,
        );

      case 'open_low_stock':
      case 'open_bmi':
      case 'open_missed_summary':
      case 'open_today':
      case 'open_engagement':
        if (!isBackgroundIsolate) {
          routeIntent.value = _intentForPayload(payload);
        }
    }

    await reconcile(force: true);
  }

  Future<void> cancelDoseFollowupsAndSnoozes({
    required int blockId,
    required int dayOffset,
    required int slotIndex,
  }) async {
    final primaryId = NotificationIds.pillPrimaryId(
      blockId: blockId,
      dayOffset: dayOffset,
      slotIndex: slotIndex,
    );

    await _plugin.cancel(primaryId);

    for (var kind = 0; kind <= 2; kind++) {
      final followupId = NotificationIds.pillFollowupId(
        blockId: blockId,
        dayOffset: dayOffset,
        slotIndex: slotIndex,
        kind: kind,
      );

      await _plugin.cancel(followupId);
    }
  }

  Future<void> cancelTodayWaterSlots() async {
    final pending = await _plugin.pendingNotificationRequests();

    for (final request in pending) {
      if (NotificationIds.isTodayWaterId(request.id) ||
          (request.id >= NotificationIds.waterSnoozeMin &&
              request.id <= NotificationIds.waterSnoozeMax)) {
        await _plugin.cancel(request.id);
      }
    }
  }

  Future<void> _schedulePillSnooze({
    required NotificationPayload payload,
    required int minutes,
  }) async {
    final snoozeId = NotificationIds.pillFollowupId(
      blockId: payload.blockId!,
      dayOffset: payload.dayOffset ?? 0,
      slotIndex: payload.slotIndex!,
      kind: 2,
    );

    final medName = payload.title ?? 'your medicine';
    final scheduledAt = DateTime.now().add(
      Duration(minutes: minutes),
    );

    final spec = ScheduledNotificationSpec(
      id: snoozeId,
      channelId: NotificationIds.channelPillFollowup,
      scheduledAt: scheduledAt,
      title: 'Snoozed: $medName',
      body: 'Reminder snoozed for $minutes minutes — Tap to mark taken.',
      payload: payload,
      deliveryMode: ScheduleDeliveryMode.exactAllowWhileIdle,
      actions: ScheduleEngine.pillActions,
    );

    await _scheduleSpec(
      spec,
      canScheduleExact: true,
    );
  }

  Future<void> _scheduleWaterSnooze({
    required int amountMl,
    required int minutes,
  }) async {
    final pending = await _plugin.pendingNotificationRequests();

    final occupied = pending
        .where(
          (request) =>
              request.id >= NotificationIds.waterSnoozeMin &&
              request.id <= NotificationIds.waterSnoozeMax,
        )
        .map((request) => request.id)
        .toSet();

    int? availableSlot;

    for (var slot = 0; slot < 100; slot++) {
      if (!occupied.contains(
        NotificationIds.waterSnoozeMin + slot,
      )) {
        availableSlot = slot;
        break;
      }
    }

    if (availableSlot == null) return;

    final store = AppStore.instance;
    final snoozeId = NotificationIds.waterSnoozeId(
      availableSlot,
    );

    final scheduledAt = DateTime.now().add(
      Duration(minutes: minutes),
    );

    final amountLabel =
        store.waterUnit == 'glasses' ? '1 glass' : '$amountMl ml';

    final spec = ScheduledNotificationSpec(
      id: snoozeId,
      channelId: NotificationIds.channelWaterReminders,
      scheduledAt: scheduledAt,
      title: 'Your hydration reminder',
      body: 'Your $amountLabel water check-in is ready.',
      payload: NotificationPayload(
        type: 'water',
        amountMl: amountMl,
      ),
      deliveryMode: ScheduleDeliveryMode.inexactAllowWhileIdle,
      actions: [
        NotificationActionSpec(
          id: 'water_add_250',
          label: store.waterUnit == 'glasses' ? '+1 Glass' : '+$amountMl ml',
        ),
        const NotificationActionSpec(
          id: 'water_snooze',
          label: 'Snooze 20m',
        ),
      ],
    );

    await _scheduleSpec(
      spec,
      canScheduleExact: false,
    );
  }

  /// Reconciles the 7-day water and 14-day pill rolling windows plus
  /// engagement caps. Safe to call on startup, resume, DB edits,
  /// and background actions.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _initialized &&
        !_resumeReconciliationQueued && !_resumeReconciliationRunning) {
      _resumeReconciliationQueued = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _resumeReconciliationQueued = false;
        unawaited(_reconcileAfterResume());
      });
    }
  }

  Future<void> _reconcileAfterResume() async {
    if (_resumeReconciliationRunning) return;
    _resumeReconciliationRunning = true;
    try {
      final previouslyScheduledDate = AppStore.instance.lastScheduledDate;
      await AppStore.instance.reloadFromStorage();
      await ensureTimeZoneInitialized();
      await _refreshTimeZoneIfChanged();

      if (previouslyScheduledDate != dateKey(DateTime.now())) {
        _lastReconcileHash = null;
      }

      // Hash/native-dirty checks decide whether work is needed; do not force
      // a full cancel/reschedule on every foreground return.
      await reconcile(force: false);
    } catch (error) {
      debugPrint('Hydration lifecycle reconciliation failed: $error');
    } finally {
      _resumeReconciliationRunning = false;
    }
  }

  /// Clears every app-managed pending alarm, then rebuilds the current plan.
  /// Call this when reminders are switched off/on or scheduling settings change.
  Future<void> resetAndReconcile() async {
    if (!_initialized) return;
    final pending = await _plugin.pendingNotificationRequests();
    for (final request in pending) {
      if (NotificationIds.isManagedId(request.id)) {
        await _plugin.cancel(request.id);
      }
    }
    _lastReconcileHash = null;
    _scheduledSignatures.clear();
    await reconcile(force: true);
  }

  Future<void> reconcile({bool force = false}) async {
    if (!_initialized) return;

    if (_reconciling) {
      _reconcileAgain = true;
      _reconcileAgainForce = _reconcileAgainForce || force;
      return;
    }

    _reconciling = true;

    try {
      await ensureTimeZoneInitialized();

      final nativeDirty =
          await AndroidReliabilityService.instance.consumePendingReconcile();

      final status = await AndroidReliabilityService.instance.getStatus();

      if (!status.notificationsEnabled) {
        return;
      }

      final store = AppStore.instance;
      final now = DateTime.now();

      await store.reconcileMissedDoses(now);

      final todayKey = dateKey(now);
      final yesterdayKey = dateKey(
        now.subtract(const Duration(days: 1)),
      );

      final medInputs = <MedicineScheduleInput>[];

      for (final raw in store.medicines) {
        final blockId = (raw['blockId'] as num?)?.toInt();

        if (blockId == null || blockId <= 0) continue;

        final times = (raw['times'] as List? ?? const []).map((value) {
          final parts = value.toString().split(':');

          return (
            hour: (int.tryParse(parts.first) ?? 8).clamp(0, 23),
            minute: (parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0)
                .clamp(0, 59),
          );
        }).toList();

        medInputs.add(
          MedicineScheduleInput(
            id: raw['id']?.toString() ?? '',
            blockId: blockId,
            name: raw['name']?.toString() ?? 'Medicine',
            dosage: raw['dosage']?.toString() ?? '',
            times: times,
            takenSlotsToday: (raw['takenSlots'] as List? ?? const [])
                .whereType<num>()
                .map((value) => value.toInt())
                .toSet(),
            skippedSlotsToday: (raw['skippedSlots'] as List? ?? const [])
                .whereType<num>()
                .map((value) => value.toInt())
                .toSet(),
            stock: (raw['stock'] as num?)?.toInt(),
            isCritical: raw['isCritical'] == true,
          ),
        );
      }

      final input = ScheduleEngineInput(
        now: now,
        timezoneName: _timezoneName,
        medicines: medInputs,
        medicineRemindersEnabled:
            store.preferences['medicineReminders'] ?? true,
        waterRemindersEnabled: store.preferences['waterReminders'] ?? true,
        healthEngagementEnabled:
            store.preferences['healthEngagementReminders'] ?? true,
        bmiWeeklyCheckInEnabled: store.preferences['bmiWeeklyCheckIn'] ?? true,
        waterGoalMetToday: store.waterProgress >= 1.0,
        waterTargetMl: store.targetMl,
        waterGlassMl: store.glassMl,
        waterIntervalMinutes: store.waterReminderIntervalMinutes,
        wakeTime: store.wakeTime,
        sleepTime: store.sleepTime,
        firstLaunchAt: store.firstLaunchAt,
        lastActiveAt: store.lastActiveAt,
        lastWeightLogAt: store.lastWeightLogAt,
        missedYesterdayCount: store.missedCountForDate(yesterdayKey),
        missedSummarySentToday: store.lastMissedSummaryDate == todayKey,
        lowStockSentToday: store.lastLowStockAlertDate == todayKey,
        canScheduleExactAlarms: status.canScheduleExactAlarms,
        mutedWaterSlots: store.mutedWaterSlots,
        waterMutedToday: store.muteWaterTodayDate == todayKey,
        waterUnit: store.waterUnit,
      );

      final plan = _engine.buildPlan(input);

      if (!force && !nativeDirty && _lastReconcileHash == plan.reconcileHash) {
        return;
      }

      // Schedule plans can contain overlapping generated entries. Keep one
      // notification per platform ID so one alarm cannot be queued repeatedly.
      final uniqueSpecs = <ScheduledNotificationSpec>[];
      final scheduledIds = <int>{};
      for (final spec in plan.specs) {
        if (scheduledIds.add(spec.id)) uniqueSpecs.add(spec);
      }
      final desiredIds = scheduledIds;

      final pending = await _plugin.pendingNotificationRequests();
      final pendingIds = pending.map((request) => request.id).toSet();
      if (nativeDirty) _scheduledSignatures.clear();

      for (final request in pending) {
        // Never cancel active snoozes unless explicitly replaced.
        // Cancel stale managed water/pill/engagement IDs.
        final isWaterSnooze = request.id >= NotificationIds.waterSnoozeMin &&
            request.id <= NotificationIds.waterSnoozeMax;

        final isPillSnooze = request.id >= NotificationIds.pillFollowupMin &&
            request.id % 3 == 2;

        final cancelWaterSnooze = isWaterSnooze &&
            ((store.targetMl > 0 && store.waterMl >= store.targetMl) ||
                store.muteWaterTodayDate == todayKey);

        final preserveSnooze =
            (isWaterSnooze && !cancelWaterSnooze) || isPillSnooze;

        if (NotificationIds.isManagedId(request.id) &&
            !preserveSnooze &&
            !desiredIds.contains(request.id)) {
          await _plugin.cancel(request.id);
        }
      }

      for (final spec in uniqueSpecs) {
        final signature = _scheduleSignature(
          spec,
          canScheduleExact: status.canScheduleExactAlarms,
          soundEnabled: store.preferences['sound'] ?? true,
          vibrationEnabled: store.preferences['vibration'] ?? false,
        );
        if (pendingIds.contains(spec.id) &&
            _scheduledSignatures[spec.id] == signature) {
          continue; // Keep this alarm intact; only changed IDs are re-queued.
        }
        await _scheduleSpec(
          spec,
          canScheduleExact: status.canScheduleExactAlarms,
        );
        _scheduledSignatures[spec.id] = signature;
      }

      _lastReconcileHash = plan.reconcileHash;

      await store.markWaterScheduleReconciled();
    } catch (error) {
      debugPrint(
        'NotificationService.reconcile error: $error',
      );
    } finally {
      _reconciling = false;

      if (_reconcileAgain) {
        final rerunForce = _reconcileAgainForce;

        _reconcileAgain = false;
        _reconcileAgainForce = false;

        unawaited(reconcile(force: rerunForce));
      }
    }
  }

  String _scheduleSignature(
    ScheduledNotificationSpec spec, {
    required bool canScheduleExact,
    required bool soundEnabled,
    required bool vibrationEnabled,
  }) {
    final effectiveMode = switch (spec.deliveryMode) {
      ScheduleDeliveryMode.alarmClock when canScheduleExact => 'alarmClock',
      ScheduleDeliveryMode.exactAllowWhileIdle when canScheduleExact =>
        'exactAllowWhileIdle',
      _ => 'inexactAllowWhileIdle',
    };
    final actions = spec.actions
        .map((action) => '${action.id}:${action.label}:${action.showsUserInterface}')
        .join('|');
    return [
      spec.scheduledAt.toIso8601String(),
      spec.channelId,
      spec.title,
      spec.body,
      spec.payload.encode(),
      effectiveMode,
      actions,
      soundEnabled,
      vibrationEnabled,
    ].join('\u001f');
  }

  Future<void> _scheduleSpec(
    ScheduledNotificationSpec spec, {
    required bool canScheduleExact,
  }) async {
    final tzTime = tz.TZDateTime.from(
      spec.scheduledAt,
      tz.local,
    );

    if (!tzTime.isAfter(tz.TZDateTime.now(tz.local))) {
      return;
    }

    final store = AppStore.instance;
    final soundEnabled = store.preferences['sound'] ?? true;
    final vibrationEnabled = store.preferences['vibration'] ?? false;

    final isPillCritical =
        spec.channelId == NotificationIds.channelPillCritical;

    final isPillFollowup =
        spec.channelId == NotificationIds.channelPillFollowup;

    final androidDetails = AndroidNotificationDetails(
      spec.channelId,
      _channelName(spec.channelId),
      importance: isPillCritical
          ? Importance.max
          : (isPillFollowup
              ? Importance.high
              : (spec.channelId == NotificationIds.channelWaterReminders
                  ? Importance.defaultImportance
                  : Importance.low)),
      priority: isPillCritical
          ? Priority.max
          : (isPillFollowup ? Priority.high : Priority.defaultPriority),
      category: isPillCritical
          ? AndroidNotificationCategory.alarm
          : (isPillFollowup
              ? AndroidNotificationCategory.reminder
              : AndroidNotificationCategory.status),
      audioAttributesUsage: isPillCritical
          ? AudioAttributesUsage.alarm
          : AudioAttributesUsage.notification,
      fullScreenIntent: isPillCritical && spec.payload.isCritical,
      playSound: isPillCritical ? true : soundEnabled,
      enableVibration: isPillCritical ? true : vibrationEnabled,
      actions: spec.actions
          .map(
            (action) => AndroidNotificationAction(
              action.id,
              action.label,
              showsUserInterface: action.showsUserInterface,
              cancelNotification: true,
            ),
          )
          .toList(),
    );

    final mode = switch (spec.deliveryMode) {
      ScheduleDeliveryMode.alarmClock when canScheduleExact =>
        AndroidScheduleMode.alarmClock,
      ScheduleDeliveryMode.exactAllowWhileIdle when canScheduleExact =>
        AndroidScheduleMode.exactAllowWhileIdle,
      _ => AndroidScheduleMode.inexactAllowWhileIdle,
    };

    try {
      // Clear an existing PendingIntent before replacing its alarm/time/mode.
      // This also flushes stale alarms left by earlier app versions.
      await _plugin.cancel(spec.id);
      await _plugin.zonedSchedule(
        spec.id,
        spec.title,
        spec.body,
        tzTime,
        NotificationDetails(android: androidDetails),
        payload: spec.payload.encode(),
        androidScheduleMode: mode,
      );
    } catch (_) {
      // Safe fallback if exact alarm permission was revoked.
      if (mode != AndroidScheduleMode.inexactAllowWhileIdle) {
        await _plugin.zonedSchedule(
          spec.id,
          spec.title,
          spec.body,
          tzTime,
          NotificationDetails(android: androidDetails),
          payload: spec.payload.encode(),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    }
  }

  /// Sends an immediate test alarm on the pill_critical channel.
  Future<void> sendTestPillAlert() async {
    const androidDetails = AndroidNotificationDetails(
      NotificationIds.channelPillCritical,
      'Critical Pill Alarms',
      importance: Importance.max,
      priority: Priority.max,
      category: AndroidNotificationCategory.alarm,
      audioAttributesUsage: AudioAttributesUsage.alarm,
      playSound: true,
      enableVibration: true,
      actions: [
        AndroidNotificationAction(
          'pill_taken',
          'Mark Taken',
        ),
        AndroidNotificationAction(
          'pill_snooze',
          'Snooze 10m',
        ),
      ],
    );

    await _plugin.show(
      NotificationIds.testPillAlert,
      'Test Pill Alarm',
      'HydroDose critical pill channel is working properly.',
      const NotificationDetails(android: androidDetails),
      payload: const NotificationPayload(type: 'test').encode(),
    );
  }

  String _channelName(String channelId) => switch (channelId) {
        NotificationIds.channelPillCritical => 'Critical Pill Alarms',
        NotificationIds.channelPillFollowup => 'Pill Follow-up Nudges',
        NotificationIds.channelWaterReminders => 'Water Reminders',
        _ => 'Health & BMI Insights',
      };
}
