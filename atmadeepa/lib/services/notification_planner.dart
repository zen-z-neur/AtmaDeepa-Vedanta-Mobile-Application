import 'dart:convert';
import 'dart:math';

import '../app_localizations.dart';
import '../content_catalog.dart';
import '../quiz/daily_quiz_service.dart';
import 'atma_calendar_repository.dart';
import 'atma_calendar_service.dart';
import 'daily_shloka_service.dart';
import 'nepali_date_service.dart';
import 'sadhana_practices_data.dart';
import 'vedantic_concepts_data.dart';

/// Frequency of optional smart nudges. Explicit daily reminders always run.
enum NotificationCadence {
  /// Organic, sparse rhythm (~3-4x/week). Skips days deliberately so each
  /// reminder feels intentional rather than routine.
  minimal('minimal', 'Minimal (Organic)'),

  /// Quiet, rare rhythm (~1-2x/week).
  calm('calm', 'Calm & Rare'),

  /// Two optional nudges per day, alongside enabled daily reminders.
  daily('daily', 'Daily Rhythm');

  const NotificationCadence(this.id, this.label);
  final String id;
  final String label;

  static NotificationCadence fromId(String? id) => NotificationCadence.values
      .firstWhere((v) => v.id == id, orElse: () => NotificationCadence.minimal);
}

/// Preferred time window for contemplative reminders.
enum NotificationWindow {
  varied('varied', 'Varied Rhythm'),
  morning('morning', 'Morning Dawn'),
  midday('midday', 'Midday Pause'),
  evening('evening', 'Evening Dusk');

  const NotificationWindow(this.id, this.label);
  final String id;
  final String label;

  static NotificationWindow fromId(String? id) => NotificationWindow.values
      .firstWhere((v) => v.id == id, orElse: () => NotificationWindow.varied);
}

/// Genuine notification types grounded in real app state and content.
enum NotificationKind {
  dawnShloka,
  middayPause,
  eveningSadhana,
  weeklyReview,
  smartNudge,
  milestoneFlame,
  calendarReflection,
  // Backward compatibility aliases
  dailyShloka,
  continueReading,
  streakFlame,
  dailyQuiz,
  sankalpa,
  sadhana,
  conceptSpark,
}

/// Deep-link payload carried by every system notification so tapping it
/// opens the exact corresponding screen in AtmaDeepa.
class NotificationPayload {
  const NotificationPayload({
    required this.kind,
    required this.destination,
    this.id,
    this.scriptureId,
  });

  final NotificationKind kind;
  final String destination;
  final String? id;
  final String? scriptureId;

  String encode() => jsonEncode({
    'kind': kind.name,
    'destination': destination,
    if (id != null) 'id': id,
    if (scriptureId != null) 'scriptureId': scriptureId,
  });

  static NotificationPayload? decode(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final kindName = decoded['kind'] as String?;
      final destination = decoded['destination'] as String?;
      if (destination == null || destination.isEmpty) return null;
      final kind = NotificationKind.values.firstWhere(
        (k) => k.name == kindName,
        orElse: () => NotificationKind.dailyShloka,
      );
      return NotificationPayload(
        kind: kind,
        destination: destination,
        id: decoded['id'] as String?,
        scriptureId: decoded['scriptureId'] as String?,
      );
    } catch (_) {
      return null;
    }
  }
}

/// Persisted seeker notification preferences.
class NotificationSettings {
  const NotificationSettings({
    this.enabled = true,
    this.cadence = NotificationCadence.daily,
    this.preferredWindow = NotificationWindow.varied,
    bool? dawnContemplationEnabled,
    bool? middayPauseEnabled,
    bool? eveningSadhanaEnabled,
    bool? weeklyReviewEnabled,
    bool? smartNudgesEnabled,
    bool? milestonesEnabled,
    this.dawnMinute = 390,
    this.middayMinute = 750,
    this.eveningMinute = 1110,
    this.calendarRemindersEnabled = true,
    this.quietHoursEnabled = true,
    this.quietStartHour = 21,
    this.quietEndHour = 6,
    this.hasPromptedPermission = false,
    bool? dailyShlokaEnabled,
    bool? continueReadingEnabled,
    bool? practiceAndStreakEnabled,
    bool? inquiryAndQuizEnabled,
  }) : dawnContemplationEnabled =
           dawnContemplationEnabled ?? dailyShlokaEnabled ?? true,
       middayPauseEnabled = middayPauseEnabled ?? inquiryAndQuizEnabled ?? true,
       eveningSadhanaEnabled =
           eveningSadhanaEnabled ?? practiceAndStreakEnabled ?? true,
       weeklyReviewEnabled =
           weeklyReviewEnabled ?? practiceAndStreakEnabled ?? true,
       smartNudgesEnabled =
           smartNudgesEnabled ?? continueReadingEnabled ?? true,
       milestonesEnabled =
           milestonesEnabled ?? practiceAndStreakEnabled ?? true;

  final bool enabled;
  final NotificationCadence cadence;
  final NotificationWindow preferredWindow;
  final bool dawnContemplationEnabled;
  final bool middayPauseEnabled;
  final bool eveningSadhanaEnabled;
  final bool weeklyReviewEnabled;
  final bool smartNudgesEnabled;
  final bool milestonesEnabled;
  final int dawnMinute;
  final int middayMinute;
  final int eveningMinute;
  final bool calendarRemindersEnabled;
  final bool quietHoursEnabled;
  final int quietStartHour;
  final int quietEndHour;
  final bool hasPromptedPermission;

  /// Backward-compatible getters mapping to the new Kayleo-style categories.
  bool get dailyShlokaEnabled => dawnContemplationEnabled;
  bool get continueReadingEnabled => smartNudgesEnabled;
  bool get practiceAndStreakEnabled => eveningSadhanaEnabled;
  bool get inquiryAndQuizEnabled => middayPauseEnabled;

  bool get hasAnyCategoryEnabled =>
      dawnContemplationEnabled ||
      middayPauseEnabled ||
      eveningSadhanaEnabled ||
      weeklyReviewEnabled ||
      smartNudgesEnabled ||
      milestonesEnabled ||
      calendarRemindersEnabled;

  NotificationSettings copyWith({
    bool? enabled,
    NotificationCadence? cadence,
    NotificationWindow? preferredWindow,
    bool? dawnContemplationEnabled,
    bool? middayPauseEnabled,
    bool? eveningSadhanaEnabled,
    bool? weeklyReviewEnabled,
    bool? smartNudgesEnabled,
    bool? milestonesEnabled,
    int? dawnMinute,
    int? middayMinute,
    int? eveningMinute,
    bool? calendarRemindersEnabled,
    bool? quietHoursEnabled,
    bool? dailyShlokaEnabled,
    bool? continueReadingEnabled,
    bool? practiceAndStreakEnabled,
    bool? inquiryAndQuizEnabled,
    int? quietStartHour,
    int? quietEndHour,
    bool? hasPromptedPermission,
  }) => NotificationSettings(
    enabled: enabled ?? this.enabled,
    cadence: cadence ?? this.cadence,
    preferredWindow: preferredWindow ?? this.preferredWindow,
    dawnContemplationEnabled:
        dawnContemplationEnabled ??
        dailyShlokaEnabled ??
        this.dawnContemplationEnabled,
    middayPauseEnabled:
        middayPauseEnabled ?? inquiryAndQuizEnabled ?? this.middayPauseEnabled,
    eveningSadhanaEnabled:
        eveningSadhanaEnabled ??
        practiceAndStreakEnabled ??
        this.eveningSadhanaEnabled,
    weeklyReviewEnabled: weeklyReviewEnabled ?? this.weeklyReviewEnabled,
    smartNudgesEnabled:
        smartNudgesEnabled ?? continueReadingEnabled ?? this.smartNudgesEnabled,
    milestonesEnabled: milestonesEnabled ?? this.milestonesEnabled,
    dawnMinute: (dawnMinute ?? this.dawnMinute).clamp(0, 1439),
    middayMinute: (middayMinute ?? this.middayMinute).clamp(0, 1439),
    eveningMinute: (eveningMinute ?? this.eveningMinute).clamp(0, 1439),
    calendarRemindersEnabled:
        calendarRemindersEnabled ?? this.calendarRemindersEnabled,
    quietHoursEnabled: quietHoursEnabled ?? this.quietHoursEnabled,
    quietStartHour: (quietStartHour ?? this.quietStartHour).clamp(0, 23),
    quietEndHour: (quietEndHour ?? this.quietEndHour).clamp(0, 23),
    hasPromptedPermission: hasPromptedPermission ?? this.hasPromptedPermission,
  );

