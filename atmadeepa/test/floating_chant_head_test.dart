import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_localizations.dart';
import 'package:atmadeepa/app_theme.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/services/sanskrit_speech_service.dart';
import 'package:atmadeepa/widgets/floating_chant_head.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeSpeechService extends SanskritSpeechService {
  bool _playing = false;
  bool _paused = false;
  bool _processing = false;
  String? _verseId;

  @override
  bool get isPlaying => _playing;

  @override
  bool get isPaused => _paused;

  @override
  bool get isProcessing => _processing;

  @override
  bool get hasActiveSession =>
      (_playing || _paused || _processing) && _verseId != null;

  @override
  String? get activeVerseId => _verseId;

  @override
  Future<bool> speakVerse({
    required String verseId,
    required String sanskritText,
    required String speechEngine,
    required String speechVoice,
    required String pace,
    String? apiKey,
    String vagdhenuBaseUrl = SanskritSpeechService.defaultVagdhenuBaseUrl,
    String vagdhenuVoice = VagdhenuVoice.defaultId,
    String vagdhenuMeter = '__auto__',
    int vagdhenuNfe = 12,
    int vagdhenuSeed = 60,
    String? scriptureId,
    int? chapterNumber,
    int? verseNumber,
    bool useOnlineAtmadeep = false,
    bool tanpuraEnabled = true,
    bool keepTanpuraAlive = false,
  }) async {
    _verseId = verseId;
    _processing = false;
    _paused = false;
    _playing = true;
    notifyListeners();
    return true;
  }

  @override
  Future<void> pause() async {
    if (!_playing) return;
    _playing = false;
    _paused = true;
    notifyListeners();
  }

  @override
  Future<void> resume() async {
    if (!_paused) return;
    _paused = false;
    _playing = true;
    notifyListeners();
  }

  @override
  Future<void> stop() async {
    _playing = false;
    _paused = false;
    _processing = false;
    _verseId = null;
    notifyListeners();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalCatalog catalog;

  setUpAll(() async {
    catalog = await LocalCatalog.load();
  });

  Widget wrapHost(AppController app, {bool? forceShowTooltipForTest}) {
    return MaterialApp(
      theme: atmaTheme(Brightness.light, AppLanguage.english),
      home: AtmaLocaleScope(
        language: AppLanguage.english,
        child: Scaffold(
          body: Stack(
            fit: StackFit.expand,
            children: [
              const SizedBox.expand(),
              Positioned.fill(
                child: FloatingChantHead(
                  app: app,
                  forceShowTooltipForTest: forceShowTooltipForTest,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  testWidgets(
    'shows edge head with first-time tooltip away from origin, expands to capsule with full controls, and returns to origin',
    (tester) async {
      final speech = _FakeSpeechService();
      final app = AppController(catalog, speechService: speech);
      addTearDown(app.dispose);

      // Pick a scripture with at least 2 verses
      final verses = catalog.versesFor(catalog.scriptures.first.id);
      expect(verses.length, greaterThanOrEqualTo(2));
      final firstVerse = verses[0];
      final secondVerse = verses[1];

      // Start chanting while viewing firstVerse in Reader
      app.openPassage(firstVerse.id);
      await app.playVerseChant(firstVerse);

      await tester.pumpWidget(wrapHost(app, forceShowTooltipForTest: true));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 360));

      final headFinder = find.byKey(
        const ValueKey('floating_chant_head_button'),
      );
      // Active immediately when chanting starts from anywhere, strictly docked to right edge
      expect(headFinder, findsOneWidget);
      expect(tester.getTopRight(headFinder).dx, closeTo(790.0, 1.5));

      // Navigate away to Explore -> head remains docked with first-time tooltip
      app.go(Destination.explore);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(headFinder, findsOneWidget);
      expect(tester.getTopRight(headFinder).dx, closeTo(790.0, 1.5));
      expect(find.byType(AnimatedSpeakerBars), findsOneWidget);
      expect(
        find.byKey(const ValueKey('floating_chant_first_time_tooltip')),
        findsOneWidget,
      );
      expect(find.text('Tap to open'), findsOneWidget);

      // Tap head -> tooltip dismisses and capsule expands across screen width
      await tester.tap(headFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(
        find.byKey(const ValueKey('floating_chant_first_time_tooltip')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('floating_chant_play_pause_button')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('floating_chant_prev_button')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('floating_chant_next_button')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('floating_chant_open_source_button')),
        findsOneWidget,
      );

      // Pause keeps capsule expanded and switches to paused state
      await tester.tap(
        find.byKey(const ValueKey('floating_chant_play_pause_button')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(app.isChantPaused, isTrue);
      expect(app.isChanting, isFalse);
      expect(find.text('Paused'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('floating_chant_play_pause_button')),
        findsOneWidget,
      );

      // Resume keeps capsule expanded and restores playing state
      await tester.tap(
        find.byKey(const ValueKey('floating_chant_play_pause_button')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(app.isChanting, isTrue);
      expect(app.isChantPaused, isFalse);
      expect(
        find.byKey(const ValueKey('floating_chant_play_pause_button')),
        findsOneWidget,
      );

      // Next keeps capsule expanded and advances to secondVerse
      await tester.tap(
        find.byKey(const ValueKey('floating_chant_next_button')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(app.activeChantingVerseId, secondVerse.id);
      expect(
        find.byKey(const ValueKey('floating_chant_play_pause_button')),
        findsOneWidget,
      );

      // Previous keeps capsule expanded and returns to firstVerse
      await tester.tap(
        find.byKey(const ValueKey('floating_chant_prev_button')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(app.activeChantingVerseId, firstVerse.id);
      expect(
        find.byKey(const ValueKey('floating_chant_play_pause_button')),
        findsOneWidget,
      );

      // Collapse button tucks the bar back into the circular head
      expect(
        find.byKey(const ValueKey('floating_chant_collapse_button')),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const ValueKey('floating_chant_collapse_button')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(headFinder, findsOneWidget);
      expect(
        find.byKey(const ValueKey('floating_chant_play_pause_button')),
        findsNothing,
      );

      // Re-expand and tap outside the bar -> also collapses back to the circular head
      await tester.tap(headFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.tapAt(const Offset(200, 420));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(headFinder, findsOneWidget);
      expect(
        find.byKey(const ValueKey('floating_chant_play_pause_button')),
        findsNothing,
      );

      // Re-expand and tap Go to source -> navigates back to Reader on firstVerse and collapses capsule
      await tester.tap(headFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.tap(
        find.byKey(const ValueKey('floating_chant_open_source_button')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(app.route.destination, Destination.reader);
      expect(app.currentId, firstVerse.id);
      expect(headFinder, findsOneWidget);

      // Navigate away again, stop/finish chant -> head stays intact on last verse
      app.go(Destination.explore);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await app.stopChant();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(app.isChanting, isFalse);
      expect(app.hasActiveChantSession, isTrue);
      expect(app.activeChantingVerseId, firstVerse.id);
      expect(headFinder, findsOneWidget);

      // Drag down to floating close target (×) -> explicitly dismisses head
      final dragSurfaceFinder = find.byKey(
        const ValueKey('floating_chant_drag_surface'),
      );
      final gesture = await tester.startGesture(
        tester.getCenter(dragSurfaceFinder),
      );
      await gesture.moveBy(const Offset(-20, 40));
      await tester.pump();

      final closeTargetFinder = find.byKey(
        const ValueKey('floating_chant_close_target'),
      );
      expect(closeTargetFinder, findsOneWidget);

      // Drag directly onto the floating close target and release
      await gesture.moveTo(tester.getCenter(closeTargetFinder));
      await tester.pump();
      await gesture.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      expect(app.hasActiveChantSession, isFalse);
      expect(headFinder, findsNothing);
    },
  );

  testWidgets(
    'dragging expanded capsule collapses to circular head during drag and restores expanded capsule on release',
    (tester) async {
      final speech = _FakeSpeechService();
      final app = AppController(catalog, speechService: speech);
      addTearDown(app.dispose);

      final firstVerse = catalog.versesFor(catalog.scriptures.first.id).first;
      app.openPassage(firstVerse.id);
      await app.playVerseChant(firstVerse);
      app.go(Destination.explore);

      await tester.pumpWidget(wrapHost(app, forceShowTooltipForTest: false));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 360));

      final headFinder = find.byKey(
        const ValueKey('floating_chant_head_button'),
      );
      final dragSurfaceFinder = find.byKey(
        const ValueKey('floating_chant_drag_surface'),
      );

      // Expand into capsule first
      await tester.tap(headFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      final initialTop = tester.getTopLeft(dragSurfaceFinder).dy;
      expect(
        find.byKey(const ValueKey('floating_chant_play_pause_button')),
        findsOneWidget,
      );

      // Start dragging the expanded capsule downward -> collapses to circle mid-drag
      final startPoint = tester.getCenter(dragSurfaceFinder);
      final gesture = await tester.startGesture(startPoint);
      await gesture.moveBy(const Offset(-20, 30));
      await tester.pump();
      await gesture.moveBy(const Offset(-20, 100));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 180));

      // Mid-drag: collapsed to circular head (52x52)
      expect(headFinder, findsOneWidget);
      expect(
        find.byKey(const ValueKey('floating_chant_play_pause_button')),
        findsNothing,
      );
      expect(tester.getSize(dragSurfaceFinder).width, closeTo(52.0, 1.0));

      // Release drag -> automatically returns to expanded capsule at new Y position
      await gesture.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(
        find.byKey(const ValueKey('floating_chant_play_pause_button')),
        findsOneWidget,
      );
      expect(tester.getTopLeft(dragSurfaceFinder).dy, greaterThan(initialTop + 80));
    },
  );

  test('new floating chant head strings have Hindi and Nepali translations', () {
    const keys = [
      'Tap to open',
      'Previous verse',
      'Next verse',
      'Pause chant',
      'Resume chant',
      'Go to source',
      'Stop chant',
      'Paused',
    ];
    for (final k in keys) {
      expect(
        UiCopy.translate(k, AppLanguage.hindi),
        isNot(k),
        reason: 'Missing Hindi translation: $k',
      );
      expect(
        UiCopy.translate(k, AppLanguage.nepali),
        isNot(k),
        reason: 'Missing Nepali translation: $k',
      );
    }
  });
}
