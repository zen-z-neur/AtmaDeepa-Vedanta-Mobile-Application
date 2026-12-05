import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_controller.dart';
import 'screens/explore_screen.dart';
import 'app_localizations.dart';
import 'app_theme.dart';
import 'content_catalog.dart';
import 'services/cloud_asset_manager.dart';
import 'services/gemini_key_pool.dart';
import 'screens/acharya_screen.dart';
import 'screens/atma_calendar_screen.dart';
import 'screens/dipa_hub_screen.dart';
import 'screens/daily_quiz_screen.dart';
import 'screens/grantha_vaani_screen.dart';
import 'screens/sankalpa_screen.dart';
import 'quiz/quiz_ai_context.dart';
import 'screens/home_screen.dart';
import 'screens/library_screens.dart';
import 'screens/login_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/preparing_sanctuary_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/reader_screen.dart';
import 'screens/book_chapter_screen.dart';
import 'screens/direct_reader_screen.dart';
import 'screens/guided_sadhana_screen.dart';
import 'screens/sadhana_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/startup_screens.dart';
import 'screens/streak_screen.dart';
import 'screens/study_screens.dart';
import 'screens/sangha_screens.dart';
import 'ui_components.dart';
import 'widgets/dipa_reward_overlay.dart';
import 'widgets/floating_chant_head.dart';

import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';

const _launchThemeChannel = MethodChannel('com.atmadeep.atmadeep/launch_theme');

Future<void> syncNativeLaunchTheme(ThemeMode themeMode) async {
  if (kIsWeb) return;
  try {
    await _launchThemeChannel.invokeMethod<void>(
      'setThemeMode',
      themeMode.name,
    );
  } on MissingPluginException {
    // Desktop, tests, and older platform runners have no native launch screen.
  } on PlatformException catch (e) {
    debugPrint('Native launch theme sync notice: $e');
  }
}

Future<({AppLanguage language, ThemeMode themeMode})>
loadInitialUiSettings() async {
  try {
    final preferences = SharedPreferencesAsync();
    final raw = await preferences.getString('atmadipa_ui_preferences_v2');
    if (raw != null) {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      final lang = AppLanguage.values.firstWhere(
        (value) => value.code == data['uiLanguage'],
        orElse: () => AppLanguage.english,
      );
      final theme = ThemeMode.values.firstWhere(
        (t) => t.name == data['theme'],
        orElse: () => ThemeMode.light,
      );
      return (language: lang, themeMode: theme);
    }
  } catch (e) {
    debugPrint('Initial UI settings load notice: $e');
  }
  return (language: AppLanguage.english, themeMode: ThemeMode.light);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  PaintingBinding.instance.imageCache.maximumSize = 150;
  PaintingBinding.instance.imageCache.maximumSizeBytes = 64 << 20;
  // Launch independent startup initializers before awaiting UI preferences so
  // the first splash frame paints immediately and overlaps background setup.
  final assetsReady = CloudAssetManager.instance.initialize();
  final coversReady = BookCoverRegistry.initialize();
  final settingsReady = loadInitialUiSettings();
  final firebaseReady =
      Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)
          .then<void>((_) {
            unawaited(GeminiKeyPool.instance.syncFromFirestore());
          })
          .catchError((Object e) {
            debugPrint('Firebase initialization notice: $e');
          });
  final startupReady = Future.wait<void>([
    assetsReady,
    coversReady,
    firebaseReady,
  ]).then((_) {});
  // Resolve the persisted appearance before the first Flutter frame. Otherwise
  // a returning Light/System user briefly sees the dark splash default before
  // the asynchronous settings read completes.
  final initialSettings = await settingsReady;
  await syncNativeLaunchTheme(initialSettings.themeMode);
  runApp(
    AtmadipaApp(
      initialLanguage: initialSettings.language,
      initialThemeMode: initialSettings.themeMode,
      initialSettingsReady: true,
      startupReady: startupReady,
    ),
  );
}

class AtmadipaApp extends StatefulWidget {
  const AtmadipaApp({
    super.key,
    this.controller,
    this.autoAdvanceSplash = true,
    this.initialLanguage = AppLanguage.english,
    this.initialThemeMode = ThemeMode.light,
    this.initialSettingsReady = false,
    this.startupReady,
  });
  final AppController? controller;
  final bool autoAdvanceSplash;
  final AppLanguage initialLanguage;
  final ThemeMode initialThemeMode;
  final bool initialSettingsReady;
  final Future<void>? startupReady;
  @override
  State<AtmadipaApp> createState() => _AtmadipaAppState();
}