  Map<String, dynamic> toJson() => {
    'schemaVersion': 2,
    'enabled': enabled,
    'cadence': cadence.id,
    'preferredWindow': preferredWindow.id,
    'dawnContemplationEnabled': dawnContemplationEnabled,
    'middayPauseEnabled': middayPauseEnabled,
    'eveningSadhanaEnabled': eveningSadhanaEnabled,
    'weeklyReviewEnabled': weeklyReviewEnabled,
    'smartNudgesEnabled': smartNudgesEnabled,
    'milestonesEnabled': milestonesEnabled,
    'dawnMinute': dawnMinute,
    'middayMinute': middayMinute,
    'eveningMinute': eveningMinute,
    'calendarRemindersEnabled': calendarRemindersEnabled,
    'quietHoursEnabled': quietHoursEnabled,
    'dailyShlokaEnabled': dawnContemplationEnabled,
    'continueReadingEnabled': smartNudgesEnabled,
    'practiceAndStreakEnabled': eveningSadhanaEnabled,
    'inquiryAndQuizEnabled': middayPauseEnabled,
    'quietStartHour': quietStartHour,
    'quietEndHour': quietEndHour,
    'hasPromptedPermission': hasPromptedPermission,
  };

  factory NotificationSettings.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const NotificationSettings();
    final qStart = (json['quietStartHour'] as num?)?.toInt();
    final qEnd = (json['quietEndHour'] as num?)?.toInt();
    return NotificationSettings(
      enabled: json['enabled'] is bool ? json['enabled'] as bool : true,
      cadence: json['schemaVersion'] == 2
          ? NotificationCadence.fromId(json['cadence'] as String?)
          : NotificationCadence.daily,
      preferredWindow: NotificationWindow.fromId(
        json['preferredWindow'] as String?,
      ),
      dawnContemplationEnabled: json['dawnContemplationEnabled'] is bool
          ? json['dawnContemplationEnabled'] as bool
          : (json['dailyShlokaEnabled'] is bool
                ? json['dailyShlokaEnabled'] as bool
                : true),
      middayPauseEnabled: json['middayPauseEnabled'] is bool
          ? json['middayPauseEnabled'] as bool
          : (json['inquiryAndQuizEnabled'] is bool
                ? json['inquiryAndQuizEnabled'] as bool
                : true),
      eveningSadhanaEnabled: json['eveningSadhanaEnabled'] is bool
          ? json['eveningSadhanaEnabled'] as bool
          : (json['practiceAndStreakEnabled'] is bool
                ? json['practiceAndStreakEnabled'] as bool
                : true),
      weeklyReviewEnabled: json['weeklyReviewEnabled'] is bool
          ? json['weeklyReviewEnabled'] as bool
          : true,
      smartNudgesEnabled: json['smartNudgesEnabled'] is bool
          ? json['smartNudgesEnabled'] as bool
          : (json['continueReadingEnabled'] is bool
                ? json['continueReadingEnabled'] as bool
                : true),
      milestonesEnabled: json['milestonesEnabled'] is bool
          ? json['milestonesEnabled'] as bool
          : true,
      dawnMinute: ((json['dawnMinute'] as num?)?.toInt() ?? 390).clamp(0, 1439),
      middayMinute: ((json['middayMinute'] as num?)?.toInt() ?? 750).clamp(
        0,
        1439,
      ),
      eveningMinute: ((json['eveningMinute'] as num?)?.toInt() ?? 1110).clamp(
        0,
        1439,
      ),
      calendarRemindersEnabled: json['calendarRemindersEnabled'] != false,
      quietHoursEnabled: json['quietHoursEnabled'] is bool
          ? json['quietHoursEnabled'] as bool
          : true,
      quietStartHour: qStart != null ? qStart.clamp(0, 23) : 21,
      quietEndHour: qEnd == null || (json['schemaVersion'] != 2 && qEnd == 8)
          ? 6
          : qEnd.clamp(0, 23),
      hasPromptedPermission: json['hasPromptedPermission'] == true,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NotificationSettings &&
          enabled == other.enabled &&
          cadence == other.cadence &&
          preferredWindow == other.preferredWindow &&
          dawnContemplationEnabled == other.dawnContemplationEnabled &&
          middayPauseEnabled == other.middayPauseEnabled &&
          eveningSadhanaEnabled == other.eveningSadhanaEnabled &&
          weeklyReviewEnabled == other.weeklyReviewEnabled &&
          smartNudgesEnabled == other.smartNudgesEnabled &&
          milestonesEnabled == other.milestonesEnabled &&
          dawnMinute == other.dawnMinute &&
          middayMinute == other.middayMinute &&
          eveningMinute == other.eveningMinute &&
          calendarRemindersEnabled == other.calendarRemindersEnabled &&
          quietHoursEnabled == other.quietHoursEnabled &&
          quietStartHour == other.quietStartHour &&
          quietEndHour == other.quietEndHour &&
          hasPromptedPermission == other.hasPromptedPermission;

  @override
  int get hashCode => Object.hash(
    enabled,
    cadence,
    preferredWindow,
    dawnContemplationEnabled,
    middayPauseEnabled,
    eveningSadhanaEnabled,
    weeklyReviewEnabled,
    smartNudgesEnabled,
    milestonesEnabled,
    dawnMinute,
    middayMinute,
    eveningMinute,
    calendarRemindersEnabled,
    quietHoursEnabled,
    quietStartHour,
    quietEndHour,
    hasPromptedPermission,
  );
}

/// A single scheduled local notification ready to hand to the OS scheduler.
class PlannedNotification {
  const PlannedNotification({
    required this.id,
    required this.scheduledAt,
    required this.kind,
    required this.channelId,
    required this.channelName,
    required this.channelDescription,
    required this.title,
    required this.body,
    required this.payload,
    this.expandedBody,
  });

  final int id;
  final DateTime scheduledAt;
  final NotificationKind kind;
  final String channelId;
  final String channelName;
  final String channelDescription;
  final String title;
  final String body;
  final String? expandedBody;
  final NotificationPayload payload;
}

/// A single item shown in the minimal recent notifications popup panel.
class RecentNotificationItem {
  const RecentNotificationItem({
    required this.id,
    required this.title,
    required this.body,
    required this.timestamp,
    required this.payload,
  });

