import 'dart:async';
import 'dart:io' as io;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import 'notification_planner.dart';

class NotificationDeliveryStatus {
  const NotificationDeliveryStatus({
    this.enabled,
    this.pendingCount = 0,
    this.backgroundRestricted = false,
    this.blockedChannels = const [],
    this.blockedChannelIds = const [],
  });
  final bool? enabled;
  final int pendingCount;
  final bool backgroundRestricted;
  final List<String> blockedChannels;
  final List<String> blockedChannelIds;
}

/// Abstraction over OS local notification delivery so [AppController] and UI
/// remain testable without real platform channels.
abstract class AppNotificationGateway {
  bool get isSupported;
  Future<void> initialize({
    required void Function(NotificationPayload payload) onTap,
  });
  Future<bool?> areNotificationsEnabled();
  Future<bool> requestPermissions();
  Future<void> openSystemNotificationSettings();
  Future<void> openBackgroundSettings();
  Future<void> syncSchedule(
    List<PlannedNotification> notifications, {
    Set<int> retainDueIds = const {},
  });
  Future<void> cancelAllScheduled();
  Future<void> showNow(PlannedNotification notification);
  Future<void> scheduleTest(PlannedNotification notification);
  Future<NotificationDeliveryStatus> inspectDelivery();
  NotificationPayload? takeInitialLaunchPayload();
}

/// System notification service powering Android & iOS system panel reminders.
class NotificationService implements AppNotificationGateway {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  static const Color _brandAccentColor = Color(0xFFE86A35);
  static const String _androidSmallIcon = 'ic_stat_atmadeepa';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  NotificationPayload? _pendingLaunchPayload;
  void Function(NotificationPayload payload)? _onTapCallback;
  List<PlannedNotification> _lastScheduled = const [];

  /// Most recently scheduled notifications (used for transparent settings preview).
  List<PlannedNotification> get lastScheduled =>
      List.unmodifiable(_lastScheduled);

  @override
  bool get isSupported => _isSupportedMobilePlatform;

  bool get _isSupportedMobilePlatform {
    if (kIsWeb) return false;
    try {
      if (io.Platform.environment.containsKey('FLUTTER_TEST')) {
        return false;
      }
    } catch (_) {}
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
  }

  @override
  Future<void> initialize({
    required void Function(NotificationPayload payload) onTap,
  }) async {
    _onTapCallback = onTap;
    if (_initialized || !_isSupportedMobilePlatform) {
      _initialized = true;
      return;
    }
    try {
      const androidInit = AndroidInitializationSettings(_androidSmallIcon);
      const darwinInit = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestSoundPermission: false,
        requestBadgePermission: false,
        defaultPresentAlert: true,
        defaultPresentSound: true,
        defaultPresentBadge: false,
        defaultPresentBanner: true,
        defaultPresentList: true,
      );
      const initSettings = InitializationSettings(
        android: androidInit,
        iOS: darwinInit,
      );

      await _plugin.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: _handleNotificationResponse,
      );

      if (defaultTargetPlatform == TargetPlatform.android) {
        final androidPlugin = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        if (androidPlugin != null) {
          await androidPlugin.createNotificationChannel(
            const AndroidNotificationChannel(
              NotificationPlanner.channelContemplationId,
              'Daily Contemplation',
              description:
                  'Quiet verses and unfinished scripture reading reminders.',
              importance: Importance.defaultImportance,
            ),
          );
          await androidPlugin.createNotificationChannel(
            const AndroidNotificationChannel(
              NotificationPlanner.channelPracticeId,
              'Sādhana & Streak',
              description: 'Gentle reminders for your active streak, Saṅkalpa, and Sādhana.',
              importance: Importance.defaultImportance,
            ),
          );
          await androidPlugin.createNotificationChannel(
            const AndroidNotificationChannel(
              NotificationPlanner.channelCalendarId,
              'Calendar reflections',
              description: 'Special days and fresh monthly intentions.',
              importance: Importance.defaultImportance,
            ),
          );
          await androidPlugin.createNotificationChannel(
            const AndroidNotificationChannel(
              NotificationPlanner.channelInquiryId,
              'Vedānta Inquiry & Insights',
              description:
                  'Occasional Vedantic concepts and daily discernment quizzes.',
              importance: Importance.defaultImportance,
            ),
          );
        }
      }