class _AtmadipaAppState extends State<AtmadipaApp> with WidgetsBindingObserver {
  Timer? _dailyMidnight;
  Timer? _notificationTick;
  void _scheduleDailyVisit() {
    _dailyMidnight?.cancel();
    final now = DateTime.now();
    _dailyMidnight = Timer(
      DateTime(now.year, now.month, now.day + 1).difference(now),
      () {
        if (WidgetsBinding.instance.lifecycleState ==
            AppLifecycleState.resumed) {
          unawaited(app?.recordDailyAppOpen());
          unawaited(app?.refreshNotificationSchedule());
          _scheduleDailyVisit();
        }
      },
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (app != null && app!.connectivity.isMonitoring) {
        unawaited(
          app!.connectivity.checkConnection(notifyWhileChecking: false).then((
            online,
          ) {
            if (!online || app == null) return;
            unawaited(app!.syncLiveUpdatesOnResume());
            if (app!.auth.isAuthenticated) {
              unawaited(app!.triggerCloudSync(force: false));
            }
          }),
        );
      }
      unawaited(app?.recordDailyAppOpen());
      unawaited(app?.refreshNotificationSchedule());
      _scheduleDailyVisit();
    } else {
      _dailyMidnight?.cancel();
      if (state == AppLifecycleState.paused) {
        unawaited(app?.refreshNotificationSchedule());
      } else if (state == AppLifecycleState.detached) {
        unawaited(app?.speechService.clearChantCache());
      }
    }
  }

  @override
  void didHaveMemoryPressure() {
    super.didHaveMemoryPressure();
    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();
    Passage.clearSearchIndexCache();
  }