  final String id;
  final String title;
  final String body;
  final DateTime timestamp;
  final NotificationPayload payload;
}

/// Snapshot of real application state used to generate only genuine reminders.
class NotificationContextSnapshot {
  const NotificationContextSnapshot({
    required this.now,
    required this.uiLanguage,
    required this.readingLanguage,
    required this.isAuthenticated,
    required this.isOffline,
    required this.catalog,
    required this.lastScriptureId,
    required this.positions,
    required this.positionTimestamps,
    required this.streakCount,
    required this.visitedToday,
    required this.claimedToday,
    required this.quizTodayComplete,
    required this.incompleteSankalpaTitles,
    required this.sadhanaDoneTodayIds,
    required this.deviceSalt,
  });

  final DateTime now;
  final AppLanguage uiLanguage;
  final AppLanguage readingLanguage;
  final bool isAuthenticated;
  final bool isOffline;
  final ContentCatalog catalog;
  final String lastScriptureId;
  final Map<String, String> positions;
  final Map<String, int> positionTimestamps;
  final int streakCount;
  final bool visitedToday;
  final bool claimedToday;
  final bool quizTodayComplete;
  final List<String> incompleteSankalpaTitles;
  final Set<String> sadhanaDoneTodayIds;
  final int deviceSalt;

  bool get isRestricted => !isAuthenticated || isOffline;
}

/// Shared daily agenda for the device scheduler and the in-app inbox.
/// Stable date/category IDs keep refreshes idempotent. Opening the app never
/// suppresses a whole day; only completed, state-dependent tasks are omitted.
abstract final class NotificationPlanner {
  static const int baseId = 4100;
  static const int maxHorizonDays = 30;
  static const int maxPending = 60; // Leave room below iOS's 64-request limit.
  static const String channelContemplationId = 'atmadeepa_contemplation';
  static const String channelPracticeId = 'atmadeepa_practice';
  static const String channelInquiryId = 'atmadeepa_inquiry';
  static const String channelCalendarId = 'atmadeepa_calendar';

  static List<PlannedNotification> planUpcoming(
    NotificationSettings settings,
    NotificationContextSnapshot ctx, {
    int horizonDays = 14,
    bool includePast = false,
  }) {
    if (!settings.enabled ||
        !settings.hasAnyCategoryEnabled ||
        ctx.catalog.passages.isEmpty) {
      return const [];
    }
    final results = <PlannedNotification>[];
    for (
      var dayOffset = 0;
      dayOffset < horizonDays.clamp(1, maxHorizonDays);
      dayOffset++
    ) {
      final date = DateTime(
        ctx.now.year,
        ctx.now.month,
        ctx.now.day + dayOffset,
      );
      final day = DateTime.utc(
        date.year,
        date.month,
        date.day,
      ).difference(DateTime.utc(2020)).inDays;
      void add(NotificationKind kind, int hour, int minute, int slot) {
        var time = DateTime(date.year, date.month, date.day, hour, minute);
        // Move a morning cue to the end of silence. Evening cues inside quiet
        // hours are skipped instead of arriving as a burst the next morning.
        if (_isInQuietHours(
          time.hour,
          settings.quietStartHour,
          settings.quietEndHour,
          enabled: settings.quietHoursEnabled,
        )) {
          if (time.hour < settings.quietEndHour) {
            time = DateTime(
              date.year,
              date.month,
              date.day,
              settings.quietEndHour,
            );
          } else {
            return;
          }
        }
        if (!includePast && !time.isAfter(ctx.now)) return;
        if (results.any(
          (n) => n.scheduledAt.difference(time).inMinutes.abs() < 30,
        )) {
          return;
        }
        final item = _buildNotification(
          id: baseId + day * 16 + slot,
          scheduledAt: time,
          kind: kind,
          targetDate: date,
          ctx: ctx,
        );
        if (item != null) results.add(item);
      }

      if (settings.dawnContemplationEnabled) {
        add(
          NotificationKind.dailyShloka,
          settings.dawnMinute ~/ 60,
          settings.dawnMinute % 60,
          0,
        );
      }
      if (settings.middayPauseEnabled && !ctx.isRestricted) {
        add(
          NotificationKind.middayPause,
          settings.middayMinute ~/ 60,
          settings.middayMinute % 60,
          1,
        );
      }
      if (settings.weeklyReviewEnabled &&
          date.weekday == DateTime.sunday &&
          !ctx.isRestricted) {
        add(NotificationKind.weeklyReview, 18, 0, 3);
      } else if (settings.eveningSadhanaEnabled &&
          !ctx.isRestricted &&
          (dayOffset > 0 ||
              !ctx.sadhanaDoneTodayIds.contains(
                SadhanaPracticesData.dailyPracticeFor(date).id,
              ))) {
        add(
          NotificationKind.eveningSadhana,
          settings.eveningMinute ~/ 60,
          settings.eveningMinute % 60,
          2,
        );
      }
      if (settings.calendarRemindersEnabled && calendarOccasion(date) != null) {
        add(NotificationKind.calendarReflection, 9, 30, 4);
      }
      if (settings.smartNudgesEnabled) {
        final nudgeDay = switch (settings.cadence) {
          NotificationCadence.daily => true,
          NotificationCadence.minimal => date.weekday % 2 == 1,
          NotificationCadence.calm =>
            date.weekday == DateTime.tuesday ||
                date.weekday == DateTime.saturday,
        };
        if (nudgeDay) {
          final rng = Random(_daySeed(date, ctx.deviceSalt));
          if (_hasPausedScriptureThread(
            ctx,
            ignoreTimeThreshold: dayOffset > 0,
          )) {
            add(NotificationKind.continueReading, 10, 10 + rng.nextInt(25), 5);
          } else if (!ctx.isRestricted) {
            add(NotificationKind.conceptSpark, 10, 10 + rng.nextInt(25), 5);
          }
          if (!ctx.isRestricted && (dayOffset > 0 || !ctx.quizTodayComplete)) {
            add(NotificationKind.dailyQuiz, 16, 10 + rng.nextInt(25), 6);
          }
        }
      }
      // Never project today's streak count or incomplete vows into future days.
      if (dayOffset == 0 &&
          settings.milestonesEnabled &&
          !ctx.isRestricted &&
          ctx.streakCount >= 2 &&
          !ctx.claimedToday) {
        add(NotificationKind.streakFlame, 19, 30, 7);
      }
    }
    results.sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    return includePast ? results : results.take(maxPending).toList();
  }

  /// Android can deliver inexact alarms after their requested minute. A UI
  /// refresh must not cancel a due alarm while the OS is still batching it.
  static Set<int> retainDueIds(
    NotificationSettings settings,
    NotificationContextSnapshot ctx,
  ) => planUpcoming(settings, ctx, horizonDays: 1, includePast: true)
      .where(
        (n) =>
            !n.scheduledAt.isAfter(ctx.now) &&
            n.scheduledAt.isAfter(ctx.now.subtract(const Duration(hours: 1))),
      )
      .map((n) => n.id)
      .toSet();

