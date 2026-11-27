import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_localizations.dart';
import 'package:atmadeepa/app_theme.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/screens/home_screen.dart';
import 'package:atmadeepa/screens/profile_screen.dart';
import 'package:atmadeepa/screens/settings_screen.dart';
import 'package:atmadeepa/services/auth_service.dart';
import 'package:atmadeepa/services/cloud_sync_service.dart';
import 'package:atmadeepa/services/connectivity_service.dart';
import 'package:atmadeepa/services/notification_planner.dart';
import 'package:atmadeepa/services/notification_service.dart';
import 'package:atmadeepa/services/notification_background_service.dart';
import 'package:atmadeepa/services/daily_shloka_service.dart';
import 'package:atmadeepa/services/sadhana_practices_data.dart';
import 'package:atmadeepa/services/vedantic_concepts_data.dart';
import 'package:atmadeepa/widgets/notification_settings_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/backend_fakes.dart';

class FakeNotificationGateway implements AppNotificationGateway {
  @override
  bool get isSupported => true;

  bool initialized = false;
  bool notificationsEnabled = true;
  bool grantOnRequest = true;
  bool failScheduling = false;
  bool failDelivery = false;
  int requestCalls = 0;
  int openSettingsCalls = 0;
  int cancelCalls = 0;
  NotificationPayload? pendingLaunchPayload;
  void Function(NotificationPayload)? _onTap;
  List<PlannedNotification> lastSynced = const [];
  final List<PlannedNotification> shownNow = [];

  @override
  Future<void> initialize({
    required void Function(NotificationPayload payload) onTap,
  }) async {
    initialized = true;
    _onTap = onTap;
  }

  @override
  Future<bool?> areNotificationsEnabled() async => notificationsEnabled;

  @override
  Future<bool> requestPermissions() async {
    requestCalls++;
    if (grantOnRequest) {
      notificationsEnabled = true;
    }
    return grantOnRequest;
  }

  @override
  Future<void> openBackgroundSettings() async {
    openSettingsCalls++;
  }

  @override
  Future<void> openSystemNotificationSettings() async {
    openSettingsCalls++;
  }

  @override
  Future<void> syncSchedule(
    List<PlannedNotification> notifications, {
    Set<int> retainDueIds = const {},
  }) async {
    if (failScheduling) throw StateError('Scheduler unavailable');
    lastSynced = List<PlannedNotification>.from(notifications);
  }

  @override
  Future<void> cancelAllScheduled() async {
    cancelCalls++;
    lastSynced = const [];
  }

  @override
  Future<void> showNow(PlannedNotification notification) async {
    if (failDelivery) throw StateError('Delivery unavailable');
    shownNow.add(notification);
  }

  @override
  Future<void> scheduleTest(PlannedNotification notification) async {
    lastSynced = [...lastSynced, notification];
  }

  @override
  Future<NotificationDeliveryStatus> inspectDelivery() async =>
      NotificationDeliveryStatus(
        enabled: notificationsEnabled,
        pendingCount: lastSynced.length,
      );

  @override
  NotificationPayload? takeInitialLaunchPayload() {
    final p = pendingLaunchPayload;
    pendingLaunchPayload = null;
    return p;
  }