      final launchDetails = await _plugin.getNotificationAppLaunchDetails();
      if (launchDetails != null &&
          launchDetails.didNotificationLaunchApp &&
          launchDetails.notificationResponse != null) {
        _pendingLaunchPayload = NotificationPayload.decode(
          launchDetails.notificationResponse!.payload,
        );
      }
      _initialized = true;
    } catch (e) {
      debugPrint('Notification initialization failed: $e');
      rethrow;
    }
  }

  void _handleNotificationResponse(NotificationResponse response) {
    final parsed = NotificationPayload.decode(response.payload);
    if (parsed == null) return;
    if (_onTapCallback != null) {
      _onTapCallback!(parsed);
    } else {
      _pendingLaunchPayload = parsed;
    }
  }

  @override
  NotificationPayload? takeInitialLaunchPayload() {
    final p = _pendingLaunchPayload;
    _pendingLaunchPayload = null;
    return p;
  }

  @override
  Future<bool?> areNotificationsEnabled() async {
    if (!_isSupportedMobilePlatform) return null;
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        return await _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.areNotificationsEnabled();
      }
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final perms = await _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >()
            ?.checkPermissions();
        return perms?.isEnabled;
      }
    } catch (e) {
      debugPrint('Notification permission check notice: $e');
    }
    return null;
  }

  @override
  Future<bool> requestPermissions() async {
    if (!_isSupportedMobilePlatform) return false;
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final granted = await _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.requestNotificationsPermission();
        return granted ?? false;
      }
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final granted = await _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >()
            ?.requestPermissions(alert: true, badge: false, sound: true);
        return granted ?? false;
      }
    } catch (e) {
      debugPrint('Notification permission request notice: $e');
    }
    return false;
  }

  @override
  Future<void> openSystemNotificationSettings() async {
    if (!_isSupportedMobilePlatform) return;
    try {
      await _plugin.openAppNotificationSettings();
    } catch (e) {
      debugPrint('Open notification settings notice: $e');
    }
  }

  static const _backgroundChannel = MethodChannel(
    'com.atmadeep.atmadeep/reminders',
  );

  @override
  Future<void> openBackgroundSettings() async {
    if (defaultTargetPlatform == TargetPlatform.android) {
      await _backgroundChannel.invokeMethod<void>('openBackgroundSettings');
    } else {
      await openSystemNotificationSettings();
    }
  }

  NotificationDetails _detailsFor(PlannedNotification n) {
    final expanded = n.expandedBody?.trim();
    final android = AndroidNotificationDetails(
      n.channelId,
      n.channelName,
      channelDescription: n.channelDescription,
      icon: _androidSmallIcon,
      color: _brandAccentColor,
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
      styleInformation: (expanded != null && expanded.isNotEmpty)
          ? BigTextStyleInformation(expanded, contentTitle: n.title)
          : BigTextStyleInformation(n.body, contentTitle: n.title),
      autoCancel: true,
    );
    const darwin = DarwinNotificationDetails(
      presentAlert: true,
      presentBanner: true,
      presentList: true,
      presentSound: true,
      presentBadge: false,
    );
    return NotificationDetails(android: android, iOS: darwin);
  }

  @override
  Future<NotificationDeliveryStatus> inspectDelivery() async {
    if (!isSupported) return const NotificationDeliveryStatus();
    final enabled = await areNotificationsEnabled();
    var restricted = false;
    if (defaultTargetPlatform == TargetPlatform.android) {
      try {
        final status = await _backgroundChannel
            .invokeMapMethod<String, dynamic>('backgroundStatus');
        restricted = status?['restricted'] == true;
      } on MissingPluginException {
        // Headless engines have no Activity channel; OS alarms still work.
      }
    }
    final pending = await _plugin.pendingNotificationRequests();
    final channels = await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.getNotificationChannels();
    return NotificationDeliveryStatus(
      enabled: enabled,
      pendingCount: pending.length,
      backgroundRestricted: restricted,
      blockedChannelIds: [
        for (final channel in channels ?? <AndroidNotificationChannel>[])
          if (channel.id.startsWith('atmadeepa_') &&
              channel.importance == Importance.none)
            channel.id,
      ],
      blockedChannels: [
        for (final channel in channels ?? <AndroidNotificationChannel>[])
          if (channel.id.startsWith('atmadeepa_') &&
              channel.importance == Importance.none)
            channel.name,
      ],
    );
  }

  @override
  Future<void> cancelAllScheduled() async {
    if (isSupported) await _plugin.cancelAllPendingNotifications();
    _lastScheduled = const [];
  }

  Future<void> _scheduleOne(PlannedNotification item) => _plugin.zonedSchedule(
    id: item.id,
    title: item.title,
    body: item.body,
    // DateTime already represents the device-local instant, including DST.
    // UTC preserves that instant; guessing an IANA zone from an offset does not.
    scheduledDate: tz.TZDateTime.from(item.scheduledAt, tz.UTC),
    notificationDetails: _detailsFor(item),
    androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    payload: item.payload.encode(),
  );

  @override
  Future<void> syncSchedule(
    List<PlannedNotification> notifications, {
    Set<int> retainDueIds = const {},
  }) async {
    if (!isSupported) return;
    final now = DateTime.now();
    final upcoming = notifications
        .where((n) => n.scheduledAt.isAfter(now))
        .take(NotificationPlanner.maxPending)
        .toList();
    final pending = await _plugin.pendingNotificationRequests();
    final ids = upcoming.map((n) => n.id).toSet();
    // Remove obsolete entries first to keep the iOS pending count below 64.
    // Keep still-valid alarms in place if an individual replacement fails.
    for (final old in pending) {
      if (!ids.contains(old.id) &&
          !retainDueIds.contains(old.id) &&
          old.id != NotificationPlanner.baseId + 100) {
        await _plugin.cancel(id: old.id);
      }
    }
    Object? firstFailure;
    final scheduled = <PlannedNotification>[];
    for (final item in upcoming) {
      try {
        await _scheduleOne(item);
        scheduled.add(item);
      } catch (error) {
        firstFailure ??= error;
      }
    }
    _lastScheduled = List.unmodifiable(scheduled);
    if (firstFailure != null) {
      throw StateError('Reminder scheduling failed: $firstFailure');
    }
  }

  @override
  Future<void> scheduleTest(PlannedNotification notification) async {
    if (!isSupported) {
      throw UnsupportedError('Device notifications require Android or iOS.');
    }
    await _scheduleOne(notification);
  }

  @override
  Future<void> showNow(PlannedNotification notification) async {
    if (!isSupported) {
      throw UnsupportedError('Device notifications require Android or iOS.');
    }
    await _plugin.show(
      id: notification.id,
      title: notification.title,
      body: notification.body,
      notificationDetails: _detailsFor(notification),
      payload: notification.payload.encode(),
    );
  }
}