  /// Resolves cultural & scriptural occasions (including early reminders) and
  /// user personal calendar events from [AtmaCalendarRepository], falling back
  /// to fixed Gregorian observances.
  static String? calendarOccasion(DateTime date) {
    final snap = AtmaCalendarService.snapshotFor(date);
    final repo = AtmaCalendarRepository.instance;
    final todayEvents = repo.eventsOn(snap).where((e) => e.notifyPhone).toList();
    if (todayEvents.isNotEmpty) {
      return todayEvents.first.titleEn;
    }
    final early = repo
        .activeEarlyReminders(fromDate: date)
        .where((o) => o.event.notifyPhone)
        .toList();
    if (early.isNotEmpty) {
      return early.first.event.titleEn;
    }
    final userUpcoming = repo
        .upcomingUserEvents(fromDate: date, horizonDays: 7)
        .where(
          (u) =>
              u.event.reminderEnabled &&
              (u.isOngoing ||
                  (u.event.earlyReminderDays > 0 &&
                      u.daysUntil <= u.event.earlyReminderDays)),
        )
        .toList();
    if (userUpcoming.isNotEmpty) {
      return userUpcoming.first.event.title;
    }
    if (date.month == 1 && date.day == 1) {
      return 'A new year, a clear intention';
    }
    if (date.month == 6 && date.day == 21) return 'International Day of Yoga';
    if (date.month == 9 && date.day == 21) return 'International Day of Peace';
    if (date.month == 12 && date.day == 21) return 'World Meditation Day';
    if (date.day == 1) return 'A new month of practice';
    return null;
  }

  /// Generates a genuine preview notification using today's live state so the
  /// seeker can experience it in their notification panel immediately.
  static PlannedNotification buildSample(
    NotificationSettings settings,
    NotificationContextSnapshot ctx,
  ) {
    return _buildDailyShloka(
      id: baseId + 99,
      scheduledAt: ctx.now,
      targetDate: ctx.now,
      ctx: ctx,
    )!;
  }

  /// The same agenda as device alerts, only after each reminder becomes due.
  static List<RecentNotificationItem> buildRecentInbox(
    NotificationSettings settings,
    NotificationContextSnapshot ctx,
  ) {
    final items = <RecentNotificationItem>[
      ...planUpcoming(settings, ctx, horizonDays: 1, includePast: true)
          .where((n) => !n.scheduledAt.isAfter(ctx.now))
          .map(
            (n) => RecentNotificationItem(
              id: 'scheduled_${n.id}',
              title: n.title,
              body: n.body,
              timestamp: n.scheduledAt,
              payload: n.payload,
            ),
          ),
    ];

    // Surface active & early-reminder cultural/scriptural occasions + user
    // personal calendar events immediately in the in-app notification inbox.
    if (settings.calendarRemindersEnabled) {
      final today = AtmaCalendarService.dateOnly(ctx.now);
      final todaySnap = AtmaCalendarService.snapshotFor(today);
      final repo = AtmaCalendarRepository.instance;
      final seenCalIds = <String>{};

      for (final ev in repo.eventsOn(todaySnap)) {
        if (!ev.notifyInApp) continue;
        final id = 'cal_today_${ev.id}_${todaySnap.isoDate}';
        if (!seenCalIds.add(id)) continue;
        final scId = ev.recommendedScriptureIds.isNotEmpty
            ? ev.recommendedScriptureIds.first
            : null;
        items.add(
          RecentNotificationItem(
            id: id,
            title: ev.titleFor(ctx.uiLanguage),
            body: ev.homeHeadlineFor(ctx.uiLanguage).isNotEmpty
                ? ev.homeHeadlineFor(ctx.uiLanguage)
                : ev.descriptionFor(ctx.uiLanguage),
            timestamp: DateTime(today.year, today.month, today.day, 6, 0),
            payload: NotificationPayload(
              kind: NotificationKind.calendarReflection,
              destination: scId != null ? 'scripture' : 'calendar',
              id: scId,
              scriptureId: scId,
            ),
          ),
        );
      }

      for (final occ in repo.activeEarlyReminders(fromDate: today)) {
        final ev = occ.event;
        if (!ev.notifyInApp) continue;
        final id = 'cal_early_${ev.id}_${todaySnap.isoDate}';
        if (!seenCalIds.add(id)) continue;
        final scId = ev.recommendedScriptureIds.isNotEmpty
            ? ev.recommendedScriptureIds.first
            : null;
        final prefix = switch (ctx.uiLanguage) {
          AppLanguage.english =>
            occ.daysUntil == 1 ? 'Tomorrow' : 'In ${occ.daysUntil} days',
          AppLanguage.hindi =>
            occ.daysUntil == 1
                ? 'कल'
                : '${NepaliDateService.toDevanagariDigits('${occ.daysUntil}')} दिन में',
          AppLanguage.nepali =>
            occ.daysUntil == 1
                ? 'भोलि'
                : '${NepaliDateService.toDevanagariDigits('${occ.daysUntil}')} दिनमा',
        };
        items.add(
          RecentNotificationItem(
            id: id,
            title: '$prefix · ${ev.titleFor(ctx.uiLanguage)}',
            body: ev.earlyReminderFor(ctx.uiLanguage),
            timestamp: DateTime(today.year, today.month, today.day, 6, 5),
            payload: NotificationPayload(
              kind: NotificationKind.calendarReflection,
              destination: scId != null ? 'scripture' : 'calendar',
              id: scId,
              scriptureId: scId,
            ),
          ),
        );
      }

      for (final u in repo.upcomingUserEvents(fromDate: today, horizonDays: 7)) {
        if (!u.event.reminderEnabled) continue;
        final withinWindow =
            u.isOngoing ||
            (u.event.earlyReminderDays > 0 &&
                u.daysUntil <= u.event.earlyReminderDays);
        if (!withinWindow) continue;
        final id = 'user_cal_${u.event.id}_${todaySnap.isoDate}';
        if (!seenCalIds.add(id)) continue;
        final scId = u.event.linkedScriptureId;
        items.add(
          RecentNotificationItem(
            id: id,
            title: u.isOngoing
                ? u.event.title
                : '${u.daysUntil == 1 ? 'Tomorrow' : 'In ${u.daysUntil}d'} · ${u.event.title}',
            body: u.event.notes.isNotEmpty
                ? u.event.notes
                : u.event.typeLabel(ctx.uiLanguage),
            timestamp: DateTime(today.year, today.month, today.day, 6, 10),
            payload: NotificationPayload(
              kind: NotificationKind.calendarReflection,
              destination: scId != null ? 'scripture' : 'calendar',
              id: scId,
              scriptureId: scId,
            ),
          ),
        );
      }
    }

    items.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return items;
  }

  static int _daySeed(DateTime date, int salt) {
    final days = DateTime.utc(
      date.year,
      date.month,
      date.day,
    ).difference(DateTime.utc(2026, 1, 1)).inDays;
    return (days * 2654435761) ^ (salt * 1597334677);
  }

  static bool _isInQuietHours(
    int hour,
    int quietStart,
    int quietEnd, {
    bool enabled = true,
  }) {
    if (!enabled) return false;
    if (quietStart == quietEnd) return false;
    if (quietStart < quietEnd) {
      return hour >= quietStart && hour < quietEnd;
    }
    // Overnight quiet hours (e.g., 21 -> 8).
    return hour >= quietStart || hour < quietEnd;
  }

  static bool _hasPausedScriptureThread(
    NotificationContextSnapshot ctx, {
    bool ignoreTimeThreshold = false,
  }) {
    final verseId = ctx.positions[ctx.lastScriptureId];
    if (verseId == null || verseId.isEmpty) return false;
    final passage = ctx.catalog.findPassage(verseId);
    if (passage == null) return false;
    if (ignoreTimeThreshold) return true;
    final lastTs = ctx.positionTimestamps[ctx.lastScriptureId];
    if (lastTs == null) return true;
    final elapsedHours =
        (ctx.now.millisecondsSinceEpoch - lastTs) / (1000 * 60 * 60);
    return elapsedHours >= 14;
  }