  final overlayObserver = GlassOverlayObserver();
  final _settingsReady = Completer<void>();
  final _splashRevealDone = Completer<void>();
  AppController? app;
  AppController? _listeningController;
  late AppLanguage _materialLanguage;
  late ThemeMode _materialThemeMode;
  StartupStage? _materialStage;
  String _materialOwner = 'guest';
  Timer? timer;
  Object? error;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scheduleDailyVisit();
    _notificationTick = Timer.periodic(const Duration(minutes: 1), (_) {
      if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed &&
          app?.stage == StartupStage.ready &&
          app?.route.destination == Destination.home) {
        app?.notifyContentUpdated();
      }
    });
    _materialLanguage = widget.initialLanguage;
    _materialThemeMode = widget.initialThemeMode;
    if (widget.controller != null) {
      _settingsReady.complete();
      app = widget.controller;
      _attachController(app);
      if (app!.stage == StartupStage.splash && widget.autoAdvanceSplash) {
        timer = Timer(SplashScreen.displayDuration, () => app?.finishSplash());
      }
    } else {
      if (widget.initialSettingsReady) {
        _settingsReady.complete();
      }
      _load();
    }
  }

  void _attachController(AppController? controller) {
    if (identical(_listeningController, controller)) return;
    _listeningController?.removeListener(_onControllerChanged);
    _listeningController = controller;
    if (controller != null) {
      _materialLanguage = controller.uiLanguage;
      _materialThemeMode = controller.themeMode;
      _materialStage = controller.stage;
      _materialOwner = controller.auth.currentUser?.id ?? 'guest';
      controller.addListener(_onControllerChanged);
    }
  }

  void _onControllerChanged() {
    final controller = _listeningController;
    if (!mounted || controller == null) return;
    final themeChanged = _materialThemeMode != controller.themeMode;
    final nextStage = controller.stage;
    final nextOwner = controller.auth.currentUser?.id ?? 'guest';
    if (_materialLanguage != controller.uiLanguage ||
        themeChanged ||
        _materialStage != nextStage ||
        _materialOwner != nextOwner) {
      setState(() {
        _materialLanguage = controller.uiLanguage;
        _materialThemeMode = controller.themeMode;
        _materialStage = nextStage;
        _materialOwner = nextOwner;
      });
      if (themeChanged) {
        unawaited(syncNativeLaunchTheme(controller.themeMode));
      }
    }
  }

  @override
  void didUpdateWidget(covariant AtmadipaApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.controller, widget.controller) &&
        widget.controller != null) {
      app = widget.controller;
      _attachController(app);
      _onControllerChanged();
    }
  }

  Future<void> _load() async {
    final launchClock = Stopwatch()..start();
    if (!widget.initialSettingsReady) {
      unawaited(_loadStartupSettings());
    }
    final loadFuture = loadApplication(startupReady: widget.startupReady);
    try {
      final loaded = await loadFuture;
      if (!mounted) {
        loaded.dispose();
        return;
      }
      // Start the first-launch network probe right away so it finishes during
      // the remaining splash reveal instead of delaying after it.
      if (loaded.isFirstTimeLaunch) {
        unawaited(
          loaded.connectivity.checkConnection(notifyWhileChecking: false),
        );
      }
      await _settingsReady.future.timeout(
        const Duration(seconds: 2),
        onTimeout: () => null,
      );
      await _splashRevealDone.future.timeout(
        const Duration(milliseconds: 3500),
        onTimeout: () => null,
      );
      final remaining = SplashScreen.displayDuration - launchClock.elapsed;
      final hold = remaining > const Duration(milliseconds: 380)
          ? remaining
          : const Duration(milliseconds: 380);
      await Future.delayed(hold);
      if (!mounted) {
        loaded.dispose();
        return;
      }
      app = loaded;
      _attachController(loaded);
      await loaded.checkFirstLaunchAndFinishSplash();
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) setState(() => error = e);
    }
  }

  Future<void> _loadStartupSettings() async {
    try {
      final settings = await loadInitialUiSettings();
      if (mounted) {
        setState(() {
          _materialLanguage = settings.language;
          _materialThemeMode = settings.themeMode;
        });
      }
    } finally {
      if (!_settingsReady.isCompleted) _settingsReady.complete();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _dailyMidnight?.cancel();
    timer?.cancel();
    _notificationTick?.cancel();
    _listeningController?.removeListener(_onControllerChanged);
    overlayObserver.dispose();
    if (widget.controller == null) app?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Keep one widget tree while the catalog loads so the centered splash
    // animation is preserved instead of starting over at the loading handoff.
    final effectiveController = app ?? widget.controller;
    return MaterialApp(
      title: 'ĀtmaDīpa — Light Yourself',
      debugShowCheckedModeBanner: false,
      // Use the same gentle rubber-band boundary on every platform. The
      // custom behavior suppresses Android's glow without suppressing motion.
      scrollBehavior: const AtmaScrollBehavior(),
      navigatorObservers: [overlayObserver],
      theme: atmaTheme(Brightness.light, _materialLanguage),
      darkTheme: atmaTheme(Brightness.dark, _materialLanguage),
      themeMode: _materialThemeMode,
      locale: _materialLanguage.locale,
      supportedLocales: AppLanguage.values.map((value) => value.locale),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) => AtmaLocaleScope(
        language: _materialLanguage,
        child: DipaRewardHost(
          wallet: effectiveController?.dipti,
          owner: effectiveController?.auth.currentUser?.id ?? 'guest',
          enabled: effectiveController?.stage == StartupStage.ready,
          child: AtmaBackdrop(
            child: Stack(
              fit: StackFit.expand,
              children: [
                child ?? const SizedBox.shrink(),
                if (effectiveController != null &&
                    effectiveController.stage == StartupStage.ready)
                  Positioned.fill(
                    child: FloatingChantHead(app: effectiveController),
                  ),
              ],
            ),
          ),
        ),
      ),
      home: Builder(
        builder: (context) => GlassSceneBlur(
          observer: overlayObserver,
          child: AnnotatedRegion<SystemUiOverlayStyle>(
            value: Theme.of(context).brightness == Brightness.dark
                ? SystemUiOverlayStyle.light
                : SystemUiOverlayStyle.dark,
            child: AnimatedSwitcher(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 340),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeOutCubic,
                ),
                child: RepaintBoundary(child: child),
              ),
              child: KeyedSubtree(
                key: ValueKey(
                  error ?? effectiveController?.stage ?? StartupStage.splash,
                ),
                child: error != null
                    ? _loadError()
                    : switch (effectiveController?.stage ??
                          StartupStage.splash) {
                        StartupStage.splash => SplashScreen(
                          app: app,
                          settingsReady: _settingsReady.future,
                          onRevealComplete: () {
                            if (!_splashRevealDone.isCompleted) {
                              _splashRevealDone.complete();
                            }
                          },
                        ),
                        StartupStage.language => LanguageSelectionScreen(
                          app: app!,
                        ),
                        StartupStage.onboarding => OnboardingScreen(
                          app: app!,
                        ),
                        StartupStage.welcome => WelcomeScreen(app: app!),
                        StartupStage.auth => LoginScreen(app: app!),
                        StartupStage.preparingSanctuary =>
                          PreparingSanctuaryScreen(app: app!),
                        StartupStage.ready => ApplicationShell(app: app!),
                      },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _loadError() => Scaffold(
    body: SafeArea(
      child: ContentList(
        children: [
          const SizedBox(height: 60),
          const Center(child: BrandLogo(size: 80)),
          const EmptyState(
            icon: Icons.menu_book_outlined,
            title: 'The library could not open',
            message: 'Please try again.',
          ),
          AtmaFilledButton(
            onPressed: () {
              setState(() => error = null);
              _load();
            },
            child: const AtmaText('Retry'),
          ),
        ],
      ),
    ),
  );
}

class ApplicationShell extends StatefulWidget {
  const ApplicationShell({super.key, required this.app});
  final AppController app;

  @override
  State<ApplicationShell> createState() => _ApplicationShellState();
}

class _ApplicationShellState extends State<ApplicationShell> {
  static const List<Destination> _dockTabs = [
    Destination.home,
    Destination.darshanam,
    Destination.dictionary,
    Destination.sangha,
  ];

  AppController get app => widget.app;
  final PageStorageBucket _bucket = PageStorageBucket();
  final ValueNotifier<bool> _pageIsScrolling = ValueNotifier<bool>(false);
  final Set<Destination> _visitedTabs = {Destination.home};
  String _tabCacheOwner = '';

  @override
  void initState() {
    super.initState();
    app.sangha.start();
  }

  @override
  void dispose() {
    _pageIsScrolling.dispose();
    super.dispose();
  }

  bool _trackPageScroll(ScrollNotification notification) {
    if (notification.metrics.axis != Axis.vertical) return false;
    // Skip scroll tracking completely when the bottom dock is not visible
    // (Reader, Grantha Vaani, Quick Read, Scripture overview).
    if (!_dockTabs.contains(app.route.destination) || app.fullscreen) {
      if (_pageIsScrolling.value) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _pageIsScrolling.value = false;
        });
      }
      return false;
    }
    final bool value;
    if (notification is ScrollStartNotification) {
      value = true;
    } else if (notification is ScrollEndNotification) {
      value = false;
    } else {
      return false;
    }
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _pageIsScrolling.value = value;
      });
    } else {
      _pageIsScrolling.value = value;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) => _buildShell(context),
    );
  }

  Widget _buildShell(BuildContext context) {
    final destination = app.route.destination;
    final showNav =
        [
          Destination.home,
          Destination.darshanam,
          Destination.dictionary,
          Destination.sangha,
        ].contains(destination) &&
        !app.fullscreen &&
        MediaQuery.viewInsetsOf(context).bottom == 0;
    final owner = app.auth.currentUser?.id ?? 'guest';
    if (_tabCacheOwner != owner) {
      _tabCacheOwner = owner;
      _visitedTabs
        ..clear()
        ..add(Destination.home);
    }
    final isDockTab = _dockTabs.contains(destination);
    if (isDockTab) {
      _visitedTabs.add(destination);
    }
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (app.readerDrawerOpen) {
          app.closeReaderDrawer?.call();
          return;
        }
        if (!app.back()) _departure(context);
      },
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        extendBody: true,
        body: AtmaToastInset(
          extraBottom: showNav
              ? (MediaQuery.textScalerOf(context).scale(11) > 16 ? 112.0 : 92.0)
              : 0.0,
          child: NotificationListener<ScrollNotification>(
            onNotification: _trackPageScroll,
            child: Stack(
              fit: StackFit.expand,
              children: [
                for (final tab in _dockTabs)
                  if (_visitedTabs.contains(tab))
                    KeyedSubtree(
                      key: ValueKey('dock_tab_${_tabCacheOwner}_${tab.name}'),
                      child: Offstage(
                        offstage: destination != tab,
                        child: TickerMode(
                          enabled: destination == tab,
                          child: IgnorePointer(
                            ignoring: destination != tab,
                            child: RepaintBoundary(
                              child: _OffstageTabFreeze(
                                active: destination == tab,
                                builder: (_) => _page(AppRoute(tab)),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                AnimatedSwitcher(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 150),
                  reverseDuration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 130),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  layoutBuilder: (currentChild, previousChildren) => Stack(
                    fit: StackFit.expand,
                    children: <Widget>[...previousChildren, ?currentChild],
                  ),
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: CurvedAnimation(
                      parent: animation,
                      curve: Curves.easeOutQuad,
                    ),
                    child: RepaintBoundary(child: child),
                  ),
                  child: isDockTab
                      ? const SizedBox.shrink(
                          key: ValueKey('dock_tab_overlay_empty'),
                        )
                      : KeyedSubtree(
                          key: ValueKey(app.route),
                          child: RepaintBoundary(child: _page(app.route)),
                        ),
                ),
              ],
            ),
          ),
        ),
        bottomNavigationBar: showNav
            ? ListenableBuilder(
                listenable: app.sangha,
                builder: (context, _) => ValueListenableBuilder<bool>(
                  valueListenable: _pageIsScrolling,
                  builder: (context, isScrolling, _) => AtmaNavigationDock(
                    app: app,
                    destination: destination,
                    scrolling: isScrolling,
                    sanghaUnreadCount: app.sangha.unreadActivityCount,
                  ),
                ),
              )
            : null,
      ),
    );
  }

  String? _chapterAiPrompt(String? routeId, AppController app) {
    if (routeId == null || !routeId.startsWith('chapter:')) return null;
    final parts = routeId.split(':');
    if (parts.length != 3) return null;
    final scriptureId = parts[1];
    final chapterNum = int.tryParse(parts[2]);
    if (chapterNum == null) return null;
    final sc = app.catalog.scriptures
        .where((s) => s.id == scriptureId)
        .firstOrNull;
    final ch = app.catalog.chapterFor(scriptureId, chapterNum);
    if (sc == null || ch == null) return null;
    final lang = app.readingLanguage;
    final scTitle = sc.titleFor(lang);
    final chTitle = ch.titleFor(lang);
    return switch (lang) {
      AppLanguage.hindi =>
        '$scTitle — $chTitle का आध्यात्मिक और वेदान्ती तात्पर्य समझाइए।',
      AppLanguage.nepali =>
        '$scTitle — $chTitle को आध्यात्मिक र वेदान्ती तात्पर्य बुझाइदिनुहोस्।',
      AppLanguage.english =>
        'Explain the inner spiritual and Vedantic significance of $scTitle — $chTitle.',
    };
  }

  Widget _page(AppRoute route) {
    final pageWidget = switch (route.destination) {
      Destination.home => HomeScreen(app: app),
      Destination.explore => ExploreScreen(app: app),
      Destination.darshanam => DarshanamScreen(app: app),
      Destination.category => CategoryScreen(
        app: app,
        category: route.category,
      ),
      Destination.scripture => ScriptureDescriptionScreen(
        app: app,
        scripture: app.catalog.scripture(route.id!),
      ),
      Destination.reader || Destination.verseDetail => ReaderScreen(app: app),
      Destination.bookReader => BookChapterScreen(
        app: app,
        scriptureId: route.id ?? app.activeDirectScriptureId ?? '',
      ),
      Destination.directReader => DirectReaderScreen(
        app: app,
        scriptureId: route.id ?? app.activeDirectScriptureId ?? '',
      ),
      Destination.granthaVaani => GranthaVaaniScreen(
        app: app,
        scriptureId: route.id,
      ),
      Destination.dictionary => DictionaryScreen(app: app),
      Destination.wordDetail => WordDetailScreen(
        app: app,
        wordId: route.id ?? '',
      ),
      Destination.acharya => AcharyaScreen(
        app: app,
        verseId:
            (route.id?.startsWith('quiz:') == true ||
                route.id?.startsWith('chapter:') == true)
            ? null
            : route.id,
        initialQuestion:
            quizAiPrompt(route.id, app.uiLanguage, catalog: app.catalog) ??
            _chapterAiPrompt(route.id, app),
        quizFollowUp: route.id?.startsWith('quiz:') == true,
        inquiryLanguage: route.id?.startsWith('quiz:') == true
            ? app.uiLanguage
            : (route.id?.startsWith('chapter:') == true
                  ? app.readingLanguage
                  : null),
      ),
      Destination.saved => SavedScreen(app: app),
      Destination.sangha => SanghaScreen(app: app),
      Destination.sanghaCircle => SanghaCircleScreen(
        app: app,
        circleId: route.id ?? '',
      ),
      Destination.sanghaThread => SanghaThreadScreen(
        app: app,
        postId: route.id ?? '',
      ),
      Destination.sanghaSaved => SanghaSavedScreen(app: app),
      Destination.sanghaModeration => SanghaModerationScreen(app: app),
      Destination.sanghaActivity => SanghaActivityScreen(app: app),
      Destination.search => SearchScreen(app: app, initialQuery: route.id),
      Destination.concepts => ConceptsScreen(app: app),
      Destination.concept => ConceptsScreen(app: app, conceptId: route.id),
      Destination.settings => SettingsScreen(app: app, targetSection: route.id),
      Destination.profile => ProfileScreen(app: app, targetSection: route.id),
      Destination.dipaHub => DipaHubScreen(app: app),
      Destination.dailyQuiz => DailyQuizScreen(app: app),
      Destination.sankalpa => SankalpaScreen(app: app),
      Destination.sadhana => SadhanaScreen(
        app: app,
        initialPracticeId: route.id,
      ),
      Destination.sadhanaGuided => GuidedSadhanaScreen(
        app: app,
        practiceId: route.id ?? '',
      ),
      Destination.sadhanaExperiences => SadhanaAllExperiencesScreen(
        app: app,
        practiceId: route.id ?? '',
      ),
      Destination.streak => StreakScreen(app: app, onBack: app.back),
      Destination.calendar => AtmaCalendarScreen(app: app),
    };
    return PageStorage(
      bucket: _bucket,
      key: PageStorageKey<String>(route.routeKey),
      child: pageWidget,
    );
  }

  void _departure(BuildContext context) => showGlassBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * .9,
    ),
    builder: (sheet) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const BrandLogo(size: 55),
            const SizedBox(height: 15),
            AtmaText(
              'Pause your journey',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 7),
            AtmaText(
              'Your reading place is kept for your return.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AtmaColors.muted(context)),
            ),
            const SizedBox(height: 18),
            ListTile(
              leading: const Icon(Icons.menu_book_outlined),
              title: const AtmaText('Continue reading'),
              onTap: () {
                Navigator.pop(sheet);
                app.resumeReading();
              },
            ),
            ListTile(
              leading: const Icon(Icons.bookmark_border_rounded),
              title: const AtmaText('Saved verses'),
              onTap: () {
                Navigator.pop(sheet);
                app.go(Destination.saved);
              },
            ),
            ListTile(
              leading: const Icon(Icons.settings_outlined),
              title: const AtmaText('Settings'),
              onTap: () {
                Navigator.pop(sheet);
                app.openSettings();
              },
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(sheet),
                    child: const AtmaText('Stay here'),
                  ),
                ),
                if (Theme.of(context).platform == TargetPlatform.android) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: AtmaFilledButton(
                      onPressed: () async {
                        await app.flushPreferences();
                        await SystemNavigator.pop();
                      },
                      child: const AtmaText('Close app'),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

/// Preserves an offstage dock tab's last built widget subtree so global
/// controller updates (for example Reader/Grantha Vaani state) never rebuild
/// invisible Home, Scriptures, Dictionary, or Sangha tabs.
class _OffstageTabFreeze extends StatefulWidget {
  const _OffstageTabFreeze({
    required this.active,
    required this.builder,
  });

  final bool active;
  final WidgetBuilder builder;

  @override
  State<_OffstageTabFreeze> createState() => _OffstageTabFreezeState();
}

class _OffstageTabFreezeState extends State<_OffstageTabFreeze> {
  Widget? _cached;

  @override
  Widget build(BuildContext context) {
    if (widget.active || _cached == null) {
      _cached = widget.builder(context);
    }
    return _cached!;
  }
}
