import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';
import 'package:workmanager/workmanager.dart';
import 'package:sqlite3/sqlite3.dart';

import '../app_localizations.dart';
import '../content_catalog.dart';
import 'atma_calendar_service.dart';
import 'content_release_service.dart';
import 'notification_planner.dart';
import 'notification_service.dart';

/// Replenishes OS alarms without launching the UI, authentication or a network
/// connection. WorkManager/BGTaskScheduler owns this callback after process exit.
@pragma('vm:entry-point')
void notificationBackgroundDispatcher() {
  Workmanager().executeTask((task, input) async {
    WidgetsFlutterBinding.ensureInitialized();
    try {
      await NotificationBackgroundService.replenish();
      return true;
    } catch (error) {
      debugPrint('Background reminder refresh failed: $error');
      return false; // Android retries; already queued alarms remain available.
    }
  });
}

abstract final class NotificationBackgroundService {
  static const taskName = 'com.atmadeep.atmadeep.reminders';
  static bool _registered = false;
  static Future<void> _tail = Future.value();

  static Future<void> register() async {
    if (_registered) return;
    await Workmanager().initialize(notificationBackgroundDispatcher);
    await Workmanager().registerPeriodicTask(
      taskName,
      taskName,
      frequency: const Duration(hours: 12),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
    );
    _registered = true;
  }

  /// SQLite's writer lock serializes separate Flutter engines and processes.
  /// Dart File.lock is process-scoped on Android/iOS, so it cannot protect two
  /// isolates in the same process. A crashed worker releases this lock safely.
  static Future<T> _locked<T>(Future<T> Function(File file) action) async {
    final previous = _tail;
    final done = previous.catchError((Object _) {}).then<T>((_) async {
      final directory = await getApplicationSupportDirectory();
      final database = sqlite3.open('${directory.path}/reminders_lock.sqlite');
      var acquired = false;
      final deadline = DateTime.now().add(const Duration(seconds: 30));
      try {
        database.execute('PRAGMA busy_timeout = 0');
        while (!acquired) {
          try {
            database.execute('BEGIN IMMEDIATE');
            acquired = true;
          } on SqliteException catch (error) {
            if ((error.resultCode != 5 && error.resultCode != 6) ||
                DateTime.now().isAfter(deadline)) {
              rethrow;
            }
            // Await instead of blocking the UI isolate while a worker schedules.
            await Future<void>.delayed(const Duration(milliseconds: 50));
          }
        }
        return await action(File('${directory.path}/reminders_v2.json'));
      } finally {
        if (acquired) database.execute('ROLLBACK');
        database.close();
      }
    });
    _tail = done.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return done;
  }

  static Future<Map<String, dynamic>> _read(File file) async {
    if (!await file.exists()) return {};
    try {
      return Map<String, dynamic>.from(
        jsonDecode(await file.readAsString()) as Map,
      );
    } on FormatException {
      return {};
    }
  }

  static Future<void> _write(File file, Map<String, dynamic> state) async {
    final temporary = File('${file.path}.tmp');
    await temporary.writeAsString(jsonEncode(state), flush: true);
    await temporary.rename(file.path);
  }

  static Map<String, dynamic> _entry(RecentNotificationItem n) => {
    'id': n.id,
    'title': n.title,
    'body': n.body,
    'at': n.timestamp.toIso8601String(),
    'payload': n.payload.encode(),
  };

  static RecentNotificationItem? decodeEntry(dynamic raw) {
    if (raw is! Map) return null;
    final payload = NotificationPayload.decode(raw['payload'] as String?);
    final at = DateTime.tryParse(raw['at'] as String? ?? '');
    if (payload == null ||
        at == null ||
        raw['id'] is! String ||
        raw['title'] is! String ||
        raw['body'] is! String) {
      return null;
    }
    return RecentNotificationItem(
      id: raw['id'] as String,
      title: raw['title'] as String,
      body: raw['body'] as String,
      timestamp: at,
      payload: payload,
    );
  }

  static List<RecentNotificationItem> _history(
    Map<String, dynamic> state,
    NotificationSettings settings,
    NotificationContextSnapshot ctx,
  ) {
    final items = <String, RecentNotificationItem>{};
    for (final raw in [
      ...?state['history'] as List?,
      ...?state['agenda'] as List?,
    ]) {
      final item = decodeEntry(raw);
      if (item != null &&
          !item.timestamp.isAfter(ctx.now) &&
          item.timestamp.isAfter(ctx.now.subtract(const Duration(days: 14)))) {
        items[item.id] = item;
      }
    }
    for (final item in NotificationPlanner.buildRecentInbox(
      settings.copyWith(enabled: true),
      ctx,
    )) {
      items.putIfAbsent(item.id, () => item);
    }
    return (items.values.toList()
          ..sort((a, b) => b.timestamp.compareTo(a.timestamp)))
        .take(100)
        .toList();
  }