  static PlannedNotification? _buildNotification({
    required int id,
    required DateTime scheduledAt,
    required NotificationKind kind,
    required DateTime targetDate,
    required NotificationContextSnapshot ctx,
  }) => switch (kind) {
    NotificationKind.calendarReflection => _buildCalendar(
      id: id,
      scheduledAt: scheduledAt,
      targetDate: targetDate,
      ctx: ctx,
    ),
    NotificationKind.dawnShloka ||
    NotificationKind.dailyShloka => _buildDailyShloka(
      id: id,
      scheduledAt: scheduledAt,
      targetDate: targetDate,
      ctx: ctx,
    ),
    NotificationKind.middayPause => _buildMiddayPause(
      id: id,
      scheduledAt: scheduledAt,
      targetDate: targetDate,
      ctx: ctx,
    ),
    NotificationKind.eveningSadhana => _buildEveningSadhana(
      id: id,
      scheduledAt: scheduledAt,
      targetDate: targetDate,
      ctx: ctx,
    ),
    NotificationKind.weeklyReview => _buildWeeklyReview(
      id: id,
      scheduledAt: scheduledAt,
      targetDate: targetDate,
      ctx: ctx,
    ),
    NotificationKind.smartNudge => _buildSmartNudge(
      id: id,
      scheduledAt: scheduledAt,
      targetDate: targetDate,
      ctx: ctx,
    ),
    NotificationKind.milestoneFlame => _buildMilestoneFlame(
      id: id,
      scheduledAt: scheduledAt,
      ctx: ctx,
    ),
    NotificationKind.streakFlame => _buildStreakFlame(
      id: id,
      scheduledAt: scheduledAt,
      ctx: ctx,
    ),
    NotificationKind.continueReading => _buildContinueReading(
      id: id,
      scheduledAt: scheduledAt,
      ctx: ctx,
    ),
    NotificationKind.dailyQuiz => _buildDailyQuiz(
      id: id,
      scheduledAt: scheduledAt,
      targetDate: targetDate,
      ctx: ctx,
    ),
    NotificationKind.sankalpa => _buildSankalpa(
      id: id,
      scheduledAt: scheduledAt,
      ctx: ctx,
    ),
    NotificationKind.sadhana => _buildSadhana(
      id: id,
      scheduledAt: scheduledAt,
      targetDate: targetDate,
      ctx: ctx,
    ),
    NotificationKind.conceptSpark => _buildConceptSpark(
      id: id,
      scheduledAt: scheduledAt,
      targetDate: targetDate,
      ctx: ctx,
    ),
  };

  static PlannedNotification _buildCalendar({
    required int id,
    required DateTime scheduledAt,
    required DateTime targetDate,
    required NotificationContextSnapshot ctx,
  }) {
    final snap = AtmaCalendarService.snapshotFor(targetDate);
    final repo = AtmaCalendarRepository.instance;
    final todayEvents = repo.eventsOn(snap).where((e) => e.notifyPhone).toList();
    final earlyEvents = todayEvents.isEmpty
        ? repo
              .activeEarlyReminders(fromDate: targetDate)
              .where((o) => o.event.notifyPhone)
              .toList()
        : const <CalendarOccurrence>[];
    final userEvents = (todayEvents.isEmpty && earlyEvents.isEmpty)
        ? repo
              .upcomingUserEvents(fromDate: targetDate, horizonDays: 7)
              .where(
                (u) =>
                    u.event.reminderEnabled &&
                    (u.isOngoing ||
                        (u.event.earlyReminderDays > 0 &&
                            u.daysUntil <= u.event.earlyReminderDays)),
              )
              .toList()
        : const <({AtmaUserCalendarEvent event, int daysUntil, bool isOngoing})>[];

    if (todayEvents.isNotEmpty) {
      final ev = todayEvents.first;
      final scId = ev.recommendedScriptureIds.isNotEmpty
          ? ev.recommendedScriptureIds.first
          : null;
      return PlannedNotification(
        id: id,
        scheduledAt: scheduledAt,
        kind: NotificationKind.calendarReflection,
        channelId: channelCalendarId,
        channelName: 'Calendar reflections',
        channelDescription: 'Special days and scripture recommendations.',
        title: ev.titleFor(ctx.uiLanguage),
        body: ev.descriptionFor(ctx.uiLanguage).isNotEmpty
            ? ev.descriptionFor(ctx.uiLanguage)
            : ev.subtitleFor(ctx.uiLanguage),
        payload: NotificationPayload(
          kind: NotificationKind.calendarReflection,
          destination: scId != null ? 'scripture' : 'calendar',
          id: scId,
          scriptureId: scId,
        ),
      );
    }

    if (earlyEvents.isNotEmpty) {
      final occ = earlyEvents.first;
      final ev = occ.event;
      final scId = ev.recommendedScriptureIds.isNotEmpty
          ? ev.recommendedScriptureIds.first
          : null;
      final prefix = switch (ctx.uiLanguage) {
        AppLanguage.english =>
          occ.daysUntil == 1 ? 'Tomorrow' : 'In ${occ.daysUntil} days',
        AppLanguage.hindi =>
          occ.daysUntil == 1
              ? 'कल'
              : '${NepaliDateService.toDevanagariDigits('${occ.daysUntil}')} दिन में',
        AppLanguage.nepali =>
          occ.daysUntil == 1
              ? 'भोलि'
              : '${NepaliDateService.toDevanagariDigits('${occ.daysUntil}')} दिनमा',
      };
      return PlannedNotification(
        id: id,
        scheduledAt: scheduledAt,
        kind: NotificationKind.calendarReflection,
        channelId: channelCalendarId,
        channelName: 'Calendar reflections',
        channelDescription: 'Early reminders for sacred scripture occasions.',
        title: '$prefix · ${ev.titleFor(ctx.uiLanguage)}',
        body: ev.earlyReminderFor(ctx.uiLanguage),
        payload: NotificationPayload(
          kind: NotificationKind.calendarReflection,
          destination: scId != null ? 'scripture' : 'calendar',
          id: scId,
          scriptureId: scId,
        ),
      );
    }

    if (userEvents.isNotEmpty) {
      final u = userEvents.first;
      final scId = u.event.linkedScriptureId;
      final title = u.isOngoing
          ? u.event.title
          : '${u.daysUntil == 1 ? 'Tomorrow' : 'In ${u.daysUntil}d'} · ${u.event.title}';
      return PlannedNotification(
        id: id,
        scheduledAt: scheduledAt,
        kind: NotificationKind.calendarReflection,
        channelId: channelCalendarId,
        channelName: 'Calendar reflections',
        channelDescription: 'Personal scripture & vrata reminders.',
        title: title,
        body: u.event.notes.isNotEmpty
            ? u.event.notes
            : u.event.typeLabel(ctx.uiLanguage),
        payload: NotificationPayload(
          kind: NotificationKind.calendarReflection,
          destination: scId != null ? 'scripture' : 'calendar',
          id: scId,
          scriptureId: scId,
        ),
      );
    }

    final verse = DailyShlokaService.getTodaysPassage(
      ctx.catalog,
      date: targetDate,
    );
    final body = switch (ctx.uiLanguage) {
      AppLanguage.english =>
        'Make space for stillness. Read one verse, take three quiet breaths, and carry one kind intention into your day.',
      AppLanguage.hindi =>
        'शान्ति के लिए समय निकालें। एक श्लोक पढ़ें, तीन धीमी साँसें लें और आज के दिन एक शुभ संकल्प अपनाएँ।',
      AppLanguage.nepali =>
        'शान्तिका लागि समय निकाल्नुहोस्। एउटा श्लोक पढ्नुहोस्, तीन पटक बिस्तारै सास लिनुहोस् र आजको दिन एउटा शुभ सङ्कल्प अपनाउनुहोस्।',
    };
    return PlannedNotification(
      id: id,
      scheduledAt: scheduledAt,
      kind: NotificationKind.calendarReflection,
      channelId: channelCalendarId,
      channelName: 'Calendar reflections',
      channelDescription: 'Special days and fresh monthly intentions.',
      title: UiCopy.translate(calendarOccasion(targetDate)!, ctx.uiLanguage),
      body: body,
      payload: NotificationPayload(
        kind: NotificationKind.calendarReflection,
        destination: 'reader',
        id: verse.id,
        scriptureId: verse.scriptureId,
      ),
    );
  }