  void simulateTap(NotificationPayload payload) {
    _onTap?.call(payload);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalCatalog catalog;

  setUpAll(() async {
    catalog = await LocalCatalog.load();
  });

  AppController buildTestApp({
    required FakeNotificationGateway gateway,
    bool signedIn = true,
    Map<String, dynamic>? preferences,
    void Function(Map<String, dynamic>)? onWritePrefs,
  }) {
    final connectivity = ConnectivityService(initialOnline: true);
    return AppController(
      catalog,
      preferences: preferences,
      writePreferences: onWritePrefs != null
          ? (json) async => onWritePrefs(json)
          : null,
      auth: signedIn
          ? signedInTestAuth()
          : AuthService(identity: TestIdentity()),
      syncService: CloudSyncService(store: TestStore()),
      connectivity: connectivity,
      notifications: gateway,
    );
  }

  group('NotificationSettings & NotificationPayload', () {
    test(
      'NotificationSettings round-trips through JSON with safe clamping',
      () {
        const original = NotificationSettings(
          enabled: true,
          cadence: NotificationCadence.calm,
          preferredWindow: NotificationWindow.evening,
          dailyShlokaEnabled: true,
          continueReadingEnabled: false,
          practiceAndStreakEnabled: true,
          inquiryAndQuizEnabled: false,
          quietStartHour: 21,
          quietEndHour: 7,
          hasPromptedPermission: true,
        );

        final restored = NotificationSettings.fromJson(original.toJson());
        expect(restored, equals(original));

        final clamped = NotificationSettings.fromJson({
          'quietStartHour': 99,
          'quietEndHour': -5,
          'cadence': 'unknown',
        });
        expect(clamped.quietStartHour, 23);
        expect(clamped.quietEndHour, 0);
        expect(clamped.cadence, NotificationCadence.daily);
      },
    );

    test('NotificationPayload encodes and decodes safely', () {
      const payload = NotificationPayload(
        kind: NotificationKind.dailyShloka,
        destination: 'reader',
        id: 'gita_2_47',
        scriptureId: 'gita',
      );
      final decoded = NotificationPayload.decode(payload.encode());
      expect(decoded, isNotNull);
      expect(decoded!.kind, NotificationKind.dailyShloka);
      expect(decoded.destination, 'reader');
      expect(decoded.id, 'gita_2_47');
      expect(decoded.scriptureId, 'gita');

      expect(NotificationPayload.decode(null), isNull);
      expect(NotificationPayload.decode('not json'), isNull);
      expect(NotificationPayload.decode('{}'), isNull);
    });
  });

  group('NotificationPlanner — Genuine, Minimal, Randomized', () {
    NotificationContextSnapshot makeContext({
      DateTime? now,
      AppLanguage uiLanguage = AppLanguage.english,
      bool isAuthenticated = true,
      bool isOffline = false,
      int streakCount = 0,
      bool visitedToday = false,
      bool claimedToday = false,
      bool quizTodayComplete = false,
      List<String> incompleteSankalpaTitles = const [],
      Map<String, String> positions = const {},
      Map<String, int> positionTimestamps = const {},
      int deviceSalt = 424242,
    }) => NotificationContextSnapshot(
      now: now ?? DateTime(2026, 11, 18, 6, 0),
      uiLanguage: uiLanguage,
      readingLanguage: uiLanguage,
      isAuthenticated: isAuthenticated,
      isOffline: isOffline,
      catalog: catalog,
      lastScriptureId: 'gita',
      positions: positions,
      positionTimestamps: positionTimestamps,
      streakCount: streakCount,
      visitedToday: visitedToday,
      claimedToday: claimedToday,
      quizTodayComplete: quizTodayComplete,
      incompleteSankalpaTitles: incompleteSankalpaTitles,
      sadhanaDoneTodayIds: const {},
      deviceSalt: deviceSalt,
    );

    test(
      'daily agenda remains enabled after visiting and includes morning shloka',
      () {
        final ctx = makeContext(
          now: DateTime(2026, 11, 18, 5),
          visitedToday: true,
          claimedToday: true,
        );
        final plan = NotificationPlanner.planUpcoming(
          const NotificationSettings(),
          ctx,
          horizonDays: 7,
        );
        expect(
          plan.where((n) => n.kind == NotificationKind.dailyShloka),
          hasLength(7),
        );
        final morning = plan.first;
        expect(morning.scheduledAt, DateTime(2026, 11, 18, 6, 30));
        expect(
          plan.where((n) => n.scheduledAt.day == 18).length,
          greaterThanOrEqualTo(3),
        );
        expect(plan.map((n) => n.id).toSet().length, plan.length);
        expect(plan.length, lessThanOrEqualTo(60));
        for (final item in plan) {
          expect(item.scheduledAt.isAfter(ctx.now), isTrue);
          expect(item.scheduledAt.hour, inInclusiveRange(6, 20));
        }
      },
    );

    test('due alarms get a delivery grace period instead of being cancelled on resume', () {
      final early = NotificationPlanner.planUpcoming(
        const NotificationSettings(),
        makeContext(now: DateTime(2026, 11, 18, 5)),
      ).first;
      final due = NotificationPlanner.retainDueIds(
        const NotificationSettings(),
        makeContext(now: DateTime(2026, 11, 18, 6, 40)),
      );
      expect(due, contains(early.id));
      expect(
        NotificationPlanner.retainDueIds(
          const NotificationSettings(dawnContemplationEnabled: false),
          makeContext(now: DateTime(2026, 11, 18, 6, 40)),
        ),
        isNot(contains(early.id)),
      );
    });

    test('date IDs and times survive a rolling refresh without duplicates', () {
      final first = NotificationPlanner.planUpcoming(
        const NotificationSettings(),
        makeContext(now: DateTime(2026, 11, 18, 5)),
      );
      final later = NotificationPlanner.planUpcoming(
        const NotificationSettings(),
        makeContext(now: DateTime(2026, 11, 19, 5)),
      );
      for (final item in first.where((n) => n.scheduledAt.day >= 19)) {
        final same = later.where((n) => n.id == item.id).firstOrNull;
        if (same != null) expect(same.scheduledAt, item.scheduledAt);
      }
    });

    test('custom quiet hours defer dawn; inbox has no future entries', () {
      final ctx = makeContext(now: DateTime(2026, 11, 18, 7));
      const settings = NotificationSettings(quietEndHour: 9);
      final plan = NotificationPlanner.planUpcoming(settings, ctx);
      expect(plan.first.scheduledAt, DateTime(2026, 11, 18, 9));
      expect(NotificationPlanner.buildRecentInbox(settings, ctx), isEmpty);
    });

    test(
      'calendar events roll across year boundaries and honor their switch',
      () {
        const onlyCalendar = NotificationSettings(
          dawnContemplationEnabled: false,
          middayPauseEnabled: false,
          eveningSadhanaEnabled: false,
          weeklyReviewEnabled: false,
          smartNudgesEnabled: false,
          milestonesEnabled: false,
        );
        final ctx = makeContext(now: DateTime(2026, 12, 31));
        final plan = NotificationPlanner.planUpcoming(
          onlyCalendar,
          ctx,
          horizonDays: 2,
        );
        expect(plan.single.scheduledAt, DateTime(2027, 1, 1, 9, 30));
        expect(plan.single.kind, NotificationKind.calendarReflection);
        expect(
          NotificationPlanner.planUpcoming(
            onlyCalendar.copyWith(calendarRemindersEnabled: false),
            ctx,
          ),
          isEmpty,
        );
      },
    );

    test(
      'morning notification matches the home shloka across all scriptures',
      () {
        for (var day = 0; day < 25; day++) {
          final date = DateTime(2026, 11, 21 + day, 5);
          final ctx = makeContext(now: date);
          final morning = NotificationPlanner.planUpcoming(
            const NotificationSettings(),
            ctx,
            horizonDays: 1,
          ).firstWhere((n) => n.kind == NotificationKind.dailyShloka);
          final home = DailyShlokaService.getTodaysPassage(catalog, date: date);
          expect(morning.payload.id, home.id);
          expect(morning.payload.scriptureId, home.scriptureId);
          expect(morning.scheduledAt.hour, 6);
          expect(morning.scheduledAt.minute, 30);
          expect(
            morning.expandedBody,
            contains(home.original.trim().split('\n').first),
          );
        }
      },
    );

    test(
      'background refresh expires yesterday completion and stale streak data',
      () {
        final old = makeContext(
          now: DateTime(2026, 12, 31, 22),
          streakCount: 12,
          visitedToday: true,
          claimedToday: true,
          quizTodayComplete: true,
        );
        final restored = NotificationBackgroundService.restoreContext(
          NotificationBackgroundService.encodeContext(old),
          catalog,
          DateTime(2027, 1, 1, 3),
        );
        expect(restored.visitedToday, isFalse);
        expect(restored.quizTodayComplete, isFalse);
        expect(restored.streakCount, 0);
        expect(restored.uiLanguage, old.uiLanguage);
        final plan = NotificationPlanner.planUpcoming(
          const NotificationSettings(),
          restored,
        );
        expect(
          plan.where((n) => n.kind == NotificationKind.dailyShloka),
          isNotEmpty,
        );
        expect(
          plan.where((n) => n.kind == NotificationKind.streakFlame),
          isEmpty,
        );
      },
    );

    test(
      'default legacy quiet hours no longer block the early morning shloka',
      () {
        final migrated = NotificationSettings.fromJson({
          'enabled': true,
          'quietEndHour': 8,
        });
        expect(migrated.quietEndHour, 6);
        expect(migrated.dawnMinute, 390);
        final explicit = NotificationSettings.fromJson(
          const NotificationSettings(quietEndHour: 9).toJson(),
        );
        expect(explicit.quietEndHour, 9);
      },
    );

    test(
      'guest or offline seekers only receive guest-accessible notifications',
      () {
        final guestCtx = makeContext(
          isAuthenticated: false,
          streakCount: 5,
          incompleteSankalpaTitles: const ['Read 3 Verses'],
        );
        final plan = NotificationPlanner.planUpcoming(
          const NotificationSettings(
            enabled: true,
            cadence: NotificationCadence.daily,
          ),
          guestCtx,
          horizonDays: 7,
        );

        expect(plan, isNotEmpty);
        for (final item in plan) {
          expect(
            item.kind == NotificationKind.dailyShloka ||
                item.kind == NotificationKind.continueReading,
            isTrue,
          );
        }
      },
    );

    test('opening the app does not cancel the rest of today', () {
      final visitedCtx = makeContext(
        now: DateTime(2026, 11, 18, 6, 0),
        streakCount: 4,
        visitedToday: true,
        claimedToday: true,
      );
      final plan = NotificationPlanner.planUpcoming(
        const NotificationSettings(
          enabled: true,
          cadence: NotificationCadence.daily,
        ),
        visitedCtx,
        horizonDays: 3,
      );

      final scheduledToday = plan.any(
        (n) =>
            n.scheduledAt.year == 2026 &&
            n.scheduledAt.month == 11 &&
            n.scheduledAt.day == 18,
      );
      expect(scheduledToday, isTrue);
    });

    test('smart reading reminder opens the saved passage', () {
      final firstGita = catalog.versesFor('gita').first.id;
      final now = DateTime(2026, 11, 18, 6, 0);

      final recentCtx = makeContext(
        now: now,
        positions: {'gita': firstGita},
        positionTimestamps: {
          'gita': now.subtract(const Duration(hours: 2)).millisecondsSinceEpoch,
        },
      );
      final recentPlan = NotificationPlanner.planUpcoming(
        const NotificationSettings(
          enabled: true,
          cadence: NotificationCadence.daily,
          dailyShlokaEnabled: false,
          continueReadingEnabled: true,
          practiceAndStreakEnabled: false,
          inquiryAndQuizEnabled: false,
        ),
        recentCtx,
        horizonDays: 1,
      );
      expect(
        recentPlan.where((n) => n.kind == NotificationKind.continueReading),
        isEmpty,
      );

      final olderCtx = makeContext(
        now: now,
        positions: {'gita': firstGita},
        positionTimestamps: {
          'gita': now
              .subtract(const Duration(hours: 20))
              .millisecondsSinceEpoch,
        },
      );
      final olderPlan = NotificationPlanner.planUpcoming(
        const NotificationSettings(
          enabled: true,
          cadence: NotificationCadence.daily,
          dailyShlokaEnabled: false,
          continueReadingEnabled: true,
          practiceAndStreakEnabled: false,
          inquiryAndQuizEnabled: false,
        ),
        olderCtx,
        horizonDays: 2,
      );
      expect(olderPlan, isNotEmpty);
      final reading = olderPlan.firstWhere(
        (n) => n.kind == NotificationKind.continueReading,
      );
      expect(reading.payload.destination, 'reader');
      expect(reading.payload.id, firstGita);
    });

    test('localizes notification titles & bodies in Hindi and Nepali', () {
      final hiSample = NotificationPlanner.buildSample(
        const NotificationSettings(),
        makeContext(uiLanguage: AppLanguage.hindi),
      );
      final neSample = NotificationPlanner.buildSample(
        const NotificationSettings(),
        makeContext(uiLanguage: AppLanguage.nepali),
      );
      expect(hiSample.title, contains('आज का दीप'));
      expect(neSample.title, contains('आजको दीप'));
    });
  });

  group('AppController Notification Deep-Linking & Persistence', () {
    test(
      'failed scheduling and delivery are reported without fake success',
      () async {
        final gateway = FakeNotificationGateway()
          ..failScheduling = true
          ..failDelivery = true;
        final app = buildTestApp(gateway: gateway);
        addTearDown(app.dispose);
        app.stage = StartupStage.ready;
        await app.initNotifications();
        await app.refreshNotificationSchedule();
        expect(app.notificationError, contains('Scheduler unavailable'));
        expect(await app.sendTestNotification(), isFalse);
        expect(app.notificationError, contains('Delivery unavailable'));
        expect(gateway.shownNow, isEmpty);
        gateway.failScheduling = false;
        await app.refreshNotificationSchedule();
        expect(app.notificationError, isNull);
        expect(app.notificationDelivery.pendingCount, greaterThan(0));
      },
    );

    test(
      'in-app test history survives restart and device reminders can be paused',
      () async {
        Map<String, dynamic>? saved;
        final first = buildTestApp(
          gateway: FakeNotificationGateway(),
          onWritePrefs: (json) => saved = json,
        );
        first.stage = StartupStage.ready;
        await first.initNotifications();
        await first.sendTestNotification();
        await first.setNotificationsEnabled(false);
        await first.flushPreferences();
        final sample = first.recentNotifications.firstWhere(
          (n) => n.id.startsWith('sample_'),
        );
        first.dispose();
        final restored = buildTestApp(
          gateway: FakeNotificationGateway(),
          preferences: saved,
        );
        addTearDown(restored.dispose);
        expect(restored.notificationSettings.enabled, isFalse);
        expect(
          restored.recentNotifications.any((n) => n.id == sample.id),
          isTrue,
        );
        restored.dismissNotification(sample.id);
        expect(
          restored.recentNotifications.any((n) => n.id == sample.id),
          isFalse,
        );
      },
    );

    test(
      'tapping each genuine notification navigates to its exact page',
      () async {
        final gateway = FakeNotificationGateway();
        final app = buildTestApp(gateway: gateway);
        addTearDown(app.dispose);
        app.stage = StartupStage.ready;
        await app.initNotifications();

        // 1. Daily Shloka -> Reader at exact verse
        final gitaVerse = catalog.versesFor('gita').first;
        gateway.simulateTap(
          NotificationPayload(
            kind: NotificationKind.dailyShloka,
            destination: 'reader',
            id: gitaVerse.id,
            scriptureId: gitaVerse.scriptureId,
          ),
        );
        await Future<void>.delayed(Duration.zero);
        expect(app.route.destination, Destination.reader);
        expect(app.currentId, gitaVerse.id);

        // 2. Streak Flame -> Streak Screen
        gateway.simulateTap(
          const NotificationPayload(
            kind: NotificationKind.streakFlame,
            destination: 'streak',
          ),
        );
        await Future<void>.delayed(Duration.zero);
        expect(app.route.destination, Destination.streak);

        // 3. Daily Quiz -> Daily Quiz Screen
        gateway.simulateTap(
          const NotificationPayload(
            kind: NotificationKind.dailyQuiz,
            destination: 'dailyQuiz',
          ),
        );
        await Future<void>.delayed(Duration.zero);
        expect(app.route.destination, Destination.dailyQuiz);

        // 4. Sankalpa -> Sankalpa Screen
        gateway.simulateTap(
          const NotificationPayload(
            kind: NotificationKind.sankalpa,
            destination: 'sankalpa',
          ),
        );
        await Future<void>.delayed(Duration.zero);
        expect(app.route.destination, Destination.sankalpa);

        // 5. Sadhana -> Specific Practice
        final practiceId = SadhanaPracticesData.all.first.id;
        gateway.simulateTap(
          NotificationPayload(
            kind: NotificationKind.sadhana,
            destination: 'sadhana',
            id: practiceId,
          ),
        );
        await Future<void>.delayed(Duration.zero);
        expect(app.route.destination, Destination.sadhana);
        expect(app.route.id, practiceId);

        // 6. Concept Spark -> Specific Concept
        final conceptId = VedanticConceptsData.all.first.id;
        gateway.simulateTap(
          NotificationPayload(
            kind: NotificationKind.conceptSpark,
            destination: 'concept',
            id: conceptId,
          ),
        );
        await Future<void>.delayed(Duration.zero);
        expect(app.route.destination, Destination.concept);
        expect(app.route.id, conceptId);
      },
    );

    test(
      'cold-start notification payload waits until StartupStage.ready',
      () async {
        final gateway = FakeNotificationGateway()
          ..pendingLaunchPayload = const NotificationPayload(
            kind: NotificationKind.dailyQuiz,
            destination: 'dailyQuiz',
          );
        final app = buildTestApp(gateway: gateway);
        addTearDown(app.dispose);
        app.stage = StartupStage.splash;

        await app.initNotifications();
        // Must stay at home while still in splash.
        expect(app.route.destination, Destination.home);

        app.languageSelected = true;
        app.firstLaunchCompleted = true;
        app.onboardingCompleted = true;
        app.welcomeCompleted = true;
        app.authCompleted = true;
        app.stage = StartupStage.ready;
        await app.refreshNotificationSchedule();
        // Simulate sanctuary ready notification handoff.
        await app.handleNotificationTap(
          const NotificationPayload(
            kind: NotificationKind.dailyQuiz,
            destination: 'dailyQuiz',
          ),
        );
        expect(app.route.destination, Destination.dailyQuiz);
      },
    );

    test(
      'disabling notifications cancels scheduled system notifications',
      () async {
        final gateway = FakeNotificationGateway();
        Map<String, dynamic>? savedSnapshot;
        final app = buildTestApp(
          gateway: gateway,
          onWritePrefs: (s) => savedSnapshot = s,
        );
        addTearDown(app.dispose);
        app.stage = StartupStage.ready;
        await app.initNotifications();
        await app.refreshNotificationSchedule();
        expect(gateway.lastSynced, isNotEmpty);

        await app.setNotificationsEnabled(false);
        await app.flushPreferences();
        expect(app.notificationSettings.enabled, isFalse);
        expect(gateway.cancelCalls, greaterThan(0));
        expect(gateway.lastSynced, isEmpty);
        expect(savedSnapshot?['notifications']?['enabled'], isFalse);
      },
    );
  });

  group('NotificationSettingsPanel UI in Settings & Profile', () {
    testWidgets('renders controls, updates cadence, and sends preview', (
      tester,
    ) async {
      final gateway = FakeNotificationGateway();
      final app = buildTestApp(gateway: gateway);
      addTearDown(app.dispose);
      app.stage = StartupStage.ready;
      await app.initNotifications();
      await app.refreshNotificationSchedule();

      await tester.pumpWidget(
        MaterialApp(
          theme: atmaTheme(Brightness.light, AppLanguage.english),
          home: SettingsScreen(app: app),
        ),
      );
      await tester.pumpAndSettle();

      final settingsOption = find.byKey(
        const ValueKey('settings_notification_option'),
      );
      await tester.ensureVisible(settingsOption);
      await tester.tap(settingsOption);
      await tester.pumpAndSettle();

      final masterSwitch = find.byKey(
        const ValueKey('notifications_master_switch'),
      );
      await tester.ensureVisible(masterSwitch);
      expect(masterSwitch, findsOneWidget);

      final previewBtn = find.byKey(
        const ValueKey('notifications_send_sample_button'),
      );
      await tester.ensureVisible(previewBtn);
      await tester.tap(previewBtn);
      await tester.pumpAndSettle();
      expect(gateway.shownNow, hasLength(1));

      // Toggle master switch off and back on.
      await tester.ensureVisible(masterSwitch);
      await tester.tap(masterSwitch);
      await tester.pumpAndSettle();
      expect(app.notificationSettings.enabled, isFalse);

      await Scrollable.ensureVisible(
        tester.element(masterSwitch),
        alignment: 0.5,
      );
      await tester.pumpAndSettle();
      await tester.tap(masterSwitch);
      await tester.pumpAndSettle();
      expect(app.notificationSettings.enabled, isTrue);
      await tester.pump(const Duration(milliseconds: 700));
    });

    testWidgets('ProfileScreen exposes NotificationSettingsPanel', (
      tester,
    ) async {
      final gateway = FakeNotificationGateway();
      final app = buildTestApp(gateway: gateway);
      addTearDown(app.dispose);
      app.stage = StartupStage.ready;
      await app.initNotifications();

      await tester.pumpWidget(
        MaterialApp(
          theme: atmaTheme(Brightness.light, AppLanguage.english),
          home: ProfileScreen(app: app, targetSection: 'notifications'),
        ),
      );
      await tester.pumpAndSettle();

      final profileOption = find.byKey(
        const ValueKey('profile_notification_option'),
      );
      await tester.ensureVisible(profileOption);
      await tester.tap(profileOption);
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('notifications_master_switch')),
        findsOneWidget,
      );
    });

    testWidgets(
      'renders all Kayleo reminder category rows with clear timings',
      (tester) async {
        final gateway = FakeNotificationGateway();
        final app = buildTestApp(gateway: gateway);
        addTearDown(app.dispose);
        app.stage = StartupStage.ready;
        await app.initNotifications();

        await tester.pumpWidget(
          MaterialApp(
            theme: atmaTheme(Brightness.light, AppLanguage.english),
            home: Scaffold(
              body: SingleChildScrollView(
                child: NotificationSettingsPanel(app: app),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Check header and top card
        expect(find.text('Reminders'), findsOneWidget);
        expect(
          find.text('A little encouragement, on your terms.'),
          findsOneWidget,
        );
        expect(find.text('On your device'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('notifications_enable_device_button')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('notifications_send_sample_button')),
          findsOneWidget,
        );

        // Check all 7 Kayleo category switches and timing descriptions
        expect(
          find.byKey(const ValueKey('notifications_dawn_switch')),
          findsOneWidget,
        );
        expect(find.text('Dawn contemplation'), findsOneWidget);
        expect(
          find.textContaining('All scriptures, a fresh verse each day'),
          findsOneWidget,
        );

        expect(
          find.byKey(const ValueKey('notifications_midday_switch')),
          findsOneWidget,
        );
        expect(find.text('Midday Vedānta pause'), findsOneWidget);
        expect(find.textContaining('One mindful pause'), findsOneWidget);

        expect(
          find.byKey(const ValueKey('notifications_evening_switch')),
          findsOneWidget,
        );
        expect(find.text('Evening Sādhana'), findsOneWidget);
        expect(
          find.textContaining('A quiet practice to close the day'),
          findsOneWidget,
        );

        expect(
          find.byKey(const ValueKey('notifications_weekly_switch')),
          findsOneWidget,
        );
        expect(find.text('Weekly review'), findsOneWidget);
        expect(find.text('Sundays around 6 PM'), findsOneWidget);

        expect(
          find.byKey(const ValueKey('notifications_smart_nudges_switch')),
          findsOneWidget,
        );
        expect(find.text('Smart nudges'), findsOneWidget);
        expect(
          find.text(
            'Two varied, gentle check-ins each day between 9 AM and 7 PM',
          ),
          findsOneWidget,
        );

        expect(
          find.byKey(const ValueKey('notifications_milestones_switch')),
          findsOneWidget,
        );
        expect(find.text('Keep your flame'), findsOneWidget);
        expect(
          find.text('At 7:30 PM if your daily Dipa is still unclaimed'),
          findsOneWidget,
        );

        expect(
          find.byKey(const ValueKey('notifications_quiet_hours_switch')),
          findsOneWidget,
        );
        expect(find.text('Quiet hours'), findsOneWidget);

        await tester.pump(const Duration(milliseconds: 700));
      },
    );

    testWidgets(
      'HomeScreen top bar renders minimal streak & dipa icons without numbers and bell icon with badge',
      (tester) async {
        final gateway = FakeNotificationGateway();
        final app = buildTestApp(gateway: gateway);
        addTearDown(app.dispose);
        app.stage = StartupStage.ready;
        await app.initNotifications();

        await tester.pumpWidget(
          MaterialApp(
            theme: atmaTheme(Brightness.light, AppLanguage.english),
            home: HomeScreen(app: app),
          ),
        );
        await tester.pumpAndSettle();

        // Top bar icons: streak pill, dipa pill, bell icon
        final streakPill = find.byKey(const ValueKey('streak-balance-pill'));
        final dipaPill = find.byKey(const ValueKey('dipa-balance-pill'));
        final bellButton = find.byKey(
          const ValueKey('home_top_notification_bell'),
        );

        expect(streakPill, findsOneWidget);
        expect(dipaPill, findsOneWidget);
        expect(bellButton, findsOneWidget);

        // Streak and Dipa pills should NOT contain numeric Text inside them (showCount: false)
        final streakText = find.descendant(
          of: streakPill,
          matching: find.byType(Text),
        );
        expect(streakText, findsNothing);

        final dipaText = find.descendant(
          of: dipaPill,
          matching: find.byType(Text),
        );
        expect(dipaText, findsNothing);

        // Bell button shows unseen count badge
        expect(app.unseenNotificationCount, greaterThan(0));
        expect(find.text('${app.unseenNotificationCount}'), findsOneWidget);

        // Tap bell button -> marks seen, clears badge, opens minimal recent notifications popup FIRST
        await tester.tap(bellButton);
        await tester.pumpAndSettle();

        expect(app.unseenNotificationCount, equals(0));
        expect(
          find.byKey(const ValueKey('notification_inbox_popup')),
          findsOneWidget,
        );
        expect(find.text('Notifications'), findsOneWidget);

        final initialItems = app.recentNotifications;
        expect(initialItems, isNotEmpty);

        // Dismiss first item with the small cross button
        final firstItem = initialItems.first;
        await tester.tap(find.byKey(ValueKey('notif_dismiss_${firstItem.id}')));
        await tester.pumpAndSettle();
        expect(
          app.recentNotifications.any((item) => item.id == firstItem.id),
          isFalse,
        );

        // If another item remains, dismiss it by sliding right
        if (app.recentNotifications.isNotEmpty) {
          final nextItem = app.recentNotifications.first;
          await tester.drag(
            find.byKey(ValueKey('notif_dismissible_${nextItem.id}')),
            const Offset(350, 0),
          );
          await tester.pumpAndSettle();
          expect(
            app.recentNotifications.any((item) => item.id == nextItem.id),
            isFalse,
          );
        }

        // Open Notification Settings from the popup's minimal settings icon
        await tester.tap(
          find.byKey(const ValueKey('notification_popup_settings_button')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Reminders'), findsOneWidget);

        await tester.pump(const Duration(milliseconds: 700));
      },
    );

    testWidgets(
      'Tapping a notification in the minimal popup navigates to its corresponding page',
      (tester) async {
        final gateway = FakeNotificationGateway();
        final app = buildTestApp(gateway: gateway);
        addTearDown(app.dispose);
        app.stage = StartupStage.ready;
        await app.initNotifications();

        // Push a fresh sample notification (daily shloka -> reader)
        await app.sendTestNotification();
        expect(app.recentNotifications, isNotEmpty);
        final topItem = app.recentNotifications.first;

        await tester.pumpWidget(
          MaterialApp(
            theme: atmaTheme(Brightness.light, AppLanguage.english),
            home: HomeScreen(app: app),
          ),
        );
        await tester.pumpAndSettle();

        // Open popup from bell icon
        await tester.tap(
          find.byKey(const ValueKey('home_top_notification_bell')),
        );
        await tester.pumpAndSettle();

        // Tap the notification item
        await tester.tap(find.byKey(ValueKey('notif_item_${topItem.id}')));
        await tester.pumpAndSettle();

        // Popup closes and app navigates to the corresponding page (reader)
        expect(
          find.byKey(const ValueKey('notification_inbox_popup')),
          findsNothing,
        );
        expect(app.route.destination, equals(Destination.reader));

        await tester.pump(const Duration(milliseconds: 700));
      },
    );

    testWidgets(
      'Floating circular cross button above notification panel clears all notifications',
      (tester) async {
        final gateway = FakeNotificationGateway();
        final app = buildTestApp(gateway: gateway);
        addTearDown(app.dispose);
        app.stage = StartupStage.ready;
        await app.initNotifications();

        await app.sendTestNotification();
        expect(app.recentNotifications, isNotEmpty);

        await tester.pumpWidget(
          MaterialApp(
            theme: atmaTheme(Brightness.light, AppLanguage.english),
            home: HomeScreen(app: app),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('home_top_notification_bell')));
        await tester.pumpAndSettle();

        final clearAllBtn = find.byKey(
          const ValueKey('notification_clear_all_button'),
        );
        expect(clearAllBtn, findsOneWidget);

        await tester.tap(clearAllBtn);
        await tester.pumpAndSettle();

        expect(app.recentNotifications, isEmpty);
        expect(clearAllBtn, findsNothing);
        expect(find.text('No recent notifications'), findsOneWidget);

        await tester.pump(const Duration(milliseconds: 700));
      },
    );
  });
}
