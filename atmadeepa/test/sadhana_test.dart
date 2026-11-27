import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_localizations.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/main.dart';
import 'package:atmadeepa/sadhana_localizations.dart';
import 'package:atmadeepa/sangha/sangha_models.dart';
import 'package:atmadeepa/services/auth_service.dart';
import 'package:atmadeepa/services/cloud_sync_service.dart';
import 'package:atmadeepa/services/sadhana_experience_repository.dart';
import 'package:atmadeepa/services/sadhana_practices_data.dart';
import 'package:atmadeepa/ui_components.dart';
import 'package:atmadeepa/widgets/access_notice.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/backend_fakes.dart';
import 'helpers/sadhana_fake.dart';
import 'helpers/sangha_fake.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalCatalog catalog;

  setUpAll(() async {
    catalog = await LocalCatalog.load();
  });

  group('SadhanaPracticesData Pool & Canonical Sources', () {
    test(
      'provides 35 repeatable curated practices across all 5 categories',
      () {
        const pool = SadhanaPracticesData.all;
        expect(pool.length, greaterThan(25));
        expect(pool.length, 35);

        final ids = <String>{};
        final categoriesCovered = <SadhanaCategory>{};
        final devanagari = RegExp(r'[\u0900-\u097F]');

        for (final p in pool) {
          expect(
            ids.add(p.id),
            isTrue,
            reason: 'Duplicate practice id: ${p.id}',
          );
          expect(
            RegExp(r'^[a-z0-9_]{2,80}$').hasMatch(p.id),
            isTrue,
            reason: 'Invalid practice id format: ${p.id}',
          );
          categoriesCovered.add(p.category);
          expect(p.durationMinutes, inInclusiveRange(3, 15));
          expect(p.steps.length, 4, reason: '${p.id} must have 4 guided steps');

          // Verify source verse exists in canonical catalog
          expect(
            catalog.findPassage(p.sourceVerseId),
            isNotNull,
            reason: '${p.id} references missing verse ${p.sourceVerseId}',
          );

          // Verify EN / HI / NE strings are non-empty and EN has no Devanagari
          for (final lang in AppLanguage.values) {
            expect(p.titleFor(lang).trim(), isNotEmpty);
            expect(p.traditionTagFor(lang).trim(), isNotEmpty);
            expect(p.subtitleFor(lang).trim(), isNotEmpty);
            expect(p.essenceFor(lang).trim(), isNotEmpty);
            expect(p.sourceRefFor(lang).trim(), isNotEmpty);
            expect(p.sourceInsightFor(lang).trim(), isNotEmpty);
            expect(p.inquiryQuestionFor(lang).trim(), isNotEmpty);
            expect(p.experiencePromptFor(lang).trim(), isNotEmpty);
            for (final step in p.steps) {
              expect(step.titleFor(lang).trim(), isNotEmpty);
              expect(step.instructionFor(lang).trim(), isNotEmpty);
              expect(step.inquiryFor(lang).trim(), isNotEmpty);
            }
          }

          expect(devanagari.hasMatch(p.titleEn), isFalse);
          expect(devanagari.hasMatch(p.traditionTagEn), isFalse);
          expect(devanagari.hasMatch(p.subtitleEn), isFalse);
          expect(devanagari.hasMatch(p.essenceEn), isFalse);
          expect(devanagari.hasMatch(p.sourceRefEn), isFalse);
          expect(devanagari.hasMatch(p.sourceInsightEn), isFalse);
          expect(devanagari.hasMatch(p.inquiryQuestionEn), isFalse);
          expect(devanagari.hasMatch(p.experiencePromptEn), isFalse);
          for (final step in p.steps) {
            expect(devanagari.hasMatch(step.titleEn), isFalse);
            expect(devanagari.hasMatch(step.instructionEn), isFalse);
            expect(devanagari.hasMatch(step.inquiryEn), isFalse);
          }
        }

        expect(categoriesCovered, equals(SadhanaCategory.values.toSet()));
      },
    );

    test(
      'daily rotation is deterministic and visits full pool without repeats',
      () {
        final anchorDay = DateTime.utc(2026, 1, 1);
        final sameMorning = SadhanaPracticesData.dailyPracticeFor(
          DateTime(2026, 5, 14, 6, 30),
        );
        final sameNight = SadhanaPracticesData.dailyPracticeFor(
          DateTime(2026, 5, 14, 22, 45),
        );
        expect(sameMorning.id, equals(sameNight.id));

        final n = SadhanaPracticesData.all.length;
        final seenIds = <String>{};
        for (var i = 0; i < n; i++) {
          seenIds.add(
            SadhanaPracticesData.dailyPracticeFor(
              anchorDay.add(Duration(days: i)),
            ).id,
          );
        }
        expect(seenIds.length, n);

        final randomOther = SadhanaPracticesData.randomPractice(
          excludeId: sameMorning.id,
        );
        expect(randomOther.id, isNot(sameMorning.id));
      },
    );

    test('sadhana UI strings translate cleanly to Hindi and Nepali', () {
      for (final key in sadhanaCopy.keys) {
        final hi = UiCopy.translate(key, AppLanguage.hindi);
        final ne = UiCopy.translate(key, AppLanguage.nepali);
        expect(hi.trim(), isNotEmpty, reason: 'Empty Hindi copy for "$key"');
        expect(ne.trim(), isNotEmpty, reason: 'Empty Nepali copy for "$key"');
      }
    });
  });

  group('Practice Completion Persistence & Cloud Merge', () {
    test('tracks repeatable completions and restores from preferences', () {
      final savedPrefs = <String, dynamic>{};
      final app = AppController(
        catalog,
        preferences: savedPrefs,
        auth: AuthService(identity: TestIdentity()),
        syncService: CloudSyncService(store: TestStore()),
      )..enterPreview();
      addTearDown(app.dispose);

      expect(app.totalSadhanaCompletions, 0);
      expect(app.sadhanaDoneTodayCount, 0);
      expect(app.isSadhanaDoneToday('drik_drishya'), isFalse);

      app.recordSadhanaCompleted('drik_drishya');
      app.recordSadhanaCompleted('drik_drishya');
      app.recordSadhanaCompleted('pancha_kosha_neti');

      expect(app.sadhanaCountFor('drik_drishya'), 2);
      expect(app.sadhanaCountFor('pancha_kosha_neti'), 1);
      expect(app.totalSadhanaCompletions, 3);
      expect(app.sadhanaDoneTodayCount, 2);
      expect(app.isSadhanaDoneToday('drik_drishya'), isTrue);

      // Simulate restart from serialized preferences snapshot
      final restoredPrefs = <String, dynamic>{
        'sadhanaLog': {
          'drik_drishya': {
            'count': app.sadhanaCountFor('drik_drishya'),
            'lastDay': app.sadhanaLastPracticedDay['drik_drishya'],
          },
          'pancha_kosha_neti': {
            'count': app.sadhanaCountFor('pancha_kosha_neti'),
            'lastDay': app.sadhanaLastPracticedDay['pancha_kosha_neti'],
          },
        },
      };
      final app2 = AppController(catalog, preferences: restoredPrefs);
      addTearDown(app2.dispose);
      expect(app2.sadhanaCountFor('drik_drishya'), 2);
      expect(app2.sadhanaCountFor('pancha_kosha_neti'), 1);
      expect(app2.isSadhanaDoneToday('drik_drishya'), isTrue);
    });

    test('mergePrivateSettings keeps max count and latest day per practice and syncs to store', () async {
      final merged = mergePrivateSettings(
        {
          'sadhanaLog': {
            'drik_drishya': {'count': 7, 'lastDay': '2026-11-08'},
            'soham_breath': {'count': 3, 'lastDay': '2026-11-15'},
          },
        },
        {
          'sadhanaLog': {
            'drik_drishya': {'count': 4, 'lastDay': '2026-11-10'},
            'pancha_kosha_neti': {'count': 2, 'lastDay': '2026-11-12'},
          },
        },
        true,
      );

      final mergedLog = Map<String, dynamic>.from(merged['sadhanaLog'] as Map);
      expect(mergedLog['drik_drishya']['count'], 7);
      expect(mergedLog['drik_drishya']['lastDay'], '2026-11-10');
      expect(mergedLog['pancha_kosha_neti']['count'], 2);
      expect(mergedLog['soham_breath']['count'], 3);

      // End-to-end store upload for authenticated seeker
      final store = TestStore();
      final auth = AuthService(identity: TestIdentity());
      await auth.signUp(
        email: 'sadhaka@vedanta.org',
        password: 'password123',
        displayName: 'Sadhaka',
      );
      final app = AppController(
        catalog,
        auth: auth,
        syncService: CloudSyncService(store: store),
      )..enterPreview();
      app.completeAuth(auth.currentUser!);
      addTearDown(app.dispose);

      app.recordSadhanaCompleted('drik_drishya');
      app.recordSadhanaCompleted('drik_drishya');
      await app.triggerCloudSync();

      final storedSettings = Map<String, dynamic>.from(
        store.records[auth.currentUser!.id]!['settings'] as Map,
      );
      final storedLog = Map<String, dynamic>.from(
        storedSettings['sadhanaLog'] as Map,
      );
      expect(storedLog['drik_drishya']['count'], 2);
    });
  });

  group('Home Screen Daily Practice & Navigation', () {
    testWidgets(
      'displays daily practice, supports random shuffle/reset, and opens practice or explorer',
      (tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final auth = AuthService(identity: TestIdentity());
        await auth.signUp(
          email: 'daily@vedanta.org',
          password: 'password123',
          displayName: 'Ananya Sharma',
        );
        final expRepo = TestSadhanaExperienceRepository();
        final app = AppController(
          catalog,
          auth: auth,
          syncService: CloudSyncService(store: TestStore()),
          sanghaRepository: TestSanghaRepository(),
          sadhanaExperienceRepository: expRepo,
        )..enterPreview();
        app.completeAuth(auth.currentUser!);
        addTearDown(() async {
          app.dispose();
          await expRepo.close();
        });

        await tester.pumpWidget(AtmadipaApp(controller: app));
        await tester.pumpAndSettle();

        final cardFinder = find.byKey(
          const ValueKey('home-daily-practice-card'),
        );
        await tester.scrollUntilVisible(
          cardFinder,
          240,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();

        final todayPractice = SadhanaPracticesData.dailyPracticeFor();
        expect(find.text("TODAY'S PRACTICE"), findsOneWidget);
        expect(find.text(todayPractice.titleEn), findsOneWidget);

        // Center shuffle button clear of the top frosted PageHeader before tapping
        final shuffleBtn = find.byKey(
          const ValueKey('home-practice-shuffle-btn'),
        );
        await Scrollable.ensureVisible(
          tester.element(shuffleBtn),
          alignment: 0.4,
        );
        await tester.pumpAndSettle();

        // Shuffle to random practice
        await tester.tap(shuffleBtn);
        await tester.pumpAndSettle();
        expect(find.text('RANDOM PRACTICE'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('home-practice-today-btn')),
          findsOneWidget,
        );

        // Reset back to Today's Practice
        await tester.tap(find.byKey(const ValueKey('home-practice-today-btn')));
        await tester.pumpAndSettle();
        expect(find.text("TODAY'S PRACTICE"), findsOneWidget);
        expect(find.text(todayPractice.titleEn), findsOneWidget);

        // Tap Begin Practice -> opens today's guided view
        await tester.ensureVisible(
          find.byKey(const ValueKey('home-practice-begin-btn')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('home-practice-begin-btn')));
        await tester.pumpAndSettle();
        expect(app.route.destination, Destination.sadhana);
        expect(app.route.id, todayPractice.id);

        // Navigate back Home, tap Explore Practices -> opens Explorer
        app.back();
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.byKey(const ValueKey('home-practice-explore-btn')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('home-practice-explore-btn')),
        );
        await tester.pumpAndSettle();
        expect(app.route.destination, Destination.sadhana);
        expect(app.route.id, isNull);
        expect(
          find.byKey(const ValueKey('sadhana-today-spotlight')),
          findsOneWidget,
        );

        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();
      },
    );
  });

  group('Sadhana Explorer, Guided Steps, Timer & Community Experiences', () {
    Future<
      (AppController, TestSadhanaExperienceRepository, TestSanghaRepository)
    >
    createSignedApp({
      String uidEmail = 'seeker@vedanta.org',
      String displayName = 'Ananya Sharma',
    }) async {
      final auth = AuthService(identity: TestIdentity());
      await auth.signUp(
        email: uidEmail,
        password: 'password123',
        displayName: displayName,
      );
      final expRepo = TestSadhanaExperienceRepository();
      final sanghaRepo = TestSanghaRepository();
      final app = AppController(
        catalog,
        auth: auth,
        syncService: CloudSyncService(store: TestStore()),
        sanghaRepository: sanghaRepo,
        sadhanaExperienceRepository: expRepo,
      )..enterPreview();
      app.completeAuth(auth.currentUser!);
      return (app, expRepo, sanghaRepo);
    }

    testWidgets(
      'minimal headings explorer filters by category and search and navigates into intro page',
      (tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final (app, expRepo, sanghaRepo) = await createSignedApp();
        addTearDown(() async {
          app.dispose();
          await expRepo.close();
          await sanghaRepo.close();
        });
        app.go(Destination.sadhana);

        await tester.pumpWidget(AtmadipaApp(controller: app));
        await tester.pumpAndSettle();

        expect(find.text('35 practices'), findsOneWidget);
        // Explorer list displays headings only — practice subtitles are hidden
        final firstPractice = SadhanaPracticesData.all.first;
        expect(find.text(firstPractice.titleEn), findsAtLeastNWidgets(1));
        expect(find.text(firstPractice.subtitleEn), findsNothing);

        // Category filter -> Mahavakya Manana has 7 practices
        final mahavakyaTab = find.text('Mahāvākya Manana');
        await tester.scrollUntilVisible(
          mahavakyaTab,
          120,
          scrollable: find.descendant(
            of: find.byKey(const ValueKey('sadhana-category-list')),
            matching: find.byType(Scrollable),
          ),
        );
        await Scrollable.ensureVisible(
          tester.element(mahavakyaTab),
          alignment: 0.5,
        );
        await tester.pumpAndSettle();
        await tester.tap(mahavakyaTab);
        await tester.pumpAndSettle();
        expect(find.text('7 practices'), findsOneWidget);

        // Expand inline search and filter
        await tester.tap(find.byKey(const ValueKey('sadhana-search-toggle')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('sadhana-search-input')),
          'Tat Tvam Asi',
        );
        await tester.pumpAndSettle();
        expect(find.text('1 practice'), findsOneWidget);

        // Tap the filtered practice heading -> opens Introduction page
        await tester.tap(
          find.byKey(const ValueKey('sadhana-tile-tat_tvam_asi')),
        );
        await tester.pumpAndSettle();
        expect(app.route.destination, Destination.sadhana);
        expect(app.route.id, 'tat_tvam_asi');
        expect(
          find.byKey(const ValueKey('sadhana-start-guided-btn')),
          findsOneWidget,
        );
        expect(find.byType(SelectableText), findsOneWidget);
      },
    );

    testWidgets('intro routes into the dedicated sanctuary', (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final (app, expRepo, sanghaRepo) = await createSignedApp();
      addTearDown(() async {
        app.dispose();
        await expRepo.close();
        await sanghaRepo.close();
      });
      app.go(Destination.sadhana, id: 'drik_drishya');
      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();
      final start = find.byKey(const ValueKey('sadhana-start-guided-btn'));
      await tester.ensureVisible(start);
      await tester.tap(start);
      expect(app.route.destination, Destination.sadhanaGuided);
      expect(app.route.id, 'drik_drishya');
      // Screen/audio/timer/lifecycle coverage lives in sadhana_redesign_test.
      app.back();
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets(
      'guest sees sign-in gate in Sadhana, Guided & Experiences screens',
      (tester) async {
        final expRepo = TestSadhanaExperienceRepository();
        final app = AppController(
          catalog,
          auth: AuthService(identity: TestIdentity()),
          syncService: CloudSyncService(store: TestStore()),
          sanghaRepository: TestSanghaRepository(),
          sadhanaExperienceRepository: expRepo,
        )..enterPreview();
        addTearDown(() async {
          app.dispose();
          await expRepo.close();
        });
        app.go(Destination.sadhana, id: 'pancha_kosha_neti');

        await tester.pumpWidget(AtmadipaApp(controller: app));
        await tester.pumpAndSettle();
        expect(find.byType(FeatureUnavailableScaffold), findsOneWidget);

        app.go(Destination.sadhanaGuided, id: 'pancha_kosha_neti');
        await tester.pumpAndSettle();
        expect(find.byType(FeatureUnavailableScaffold), findsOneWidget);

        app.go(Destination.sadhanaExperiences, id: 'pancha_kosha_neti');
        await tester.pumpAndSettle();
        expect(find.byType(FeatureUnavailableScaffold), findsOneWidget);
      },
    );

    testWidgets(
      'shares isolated from Sangha with no replies, caps distinct-user preview, and opens lazy live-scrolled See more page',
      (tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final (app, expRepo, sanghaRepo) = await createSignedApp();
        addTearDown(() async {
          app.dispose();
          await expRepo.close();
          await sanghaRepo.close();
        });
        final myUid = app.auth.currentUser!.id;
        final practice = SadhanaPracticesData.findById('pancha_kosha_neti')!;
        final now = DateTime.now();

        // Seed 7 experiences across 6 users (2 by peer_arjun, 1 by me, 4 by others).
        // Preview must cap at 5 distinct users' latest experiences.
        expRepo.seed(
          SadhanaExperience(
            id: 'exp_mine',
            practiceId: practice.id,
            authorId: myUid,
            authorName: 'Ananya Sharma',
            body: 'Even anxiety was plainly observed in still awareness.',
            createdAt: now.subtract(const Duration(minutes: 10)),
          ),
        );
        expRepo.seed(
          SadhanaExperience(
            id: 'exp_arjun_new',
            practiceId: practice.id,
            authorId: 'peer_arjun',
            authorName: 'Arjun',
            body: 'Arjun newest observation in silence.',
            createdAt: now.subtract(const Duration(minutes: 20)),
          ),
        );
        expRepo.seed(
          SadhanaExperience(
            id: 'exp_arjun_old',
            practiceId: practice.id,
            authorId: 'peer_arjun',
            authorName: 'Arjun',
            body: 'Arjun older duplicate user note that should not crowd preview.',
            createdAt: now.subtract(const Duration(minutes: 30)),
          ),
        );
        for (var i = 1; i <= 4; i++) {
          expRepo.seed(
            SadhanaExperience(
              id: 'exp_peer_$i',
              practiceId: practice.id,
              authorId: 'peer_$i',
              authorName: 'Seeker $i',
              body: 'Quiet observation from seeker $i.',
              createdAt: now.subtract(Duration(minutes: 35 + i * 5)),
            ),
          );
        }

        app.go(Destination.sadhana, id: practice.id);
        await tester.pumpWidget(AtmadipaApp(controller: app));
        await tester.pumpAndSettle();

        final inputFinder = find.byKey(
          const ValueKey('sadhana-experience-input'),
        );
        await tester.scrollUntilVisible(
          inputFinder,
          280,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();

        // Exactly 5 latest distinct-user cards rendered: mine, arjun_new, peer_1..3
        expect(
          find.byKey(const ValueKey('sadhana-exp-exp_mine')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('sadhana-exp-exp_arjun_new')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('sadhana-exp-exp_arjun_old')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey('sadhana-exp-exp_peer_4')),
          findsNothing,
        );
        expect(find.text('You'), findsOneWidget);

        // No replying, commenting, or community thread links allowed
        expect(find.text('Open thread'), findsNothing);
        expect(find.text('Reply'), findsNothing);
        expect(find.text('Gratitude'), findsNothing);

        // Edit and delete my experience on preview page
        await tester.tap(find.byKey(const ValueKey('sadhana-edit-exp_mine')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byType(TextField).last,
          'Deep stillness remained after releasing every role.',
        );
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();
        expect(
          expRepo.items['exp_mine']!.body,
          'Deep stillness remained after releasing every role.',
        );

        await tester.tap(find.byKey(const ValueKey('sadhana-delete-exp_mine')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete'));
        await tester.pumpAndSettle();
        expect(expRepo.items['exp_mine']?.removed, isTrue);
        expect(
          find.byKey(const ValueKey('sadhana-exp-exp_mine')),
          findsNothing,
        );

        // Failure retains draft text in composer
        expRepo.fail = true;
        const draftText = 'Quiet space remained behind every passing label.';
        await tester.enterText(inputFinder, draftText);
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.byKey(const ValueKey('sadhana-share-experience-btn')),
        );
        await tester.tap(
          find.byKey(const ValueKey('sadhana-share-experience-btn')),
        );
        await tester.pumpAndSettle();
        expect(
          tester.widget<TextField>(inputFinder).controller?.text,
          draftText,
        );

        // Retry succeeds without touching Community Sangha
        expRepo.fail = false;
        await tester.tap(
          find.byKey(const ValueKey('sadhana-share-experience-btn')),
        );
        await tester.pumpAndSettle();
        expect(tester.widget<TextField>(inputFinder).controller?.text, isEmpty);
        expect(find.textContaining(draftText), findsOneWidget);
        expect(sanghaRepo.posts, isEmpty);
        expect(sanghaRepo.members[myUid]?.joined ?? const [], isEmpty);

        // Tap "See more" at bottom -> opens dedicated All Experiences page
        final seeMoreBtn = find.byKey(
          const ValueKey('sadhana-see-more-experiences-btn'),
        );
        await Scrollable.ensureVisible(
          tester.element(seeMoreBtn),
          alignment: 0.4,
        );
        await tester.pumpAndSettle();
        await tester.tap(seeMoreBtn);
        await tester.pumpAndSettle();

        expect(app.route.destination, Destination.sadhanaExperiences);
        expect(app.route.id, practice.id);
        expect(
          find.byKey(const ValueKey('sadhana-all-exp-exp_arjun_old')),
          findsOneWidget,
        );

        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'See more page renders lazily and dynamically loads pages live as scrolled',
      (tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final (app, expRepo, sanghaRepo) = await createSignedApp();
        addTearDown(() async {
          app.dispose();
          await expRepo.close();
          await sanghaRepo.close();
        });
        final practice = SadhanaPracticesData.findById('drik_drishya')!;
        final now = DateTime.now();

        for (var i = 0; i < 35; i++) {
          expRepo.seed(
            SadhanaExperience(
              id: 'bulk_$i',
              practiceId: practice.id,
              authorId: 'seeker_$i',
              authorName: 'Seeker $i',
              body: 'Realization entry number $i from quiet contemplation.',
              createdAt: now.subtract(Duration(minutes: i * 5)),
            ),
          );
        }

        app.go(Destination.sadhanaExperiences, id: practice.id);
        await tester.pumpWidget(AtmadipaApp(controller: app));
        await tester.pumpAndSettle();

        expect(expRepo.loadMoreCalls, 0);
        expect(
          find.byKey(const ValueKey('sadhana-all-exp-bulk_0')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('sadhana-all-exp-bulk_30')),
          findsNothing,
        );

        final listFinder = find.byType(Scrollable).first;
        for (var i = 0; i < 20 && expRepo.loadMoreCalls == 0; i++) {
          await tester.drag(listFinder, const Offset(0, -450));
          await tester.pumpAndSettle();
        }
        expect(expRepo.loadMoreCalls, greaterThanOrEqualTo(1));

        for (
          var i = 0;
          i < 25 &&
              find
                  .byKey(const ValueKey('sadhana-all-exp-bulk_30'))
                  .evaluate()
                  .isEmpty;
          i++
        ) {
          await tester.drag(listFinder, const Offset(0, -450));
          await tester.pumpAndSettle();
        }
        expect(
          find.byKey(const ValueKey('sadhana-all-exp-bulk_30')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Community Sangha Search Discussions renders lazily and dynamically loads on scroll',
      (tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final (app, expRepo, sanghaRepo) = await createSignedApp();
        addTearDown(() async {
          app.dispose();
          await expRepo.close();
          await sanghaRepo.close();
        });
        final uid = app.auth.currentUser!.id;
        await sanghaRepo.saveNickname(
          uid,
          'Ananya',
          'Ananya Sharma',
          'preset:om',
        );
        await sanghaRepo.changeList(uid, 'joined', 'gita', true);

        final now = DateTime.now();
        for (var i = 0; i < 30; i++) {
          sanghaRepo.posts['p_$i'] = SanghaPost(
            id: 'p_$i',
            circleId: 'gita',
            authorId: 'peer_$i',
            nickname: 'Seeker $i',
            title: 'Discussion topic $i',
            body: 'Shared reflection $i on Gita contemplation.',
            kind: 'question',
            createdAt: now.subtract(Duration(minutes: i * 3)),
          );
        }

        app.sangha.start();
        app.go(Destination.sangha);
        await tester.pumpWidget(AtmadipaApp(controller: app));
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Sangha options'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Search discussions'));
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('post-p_28')), findsNothing);

        final feedScroll = find.byType(Scrollable).last;
        for (
          var i = 0;
          i < 25 && find.byKey(const ValueKey('post-p_28')).evaluate().isEmpty;
          i++
        ) {
          await tester.drag(feedScroll, const Offset(0, -450));
          await tester.pumpAndSettle();
        }
        expect(find.byKey(const ValueKey('post-p_28')), findsOneWidget);
      },
    );

    testWidgets(
      'renders without overflow in English, Hindi, Nepali, Dark Mode, and 200% text scaling',
      (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final (app, expRepo, sanghaRepo) = await createSignedApp();
        addTearDown(() async {
          app.dispose();
          await expRepo.close();
          await sanghaRepo.close();
        });

        for (final lang in AppLanguage.values) {
          app.uiLanguage = lang;
          app.setTheme(
            lang == AppLanguage.hindi ? ThemeMode.dark : ThemeMode.light,
          );
          for (final route in [
            const AppRoute(Destination.sadhana),
            const AppRoute(Destination.sadhana, id: 'adhyaropa_apavada'),
            const AppRoute(
              Destination.sadhanaExperiences,
              id: 'adhyaropa_apavada',
            ),
          ]) {
            app.go(route.destination, id: route.id);

            await tester.pumpWidget(
              MediaQuery(
                data: const MediaQueryData(
                  size: Size(360, 780),
                  textScaler: TextScaler.linear(2.0),
                ),
                child: AtmadipaApp(controller: app),
              ),
            );
            await tester.pumpAndSettle();

            expect(
              tester.takeException(),
              isNull,
              reason: 'Overflow in $lang (${route.destination})',
            );

            if (lang == AppLanguage.english) {
              final devanagari = RegExp(r'[\u0900-\u097F]');
              for (final w in tester.widgetList<AtmaText>(
                find.byType(AtmaText),
              )) {
                if (!w.translate) continue;
                final translated = UiCopy.translate(
                  w.data,
                  AppLanguage.english,
                );
                expect(
                  devanagari.hasMatch(translated),
                  isFalse,
                  reason: 'Devanagari leaked in EN AtmaText: "$translated"',
                );
              }
            }
          }
        }
        // Let AppController's 600ms debounced sync timer complete before teardown
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();
      },
    );
  });
}