  static PlannedNotification? _buildMiddayPause({
    required int id,
    required DateTime scheduledAt,
    required DateTime targetDate,
    required NotificationContextSnapshot ctx,
  }) {
    final concepts = VedanticConceptsData.all;
    final dayIdx = DateTime.utc(
      targetDate.year,
      targetDate.month,
      targetDate.day,
    ).difference(DateTime.utc(2026, 1, 1)).inDays;
    final concept = concepts[dayIdx.abs() % concepts.length];
    final title = switch (ctx.uiLanguage) {
      AppLanguage.english => 'Midday Vedānta Pause · ${concept.standardTitle}',
      AppLanguage.hindi => 'मध्याह्न वेदान्त विराम · ${concept.sanskritTitle}',
      AppLanguage.nepali => 'मध्याह्न वेदान्त विराम · ${concept.sanskritTitle}',
    };
    final body = switch (ctx.uiLanguage) {
      AppLanguage.english => 'A mindful minute turning outward noise into quiet inner witness. Tap to contemplate.',
      AppLanguage.hindi => 'सांसारिक कोलाहल से अन्तर्मुख होकर साक्षी भाव में स्थित होने का एक शान्त क्षण।',
      AppLanguage.nepali => 'सांसारिक कोलाहलबाट अन्तर्मुख भएर साक्षी भावमा स्थित हुने एक शान्त क्षण।',
    };
    return PlannedNotification(
      id: id,
      scheduledAt: scheduledAt,
      kind: NotificationKind.middayPause,
      channelId: channelContemplationId,
      channelName: 'Vedānta Contemplations',
      channelDescription:
          'Gentle scriptural reminders and contemplative sparks',
      title: title,
      body: body,
      payload: NotificationPayload(
        kind: NotificationKind.middayPause,
        destination: 'concept',
        id: concept.id,
      ),
    );
  }

  static PlannedNotification? _buildEveningSadhana({
    required int id,
    required DateTime scheduledAt,
    required DateTime targetDate,
    required NotificationContextSnapshot ctx,
  }) {
    final practice = SadhanaPracticesData.dailyPracticeFor(targetDate);
    final title = switch (ctx.uiLanguage) {
      AppLanguage.english =>
        'Evening Sādhana · ${practice.titleFor(ctx.uiLanguage)}',
      AppLanguage.hindi =>
        'सन्ध्या साधना · ${practice.titleFor(ctx.uiLanguage)}',
      AppLanguage.nepali =>
        'सन्ध्या साधना · ${practice.titleFor(ctx.uiLanguage)}',
    };
    final body = switch (ctx.uiLanguage) {
      AppLanguage.english => 'Tend your inner flame before dusk. A brief contemplation for quiet peace.',
      AppLanguage.hindi => 'सन्ध्या से पूर्व अपने आन्तरिक दीप को प्रज्वलित करें। मौन शान्ति के लिए एक लघु मनन।',
      AppLanguage.nepali => 'साँझ हुनु अघि आफ्नो आन्तरिक दीप प्रज्वलित गर्नुहोस्। मौन शान्तिका लागि एक सानो मनन।',
    };
    return PlannedNotification(
      id: id,
      scheduledAt: scheduledAt,
      kind: NotificationKind.eveningSadhana,
      channelId: channelPracticeId,
      channelName: 'Sādhana & Flame',
      channelDescription:
          'Daily practice, streak flame care, and vow reflections',
      title: title,
      body: body,
      payload: NotificationPayload(
        kind: NotificationKind.eveningSadhana,
        destination: 'sadhana',
        id: practice.id,
      ),
    );
  }

  static PlannedNotification? _buildWeeklyReview({
    required int id,
    required DateTime scheduledAt,
    required DateTime targetDate,
    required NotificationContextSnapshot ctx,
  }) {
    final title = switch (ctx.uiLanguage) {
      AppLanguage.english => 'Weekly Sādhana Reflection',
      AppLanguage.hindi => 'साप्ताहिक साधना समीक्षा',
      AppLanguage.nepali => 'साप्ताहिक साधना समीक्षा',
    };
    final body = switch (ctx.uiLanguage) {
      AppLanguage.english => 'Sunday reflection: A quiet moment to pause, reflect on verses absorbed, and set your intention for the week ahead.',
      AppLanguage.hindi => 'साप्ताहिक समीक्षा: इस सप्ताह के आत्म-चिन्तन, श्लोक अध्ययन एवं आन्तरिक प्रगति का सिंहावलोकन करें।',
      AppLanguage.nepali => 'साप्ताहिक समीक्षा: यस हप्ताको आत्म-चिन्तन, श्लोक अध्ययन र आन्तरिक प्रगतिको समीक्षा गर्नुहोस्।',
    };
    return PlannedNotification(
      id: id,
      scheduledAt: scheduledAt,
      kind: NotificationKind.weeklyReview,
      channelId: channelPracticeId,
      channelName: 'Sādhana & Flame',
      channelDescription:
          'Daily practice, streak flame care, and vow reflections',
      title: title,
      body: body,
      payload: const NotificationPayload(
        kind: NotificationKind.weeklyReview,
        destination: 'streak',
      ),
    );
  }

  static PlannedNotification? _buildSmartNudge({
    required int id,
    required DateTime scheduledAt,
    required DateTime targetDate,
    required NotificationContextSnapshot ctx,
  }) {
    if (_hasPausedScriptureThread(ctx, ignoreTimeThreshold: true)) {
      return _buildContinueReading(id: id, scheduledAt: scheduledAt, ctx: ctx);
    }
    if (!ctx.isRestricted && !ctx.quizTodayComplete) {
      return _buildDailyQuiz(
        id: id,
        scheduledAt: scheduledAt,
        targetDate: targetDate,
        ctx: ctx,
      );
    }
    return _buildMiddayPause(
      id: id,
      scheduledAt: scheduledAt,
      targetDate: targetDate,
      ctx: ctx,
    );
  }