  static Future<List<RecentNotificationItem>> synchronize(
    NotificationSettings settings,
    NotificationContextSnapshot ctx,
    List<PlannedNotification> planned,
    AppNotificationGateway gateway,
  ) async {
    // Persist preferences before touching OS alarms, so a killed foreground
    // refresh is repaired using the newest settings on the next worker run.
    final history = await _locked((file) async {
      final state = await _read(file);
      final history = _history(state, settings, ctx);
      final next = <String, dynamic>{
        'settings': settings.toJson(),
        'context': encodeContext(ctx),
        'history': history.map(_entry).toList(),
        'agenda': planned
            .map(
              (n) => _entry(
                RecentNotificationItem(
                  id: 'scheduled_${n.id}',
                  title: n.title,
                  body: n.body,
                  timestamp: n.scheduledAt,
                  payload: n.payload,
                ),
              ),
            )
            .toList(),
      };
      await _write(file, next);
      if (settings.enabled && settings.hasAnyCategoryEnabled) {
        await gateway.syncSchedule(
          planned,
          retainDueIds: NotificationPlanner.retainDueIds(settings, ctx),
        );
      } else {
        await gateway.cancelAllScheduled();
      }
      return history;
    });
    await register();
    return history;
  }

  static Map<String, dynamic> encodeContext(NotificationContextSnapshot ctx) =>
      {
        'at': ctx.now.toIso8601String(),
        'ui': ctx.uiLanguage.name,
        'reading': ctx.readingLanguage.name,
        'authenticated': ctx.isAuthenticated,
        'offline': ctx.isOffline,
        'lastScripture': ctx.lastScriptureId,
        'positions': ctx.positions,
        'positionTimes': ctx.positionTimestamps,
        'streak': ctx.streakCount,
        'visited': ctx.visitedToday,
        'claimed': ctx.claimedToday,
        'quiz': ctx.quizTodayComplete,
        'sankalpa': ctx.incompleteSankalpaTitles,
        'sadhana': ctx.sadhanaDoneTodayIds.toList(),
        'salt': ctx.deviceSalt,
        'culturalRegion': ctx.culturalRegion.code,
      };

  /// Day-specific completion data must expire at local midnight. A worker
  /// never claims that a stale streak or vow is still current.
  static NotificationContextSnapshot restoreContext(
    Map<String, dynamic> data,
    ContentCatalog catalog,
    DateTime now,
  ) {
    final saved = DateTime.tryParse(data['at'] as String? ?? '')?.toLocal();
    final sameDay =
        saved != null &&
        saved.year == now.year &&
        saved.month == now.month &&
        saved.day == now.day;
    AppLanguage language(String key) => AppLanguage.values.firstWhere(
      (l) => l.name == data[key],
      orElse: () => AppLanguage.english,
    );
    return NotificationContextSnapshot(
      now: now,
      uiLanguage: language('ui'),
      readingLanguage: language('reading'),
      isAuthenticated: data['authenticated'] == true,
      isOffline: data['offline'] == true,
      catalog: catalog,
      lastScriptureId: data['lastScripture'] as String? ?? '',
      positions: Map<String, String>.from(data['positions'] as Map? ?? {}),
      positionTimestamps: Map<String, int>.from(
        data['positionTimes'] as Map? ?? {},
      ),
      streakCount: sameDay ? data['streak'] as int? ?? 0 : 0,
      visitedToday: sameDay && data['visited'] == true,
      claimedToday: sameDay && data['claimed'] == true,
      quizTodayComplete: sameDay && data['quiz'] == true,
      incompleteSankalpaTitles: sameDay
          ? List<String>.from(data['sankalpa'] as List? ?? [])
          : [],
      sadhanaDoneTodayIds: sameDay
          ? Set<String>.from(data['sadhana'] as List? ?? [])
          : {},
      deviceSalt: data['salt'] as int? ?? 0,
      culturalRegion: CulturalRegion.fromCode(
        data['culturalRegion'] as String?,
      ),
    );
  }

  static Future<void> replenish() => _locked((file) async {
    final state = await _read(file);
    if (state['settings'] is! Map || state['context'] is! Map) return;
    final settings = NotificationSettings.fromJson(
      Map<String, dynamic>.from(state['settings'] as Map),
    );
    final gateway = NotificationService.instance;
    await gateway.initialize(onTap: (_) {});
    if (!settings.enabled || !settings.hasAnyCategoryEnabled) {
      await gateway.cancelAllScheduled();
      return;
    }
    final content = ContentReleaseService();
    final catalog = await content.load();
    content.dispose();
    final ctx = restoreContext(
      Map<String, dynamic>.from(state['context'] as Map),
      catalog,
      DateTime.now(),
    );
    final plan = NotificationPlanner.planUpcoming(settings, ctx);
    state['history'] = _history(state, settings, ctx).map(_entry).toList();
    state['agenda'] = plan
        .map(
          (n) => _entry(
            RecentNotificationItem(
              id: 'scheduled_${n.id}',
              title: n.title,
              body: n.body,
              timestamp: n.scheduledAt,
              payload: n.payload,
            ),
          ),
        )
        .toList();
    await _write(file, state);
    await gateway.syncSchedule(
      plan,
      retainDueIds: NotificationPlanner.retainDueIds(settings, ctx),
    );
  });
}
