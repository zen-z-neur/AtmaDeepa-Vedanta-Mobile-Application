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
import 'screens/direct_reader_screen.dart';
import 'screens/guided_sadhana_screen.dart';
import 'screens/sadhana_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/startup_screens.dart';
import 'screens/streak_screen.dart';
import 'screens/study_screens.dart';
import 'screens/sangha_screens.dart';
import 'ui_components.dart';
import 'widgets/atma_loading_indicator.dart';
import 'widgets/dipa_reward_overlay.dart';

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
  PaintingBinding.instance.imageCache.maximumSize = 80;
  PaintingBinding.instance.imageCache.maximumSizeBytes = 48 << 20;
  await CloudAssetManager.instance.initialize();
  await BookCoverRegistry.initialize();
  // Resolve the persisted appearance before the first Flutter frame. Otherwise
  // a returning Light/System user briefly sees the dark splash default before
  // the asynchronous settings read completes.
  final initialSettings = await loadInitialUiSettings();
  await syncNativeLaunchTheme(initialSettings.themeMode);
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    unawaited(GeminiKeyPool.instance.syncFromFirestore());
  } catch (e) {
    debugPrint('Firebase initialization notice: $e');
  }
  runApp(
    AtmadipaApp(
      initialLanguage: initialSettings.language,
      initialThemeMode: initialSettings.themeMode,
      initialSettingsReady: true,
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
  });
  final AppController? controller;
  final bool autoAdvanceSplash;
  final AppLanguage initialLanguage;
  final ThemeMode initialThemeMode;
  final bool initialSettingsReady;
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
          app!.connectivity.checkConnection().then((online) {
            if (online && app!.auth.isAuthenticated) {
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
  bool _materialReady = false;
  String _materialOwner = 'guest';
  Timer? timer;
  Object? error;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scheduleDailyVisit();
    _notificationTick = Timer.periodic(const Duration(minutes: 1), (_) {
      if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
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
      _materialReady = controller.stage == StartupStage.ready;
      _materialOwner = controller.auth.currentUser?.id ?? 'guest';
      controller.addListener(_onControllerChanged);
    }
  }

  void _onControllerChanged() {
    final controller = _listeningController;
    if (!mounted || controller == null) return;
    final themeChanged = _materialThemeMode != controller.themeMode;
    final nextReady = controller.stage == StartupStage.ready;
    final nextOwner = controller.auth.currentUser?.id ?? 'guest';
    if (_materialLanguage != controller.uiLanguage ||
        themeChanged ||
        _materialReady != nextReady ||
        _materialOwner != nextOwner) {
      setState(() {
        _materialLanguage = controller.uiLanguage;
        _materialThemeMode = controller.themeMode;
        _materialReady = nextReady;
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
    final loadFuture = loadApplication();
    try {
      final loaded = await loadFuture;
      if (!mounted) {
        loaded.dispose();
        return;
      }
      await _settingsReady.future.timeout(
        const Duration(seconds: 2),
        onTimeout: () => null,
      );
      await _splashRevealDone.future.timeout(
        const Duration(milliseconds: 3200),
        onTimeout: () => null,
      );
      final remaining = SplashScreen.displayDuration - launchClock.elapsed;
      if (remaining > Duration.zero) {
        await Future.delayed(remaining);
      }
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
    final animation =
        effectiveController ?? const AlwaysStoppedAnimation<double>(0);
    return MaterialApp(
      title: 'Vedanta — ĀtmaDīpa',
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
          child: AtmaBackdrop(child: child ?? const SizedBox.shrink()),
        ),
      ),
      home: Builder(
        builder: (context) => GlassSceneBlur(
          observer: overlayObserver,
          child: AnimatedBuilder(
            animation: animation,
            builder: (context, _) => AnnotatedRegion<SystemUiOverlayStyle>(
              value: Theme.of(context).brightness == Brightness.dark
                  ? SystemUiOverlayStyle.light
                  : SystemUiOverlayStyle.dark,
              child: AnimatedSwitcher(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 320),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: CurvedAnimation(
                    parent: animation,
                    curve: Curves.easeOut,
                  ),
                  child: ScaleTransition(
                    scale: Tween<double>(begin: 0.95, end: 1.0).animate(
                      CurvedAnimation(
                        parent: animation,
                        curve: Curves.easeOutCubic,
                      ),
                    ),
                    child: RepaintBoundary(child: child),
                  ),
                ),
                child: KeyedSubtree(
                  key: ValueKey(error ?? app?.stage ?? StartupStage.splash),
                  child: error != null
                      ? _loadError()
                      : switch (app?.stage ?? StartupStage.splash) {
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
  AppController get app => widget.app;
  final PageStorageBucket _bucket = PageStorageBucket();
  final ValueNotifier<bool> _pageIsScrolling = ValueNotifier<bool>(false);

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
    final destination = app.route.destination;
    final pageIsLoading = _pageIsLoading(app.route);
    final showNav =
        [
          Destination.home,
          Destination.darshanam,
          Destination.dictionary,
          Destination.sangha,
        ].contains(destination) &&
        !app.fullscreen &&
        MediaQuery.viewInsetsOf(context).bottom == 0;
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
                AnimatedSwitcher(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : destination == Destination.sadhanaGuided
                      ? const Duration(milliseconds: 480)
                      : destination == Destination.acharya
                      ? const Duration(milliseconds: 320)
                      : const Duration(milliseconds: 200),
                  reverseDuration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : destination == Destination.sadhanaGuided
                      ? const Duration(milliseconds: 340)
                      : const Duration(milliseconds: 180),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  layoutBuilder: (currentChild, previousChildren) => Stack(
                    fit: StackFit.expand,
                    children: <Widget>[...previousChildren, ?currentChild],
                  ),
                  transitionBuilder: (child, animation) {
                    final key = child.key;
                    final isAcharya =
                        destination == Destination.acharya ||
                        (key is ValueKey<AppRoute> &&
                            key.value.destination == Destination.acharya);
                    final isSadhanaGuided =
                        destination == Destination.sadhanaGuided ||
                        (key is ValueKey<AppRoute> &&
                            key.value.destination == Destination.sadhanaGuided);

                    if (isSadhanaGuided) {
                      return FadeTransition(
                        opacity: CurvedAnimation(
                          parent: animation,
                          curve: Curves.easeOutCubic,
                        ),
                        child: ScaleTransition(
                          scale: Tween<double>(begin: 0.96, end: 1.0).animate(
                            CurvedAnimation(
                              parent: animation,
                              curve: Curves.easeOutQuart,
                            ),
                          ),
                          child: RepaintBoundary(child: child),
                        ),
                      );
                    }

                    if (isAcharya) {
                      final slideAnimation =
                          Tween<Offset>(
                            begin: const Offset(0, 0.95),
                            end: Offset.zero,
                          ).animate(
                            CurvedAnimation(
                              parent: animation,
                              curve: Curves.easeOutCubic,
                              reverseCurve: Curves.easeInCubic,
                            ),
                          );
                      return SlideTransition(
                        position: slideAnimation,
                        child: FadeTransition(
                          opacity: animation,
                          child: RepaintBoundary(child: child),
                        ),
                      );
                    }

                    // All other destinations (bottom tabs, scriptures, verse reader, library, etc.):
                    // Pure smooth fade on empty canvas with zero sliding/flying animations.
                    return FadeTransition(
                      opacity: CurvedAnimation(
                        parent: animation,
                        curve: Curves.easeOutQuad,
                      ),
                      child: RepaintBoundary(child: child),
                    );
                  },
                  child: KeyedSubtree(
                    key: ValueKey(app.route),
                    child: RepaintBoundary(child: _page(app.route)),
                  ),
                ),
                if (pageIsLoading) const AtmaPageLoadingOverlay(),
                // Global minimal chant status bar when playing outside the active verse reader
                if (destination != Destination.sadhanaGuided)
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: _GlobalChantStatusBar(app: app),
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

  bool _pageIsLoading(AppRoute route) {
    if (app.isOffline) return false;
    if (route.destination == Destination.scripture && route.id != null) {
      return app.isScriptureLoading(route.id!);
    }
    if (route.destination == Destination.reader ||
        route.destination == Destination.verseDetail) {
      return app.isCurrentVerseLoading && !app.isVerseHydrated(app.currentId);
    }
    return false;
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
        verseId: route.id?.startsWith('quiz:') == true ? null : route.id,
        initialQuestion: quizAiPrompt(
          route.id,
          app.uiLanguage,
          catalog: app.catalog,
        ),
        quizFollowUp: route.id?.startsWith('quiz:') == true,
        inquiryLanguage: route.id?.startsWith('quiz:') == true
            ? app.uiLanguage
            : null,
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

/// Minimal, elegant global chant status bar that appears at the top of the screen
/// below the system bar when audio recitation/chanting is in progress or processing,
/// especially when navigated away from the verse reader.
class _GlobalChantStatusBar extends StatelessWidget {
  const _GlobalChantStatusBar({required this.app});

  final AppController app;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([app.speechService, app]),
      builder: (context, _) {
        final activeVerseId = app.activeChantingVerseId;
        final isChanting = app.isChanting;
        final isProcessing = app.isChantProcessing;
        final isActive = (isChanting || isProcessing) && activeVerseId != null;

        // Hide when inactive
        // Also if currently on Reader screen viewing the exact verse being chanted,
        // the reader screen already has prominent controls and indicators.
        final isViewingCurrentChantingVerse =
            ((app.route.destination == Destination.reader ||
                    app.route.destination == Destination.verseDetail) &&
                app.currentId == activeVerseId) ||
            app.route.destination == Destination.granthaVaani;

        final shouldShow = isActive && !isViewingCurrentChantingVerse;

        return AnimatedCrossFade(
          duration: const Duration(milliseconds: 250),
          firstCurve: Curves.easeOutCubic,
          secondCurve: Curves.easeInCubic,
          crossFadeState: shouldShow
              ? CrossFadeState.showFirst
              : CrossFadeState.showSecond,
          secondChild: const SizedBox.shrink(),
          firstChild: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
              child: Material(
                color: Colors.transparent,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: Theme.of(context).brightness == Brightness.dark
                          ? const [Color(0xFF3D2115), Color(0xFF26140C)]
                          : const [Color(0xFFFFF1E6), Color(0xFFFDE1CE)],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: Theme.of(context).brightness == Brightness.dark
                              ? 0.4
                              : 0.12,
                        ),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ],
                    border: Border.all(
                      color:
                          (Theme.of(context).brightness == Brightness.dark
                                  ? const Color(0xFFEA580C)
                                  : const Color(0xFFF97316))
                              .withValues(alpha: 0.4),
                      width: 1,
                    ),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () {
                      if (activeVerseId != null) {
                        app.openPassage(activeVerseId);
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 9,
                      ),
                      child: Row(
                        children: [
                          // Left animated audio indicator
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color:
                                  (Theme.of(context).brightness ==
                                              Brightness.dark
                                          ? const Color(0xFFEA580C)
                                          : const Color(0xFFF97316))
                                      .withValues(alpha: 0.18),
                            ),
                            alignment: Alignment.center,
                            child: isProcessing
                                ? SizedBox(
                                    width: 15,
                                    height: 15,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color:
                                          Theme.of(context).brightness ==
                                              Brightness.dark
                                          ? const Color(0xFFFF9E66)
                                          : const Color(0xFFEA580C),
                                    ),
                                  )
                                : Icon(
                                    Icons.graphic_eq_rounded,
                                    size: 18,
                                    color:
                                        Theme.of(context).brightness ==
                                            Brightness.dark
                                        ? const Color(0xFFFF9E66)
                                        : const Color(0xFFEA580C),
                                  ),
                          ),
                          const SizedBox(width: 12),

                          // Scripture & Verse reference details
                          Expanded(
                            child: Builder(
                              builder: (context) {
                                Passage? passage;
                                try {
                                  passage = app.catalog.findPassage(
                                    activeVerseId!,
                                  );
                                } catch (_) {}

                                Scripture? scripture;
                                if (passage != null) {
                                  try {
                                    scripture = app.catalog.scripture(
                                      passage.scriptureId,
                                    );
                                  } catch (_) {}
                                }

                                final scriptureTitle =
                                    scripture?.titleFor(app.uiLanguage) ??
                                    passage?.scriptureId ??
                                    'Scripture';
                                final verseLoc = passage != null
                                    ? '${passage.chapter}.${passage.number}'
                                    : '';

                                return Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      isProcessing
                                          ? 'Preparing Chant...'
                                          : 'Chanting $scriptureTitle $verseLoc'
                                                .trim(),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color:
                                            Theme.of(context).brightness ==
                                                Brightness.dark
                                            ? const Color(0xFFFFF0E6)
                                            : const Color(0xFF2E1508),
                                      ),
                                    ),
                                    const SizedBox(height: 1),
                                    Text(
                                      isProcessing
                                          ? 'Synthesizing Vedic pronunciation'
                                          : 'Tap to open reader',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color:
                                            Theme.of(context).brightness ==
                                                Brightness.dark
                                            ? const Color(0xFFC4A898)
                                            : const Color(0xFF7A6052),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),

                          const SizedBox(width: 8),

                          // Stop Button
                          IconButton(
                            iconSize: 22,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 34,
                              minHeight: 34,
                            ),
                            tooltip: 'Stop chant',
                            onPressed: () => app.stopChant(),
                            icon: Icon(
                              Icons.stop_circle_rounded,
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