  static PlannedNotification? _buildMilestoneFlame({
    required int id,
    required DateTime scheduledAt,
    required NotificationContextSnapshot ctx,
  }) {
    final title = switch (ctx.uiLanguage) {
      AppLanguage.english =>
        ctx.streakCount >= 2
            ? 'Flame Glowing Steadfast · ${ctx.streakCount} Days'
            : 'Tend the Inner Flame',
      AppLanguage.hindi =>
        ctx.streakCount >= 2
            ? 'नित्य दीप प्रज्वलित · ${ctx.streakCount} दिन'
            : 'आन्तरिक दीप की रक्षा',
      AppLanguage.nepali =>
        ctx.streakCount >= 2
            ? 'नित्य दीप प्रज्वलित · ${ctx.streakCount} दिन'
            : 'आन्तरिक दीपको रक्षा',
    };
    final body = switch (ctx.uiLanguage) {
      AppLanguage.english => 'Your sacred practice remains steady. Pause for a quiet moment to tend your flame today.',
      AppLanguage.hindi => 'आपकी आन्तरिक साधना अखण्ड है। आज का दीप प्रज्वलित रखने हेतु एक क्षण मनन करें।',
      AppLanguage.nepali => 'तपाईंको आन्तरिक साधना अखण्ड छ। आजको दीप प्रज्वलित राख्न एक क्षण मनन गर्नुहोस्।',
    };
    return PlannedNotification(
      id: id,
      scheduledAt: scheduledAt,
      kind: NotificationKind.milestoneFlame,
      channelId: channelPracticeId,
      channelName: 'Sādhana & Flame',
      channelDescription:
          'Daily practice, streak flame care, and vow reflections',
      title: title,
      body: body,
      payload: const NotificationPayload(
        kind: NotificationKind.milestoneFlame,
        destination: 'streak',
      ),
    );
  }

  static PlannedNotification? _buildDailyShloka({
    required int id,
    required DateTime scheduledAt,
    required DateTime targetDate,
    required NotificationContextSnapshot ctx,
  }) {
    final verse = DailyShlokaService.getTodaysPassage(
      ctx.catalog,
      date: targetDate,
    );
    final scripture = ctx.catalog.scripture(verse.scriptureId);
    final scriptureTitle = scripture.titleFor(ctx.uiLanguage);
    final loc = ctx.uiLanguage == AppLanguage.english
        ? verse.location
        : NepaliDateService.toDevanagariDigits(verse.location);

    final meaningRaw = verse.hasTranslation(ctx.readingLanguage.code)
        ? verse.meaningFor(ctx.readingLanguage.code).trim()
        : '';
    final excerpt = _shorten(meaningRaw, maxLength: 180);
    final sanskritLine = _firstLine(verse.original);

    final title = switch (ctx.uiLanguage) {
      AppLanguage.english => '$scriptureTitle $loc · Today’s Lamp',
      AppLanguage.hindi => '$scriptureTitle $loc · आज का दीप',
      AppLanguage.nepali => '$scriptureTitle $loc · आजको दीप',
    };
    final body = _shorten(sanskritLine, maxLength: 160);
    final original = _shorten(verse.original.trim(), maxLength: 1500);
    final expanded = excerpt.isNotEmpty ? '$original\n\n$excerpt' : original;

    return PlannedNotification(
      id: id,
      scheduledAt: scheduledAt,
      kind: NotificationKind.dailyShloka,
      channelId: channelContemplationId,
      channelName: 'Daily Contemplation',
      channelDescription:
          'Quiet verses and unfinished scripture reading reminders.',
      title: title,
      body: body,
      expandedBody: expanded,
      payload: NotificationPayload(
        kind: NotificationKind.dailyShloka,
        destination: 'reader',
        id: verse.id,
        scriptureId: verse.scriptureId,
      ),
    );
  }

  static PlannedNotification? _buildContinueReading({
    required int id,
    required DateTime scheduledAt,
    required NotificationContextSnapshot ctx,
  }) {
    final verseId = ctx.positions[ctx.lastScriptureId];
    if (verseId == null) return null;
    final verse = ctx.catalog.findPassage(verseId);
    if (verse == null) return null;

    final scripture = ctx.catalog.scripture(verse.scriptureId);
    final scriptureTitle = scripture.titleFor(ctx.uiLanguage);
    final loc = ctx.uiLanguage == AppLanguage.english
        ? verse.location
        : NepaliDateService.toDevanagariDigits(verse.location);

    final title = switch (ctx.uiLanguage) {
      AppLanguage.english => 'Paused at $scriptureTitle $loc',
      AppLanguage.hindi => '$scriptureTitle $loc पर विराम',
      AppLanguage.nepali => '$scriptureTitle $loc मा विश्राम',
    };
    final body = switch (ctx.uiLanguage) {
      AppLanguage.english =>
        'Your reading thread is kept. Two quiet minutes will carry it forward.',
      AppLanguage.hindi => 'आपका पठन-सूत्र सुरक्षित है। दो शान्त मिनट आगे बढ़ने के लिए पर्याप्त हैं।',
      AppLanguage.nepali =>
        'तपाईंको पठन-क्रम सुरक्षित छ। दुई शान्त मिनेटले यसलाई अघि बढाउनेछ।',
    };

    return PlannedNotification(
      id: id,
      scheduledAt: scheduledAt,
      kind: NotificationKind.continueReading,
      channelId: channelContemplationId,
      channelName: 'Daily Contemplation',
      channelDescription:
          'Quiet verses and unfinished scripture reading reminders.',
      title: title,
      body: body,
      payload: NotificationPayload(
        kind: NotificationKind.continueReading,
        destination: 'reader',
        id: verse.id,
        scriptureId: verse.scriptureId,
      ),
    );
  }

  static PlannedNotification _buildStreakFlame({
    required int id,
    required DateTime scheduledAt,
    required NotificationContextSnapshot ctx,
  }) {
    final countText = ctx.uiLanguage == AppLanguage.english
        ? '${ctx.streakCount}'
        : NepaliDateService.toDevanagariDigits('${ctx.streakCount}');
    final needsClaim = ctx.visitedToday && !ctx.claimedToday;

    final title = needsClaim
        ? switch (ctx.uiLanguage) {
            AppLanguage.english => 'Today’s Dīpa offering awaits',
            AppLanguage.hindi => 'आज का दीप अर्पण प्रतीक्षारत है',
            AppLanguage.nepali => 'आजको दीप अर्पण प्रतीक्षामा छ',
          }
        : switch (ctx.uiLanguage) {
            AppLanguage.english => 'Your $countText-day lamp still burns',
            AppLanguage.hindi => 'आपका $countText-दिवसीय दीप प्रज्वलित है',
            AppLanguage.nepali => 'तपाईंको $countText-दिने साधना दीप बल्दैछ',
          };

    final body = needsClaim
        ? switch (ctx.uiLanguage) {
            AppLanguage.english => 'Collect today’s quiet Dīpa blessing in Dīpa Hub before night falls.',
            AppLanguage.hindi =>
              'रात्रि से पहले दीप केन्द्र में आज का दीप प्रसाद ग्रहण करें।',
            AppLanguage.nepali =>
              'रात पर्नुअघि दीप केन्द्रमा आजको दीप प्रसाद ग्रहण गर्नुहोस्।',
          }
        : switch (ctx.uiLanguage) {
            AppLanguage.english =>
              'One reflective moment tonight keeps your $countText-day streak unbroken.',
            AppLanguage.hindi =>
              'रात्रि से पहले एक शान्त क्षण आपके $countText-दिवसीय अभ्यास को अखंड रखेगा।',
            AppLanguage.nepali =>
              'साँझको एक शान्त क्षणले तपाईंको $countText-दिने साधना क्रमलाई अखण्ड राख्छ।',
          };

    return PlannedNotification(
      id: id,
      scheduledAt: scheduledAt,
      kind: NotificationKind.streakFlame,
      channelId: channelPracticeId,
      channelName: 'Sādhana & Streak',
      channelDescription:
          'Gentle reminders for your active streak, Sankalpa, and Sādhana.',
      title: title,
      body: body,
      payload: NotificationPayload(
        kind: NotificationKind.streakFlame,
        destination: needsClaim ? 'dipaHub' : 'streak',
      ),
    );
  }

  static PlannedNotification _buildDailyQuiz({
    required int id,
    required DateTime scheduledAt,
    required DateTime targetDate,
    required NotificationContextSnapshot ctx,
  }) {
    final reward = ctx.uiLanguage == AppLanguage.english
        ? '${DailyQuizService.perfectReward}'
        : NepaliDateService.toDevanagariDigits(
            '${DailyQuizService.perfectReward}',
          );

    final variant = targetDate.day % 3;
    final title = switch (ctx.uiLanguage) {
      AppLanguage.english => switch (variant) {
        0 => '3 quiet questions on Advaita',
        1 => 'Sharpen Viveka in 60 seconds',
        _ => 'Today’s Vedānta reflection quiz',
      },
      AppLanguage.hindi => 'अद्वैत पर ३ सूक्ष्म प्रश्न',
      AppLanguage.nepali => 'अद्वैतमा ३ सूक्ष्म प्रश्नहरू',
    };
    final body = switch (ctx.uiLanguage) {
      AppLanguage.english =>
        'Pause for a brief discernment check — $reward Dīpas await.',
      AppLanguage.hindi =>
        'एक मिनट का विवेक-परीक्षण करें — $reward दीप प्रतीक्षा में हैं।',
      AppLanguage.nepali =>
        'एक मिनेटको विवेक-परीक्षण गर्नुहोस् — $reward दीप प्रतीक्षामा छन्।',
    };

    return PlannedNotification(
      id: id,
      scheduledAt: scheduledAt,
      kind: NotificationKind.dailyQuiz,
      channelId: channelInquiryId,
      channelName: 'Vedānta Inquiry & Insights',
      channelDescription:
          'Occasional Vedantic concepts and daily discernment quizzes.',
      title: title,
      body: body,
      payload: const NotificationPayload(
        kind: NotificationKind.dailyQuiz,
        destination: 'dailyQuiz',
      ),
    );
  }

  static PlannedNotification? _buildSankalpa({
    required int id,
    required DateTime scheduledAt,
    required NotificationContextSnapshot ctx,
  }) {
    if (ctx.incompleteSankalpaTitles.isEmpty) return null;
    final focus = ctx.incompleteSankalpaTitles.first;
    final title = switch (ctx.uiLanguage) {
      AppLanguage.english => 'Today’s Saṅkalpa: $focus',
      AppLanguage.hindi => 'आज का सङ्कल्प: $focus',
      AppLanguage.nepali => 'आजको सङ्कल्प: $focus',
    };
    final body = switch (ctx.uiLanguage) {
      AppLanguage.english =>
        'A small steady step completes your vow before the day closes.',
      AppLanguage.hindi =>
        'दिन समाप्त होने से पहले एक छोटा चरण आपका सङ्कल्प पूर्ण करेगा।',
      AppLanguage.nepali =>
        'दिन सकिनुअघि एक सानो कदमले तपाईंको सङ्कल्प पूरा गर्नेछ।',
    };

    return PlannedNotification(
      id: id,
      scheduledAt: scheduledAt,
      kind: NotificationKind.sankalpa,
      channelId: channelPracticeId,
      channelName: 'Sādhana & Streak',
      channelDescription:
          'Gentle reminders for your active streak, Sankalpa, and Sādhana.',
      title: title,
      body: body,
      payload: const NotificationPayload(
        kind: NotificationKind.sankalpa,
        destination: 'sankalpa',
      ),
    );
  }

  static PlannedNotification _buildSadhana({
    required int id,
    required DateTime scheduledAt,
    required DateTime targetDate,
    required NotificationContextSnapshot ctx,
  }) {
    final practice = SadhanaPracticesData.dailyPracticeFor(targetDate);
    final practiceTitle = practice.titleFor(ctx.uiLanguage);
    final mins = ctx.uiLanguage == AppLanguage.english
        ? '${practice.durationMinutes} min'
        : '${NepaliDateService.toDevanagariDigits('${practice.durationMinutes}')} मि.';

    final title = '$practiceTitle · $mins';
    final body = _shorten(
      practice.inquiryQuestionFor(ctx.uiLanguage),
      maxLength: 105,
    );

    return PlannedNotification(
      id: id,
      scheduledAt: scheduledAt,
      kind: NotificationKind.sadhana,
      channelId: channelPracticeId,
      channelName: 'Sādhana & Streak',
      channelDescription:
          'Gentle reminders for your active streak, Sankalpa, and Sādhana.',
      title: title,
      body: body,
      expandedBody:
          '${practice.subtitleFor(ctx.uiLanguage)}\n${practice.inquiryQuestionFor(ctx.uiLanguage)}',
      payload: NotificationPayload(
        kind: NotificationKind.sadhana,
        destination: 'sadhana',
        id: practice.id,
      ),
    );
  }

  static PlannedNotification _buildConceptSpark({
    required int id,
    required DateTime scheduledAt,
    required DateTime targetDate,
    required NotificationContextSnapshot ctx,
  }) {
    final concepts = VedanticConceptsData.all;
    final dayIdx = DateTime.utc(
      targetDate.year,
      targetDate.month,
      targetDate.day,
    ).difference(DateTime.utc(2026, 1, 1)).inDays;
    final concept =
        concepts[((dayIdx + ctx.deviceSalt) % concepts.length).abs()];

    final title = ctx.uiLanguage == AppLanguage.english
        ? '${concept.standardTitle} · ${concept.englishMeaning}'
        : concept.sanskritTitle;
    final body = switch (ctx.uiLanguage) {
      AppLanguage.english => _shorten(concept.selfVerification, maxLength: 105),
      AppLanguage.hindi => 'एक क्षण रुकें। अपने विचारों को देखें और उनके साक्षी को पहचानें। इस वेदान्त विचार का मनन करें।',
      AppLanguage.nepali => 'एक क्षण रोकिनुहोस्। आफ्ना विचारलाई हेर्नुहोस् र तिनको साक्षीलाई चिन्नुहोस्। यस वेदान्त विचारको मनन गर्नुहोस्।',
    };

    return PlannedNotification(
      id: id,
      scheduledAt: scheduledAt,
      kind: NotificationKind.conceptSpark,
      channelId: channelInquiryId,
      channelName: 'Vedānta Inquiry & Insights',
      channelDescription:
          'Occasional Vedantic concepts and daily discernment quizzes.',
      title: title,
      body: body,
      expandedBody: ctx.uiLanguage == AppLanguage.english
          ? '${concept.principle}\n\n${concept.selfVerification}'
          : body,
      payload: NotificationPayload(
        kind: NotificationKind.conceptSpark,
        destination: 'concept',
        id: concept.id,
      ),
    );
  }

  static String _firstLine(String raw) {
    final lines = raw
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty);
    return lines.isEmpty ? '' : lines.first;
  }

  static String _shorten(String text, {required int maxLength}) {
    final cleaned = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (cleaned.length <= maxLength) return cleaned;
    final cut = cleaned.substring(0, maxLength - 1);
    final lastSpace = cut.lastIndexOf(' ');
    if (lastSpace > maxLength ~/ 2) {
      return '${cut.substring(0, lastSpace).trimRight()}…';
    }
    return '${cut.trimRight()}…';
  }
}
