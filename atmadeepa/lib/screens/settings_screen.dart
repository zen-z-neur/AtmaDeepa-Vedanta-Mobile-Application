import 'dart:async';

import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../ui_components.dart';
import '../widgets/scripture_sync_card.dart';
import '../widgets/ai_settings_panel.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.app, this.targetSection});

  final AppController app;
  final String? targetSection;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  AppController get app => widget.app;

  final _scrollController = ScrollController();
  final _syncKey = GlobalKey();
  final _accountKey = GlobalKey();
  final _languageKey = GlobalKey();
  final _studyLanguageKey = GlobalKey();
  final _dateScriptKey = GlobalKey();
  final _appearanceKey = GlobalKey();
  final _readingKey = GlobalKey();
  final _layoutKey = GlobalKey();
  final _fontSizeKey = GlobalKey();
  final _sanskritFontKey = GlobalKey();
  final _keepAwakeKey = GlobalKey();
  final _audioKey = GlobalKey();
  final _aiKey = GlobalKey();
  final _privacyKey = GlobalKey();
  final _actionsKey = GlobalKey();
  final _aboutKey = GlobalKey();

  int _lastHandledEpoch = -1;
  GlobalKey? _highlightedKey;
  Timer? _highlightTimer;
  Timer? _scrollRetryTimer;

  @override
  void initState() {
    super.initState();
    widget.app.addListener(_handleAppRouteTarget);
    final initial = widget.targetSection ?? widget.app.route.id;
    if (initial != null) {
      _lastHandledEpoch = widget.app.settingsNavigationEpoch;
      _scrollToTargetSection(initial);
    }
  }

  @override
  void didUpdateWidget(covariant SettingsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final newTarget = widget.targetSection ?? widget.app.route.id;
    final oldTarget = oldWidget.targetSection ?? oldWidget.app.route.id;
    if (newTarget != null &&
        (newTarget != oldTarget ||
            widget.app.settingsNavigationEpoch != _lastHandledEpoch)) {
      _lastHandledEpoch = widget.app.settingsNavigationEpoch;
      _scrollToTargetSection(newTarget);
    }
  }

  void _handleAppRouteTarget() {
    if (widget.app.route.destination == Destination.settings) {
      final epoch = widget.app.settingsNavigationEpoch;
      final target = widget.app.route.id ?? widget.targetSection;
      if (target != null && epoch != _lastHandledEpoch) {
        _lastHandledEpoch = epoch;
        _scrollToTargetSection(target);
      }
    }
  }

  @override
  void dispose() {
    _highlightTimer?.cancel();
    _scrollRetryTimer?.cancel();
    widget.app.removeListener(_handleAppRouteTarget);
    _scrollController.dispose();
    super.dispose();
  }

  GlobalKey? _resolveTargetKey(String? target) {
    if (target == null) return null;
    final normalized = target.toLowerCase().trim().replaceAll('-', '_');
    return switch (normalized) {
      'sync' ||
      'scripture_sync' ||
      'offline' ||
      'download' ||
      'editions' ||
      'updates' => _syncKey,

      'account' ||
      'profile' ||
      'cloud' ||
      'backup' ||
      'sync_account' ||
      'cloud_backup' ||
      'user' ||
      'seeker' => _accountKey,

      'study_language' ||
      'reading_language' ||
      'verse_study_language' ||
      'verse_language' ||
      'meaning_language' => _studyLanguageKey,

      'language' ||
      'app_language' ||
      'ui_language' ||
      'interface_language' => _languageKey,

      'date' ||
      'date_system' ||
      'date_script' ||
      'calendar' ||
      'nepali_date' => _dateScriptKey,

      'appearance' ||
      'theme' ||
      'palette' ||
      'color' ||
      'colors' ||
      'dark_mode' ||
      'light_mode' ||
      'theme_mode' => _appearanceKey,

      'layout' ||
      'verse_layout' ||
      'layer' ||
      'layers' ||
      'layer_order' => _layoutKey,

      'size' ||
      'font_size' ||
      'shloka_size' ||
      'verse_size' ||
      'text_size' => _fontSizeKey,

      'font' || 'sanskrit_font' || 'fonts' || 'typography' => _sanskritFontKey,

      'keep_awake' || 'screen_awake' || 'awake' => _keepAwakeKey,

      'reading' || 'scripture_reading' => _readingKey,

      'audio' ||
      'voice' ||
      'chant' ||
      'chanting' ||
      'speech' ||
      'recitation' ||
      'tts' ||
      'sound' ||
      'pace' => _audioKey,

      'ai' ||
      'ai_settings' ||
      'ai_setup' ||
      'setup_ai' ||
      'setup' ||
      'acharya' ||
      'acharya_ai' ||
      'model' ||
      'preceptor' ||
      'gemini' ||
      'api_key' ||
      'provider' ||
      'developer' ||
      'dev' ||
      'dipa' ||
      'dipti' => _aiKey,

      'privacy' ||
      'data' ||
      'saved' ||
      'saved_verses' ||
      'security' => _privacyKey,

      'actions' ||
      'reset' ||
      'defaults' ||
      'journey' ||
      'replay' => _actionsKey,

      'about' => _aboutKey,

      _ => null,
    };
  }

  void _scrollToTargetSection(String target) {
    final key = _resolveTargetKey(target);
    if (key == null) return;

    void attemptScroll([int retriesLeft = 8]) {
      if (!mounted) return;
      final targetContext = key.currentContext;
      if (targetContext != null && targetContext.mounted) {
        Scrollable.ensureVisible(
          targetContext,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOutCubic,
          alignment: 0.04,
        );
        if (mounted) {
          setState(() => _highlightedKey = key);
          _highlightTimer?.cancel();
          _highlightTimer = Timer(const Duration(milliseconds: 2200), () {
            if (mounted && _highlightedKey == key) {
              setState(() => _highlightedKey = null);
            }
          });
        }
      } else if (retriesLeft > 0) {
        _scrollRetryTimer?.cancel();
        _scrollRetryTimer = Timer(const Duration(milliseconds: 60), () {
          attemptScroll(retriesLeft - 1);
        });
      }
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollRetryTimer?.cancel();
      attemptScroll();
    });
  }

  Widget _highlightWrap({required GlobalKey key, required Widget child}) {
    final isTarget = _highlightedKey == key;
    return KeyedSubtree(
      key: key,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: isTarget
              ? Border.all(
                  color: Theme.of(context).colorScheme.primary,
                  width: 2.2,
                )
              : Border.all(color: Colors.transparent, width: 2.2),
          color: isTarget
              ? Theme.of(context).colorScheme.primary.withValues(alpha: .06)
              : Colors.transparent,
        ),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: PageHeader(title: 'Settings', onBack: app.back),
    body: Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 780),
        child: SingleChildScrollView(
          controller: _scrollController,
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _highlightWrap(
                key: _accountKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionLabel('ACCOUNT'),
                    Panel(
                      padding: EdgeInsets.zero,
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        leading: SeekerAvatar(
                          avatarUrl: app.auth.currentUser?.avatarUrl,
                          displayName:
                              app.auth.currentUser?.displayName ?? 'Seeker',
                          gender: app.auth.currentUser?.gender,
                          size: 44,
                          fallbackToEmblem: false,
                        ),
                        title: AtmaText(
                          app.auth.isAuthenticated
                              ? (app.auth.currentUser?.displayName ?? 'Seeker')
                              : 'Guest / Offline Seeker',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: AtmaText(
                          app.auth.isAuthenticated
                              ? (app.auth.currentUser?.email.isNotEmpty == true
                                    ? app.auth.currentUser!.email
                                    : 'Signed In')
                              : 'Tap to sign in',
                          style: TextStyle(
                            fontSize: 12,
                            color: AtmaColors.muted(context),
                          ),
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => app.go(Destination.profile),
                      ),
                    ),
                  ],
                ),
              ),
              _highlightWrap(
                key: _appearanceKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionLabel('APPEARANCE & LANGUAGE'),
                    Panel(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AtmaText(
                            'Color Theme',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          AtmaText(
                            'Sacred Parchment, Temple Night, or your device theme.',
                            style: TextStyle(color: AtmaColors.muted(context)),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              for (final (mode, titleKey, iconData) in const [
                                (
                                  ThemeMode.light,
                                  'Light',
                                  Icons.light_mode_rounded,
                                ),
                                (
                                  ThemeMode.dark,
                                  'Dark',
                                  Icons.dark_mode_rounded,
                                ),
                                (
                                  ThemeMode.system,
                                  'System',
                                  Icons.brightness_auto_rounded,
                                ),
                              ]) ...[
                                Expanded(
                                  child: _ThemeSelectionButton(
                                    label: context.tr(titleKey),
                                    icon: iconData,
                                    isSelected: app.themeMode == mode,
                                    onTap: () => app.setTheme(mode),
                                  ),
                                ),
                                if (mode != ThemeMode.system)
                                  const SizedBox(width: 8),
                              ],
                            ],
                          ),
                          const SizedBox(height: 14),
                          const Divider(height: 1),
                          const SizedBox(height: 14),
                          _highlightWrap(
                            key: _languageKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                AtmaText(
                                  'App language',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium,
                                ),
                                const SizedBox(height: 4),
                                AtmaText(
                                  'Choose interface language. Original Sanskrit verses remain unchanged.',
                                  style: TextStyle(
                                    color: AtmaColors.muted(context),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                SizedBox(
                                  width: double.infinity,
                                  child: SegmentedButton<AppLanguage>(
                                    showSelectedIcon: false,
                                    segments: [
                                      for (final language in AppLanguage.values)
                                        ButtonSegment(
                                          value: language,
                                          label: AtmaText(
                                            language.labelFor(app.uiLanguage),
                                            translate: false,
                                          ),
                                        ),
                                    ],
                                    selected: {app.uiLanguage},
                                    onSelectionChanged: (value) =>
                                        app.setUiLanguage(value.single),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          const Divider(height: 1),
                          const SizedBox(height: 14),
                          _highlightWrap(
                            key: _studyLanguageKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                AtmaText(
                                  'Verse Study Language',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium,
                                ),
                                const SizedBox(height: 4),
                                AtmaText(
                                  'Language for verse meaning, commentary, and word breakdown.',
                                  style: TextStyle(
                                    color: AtmaColors.muted(context),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                SizedBox(
                                  width: double.infinity,
                                  child: SegmentedButton<AppLanguage>(
                                    showSelectedIcon: false,
                                    segments: [
                                      for (final language in AppLanguage.values)
                                        ButtonSegment(
                                          value: language,
                                          label: AtmaText(
                                            language.labelFor(app.uiLanguage),
                                            translate: false,
                                          ),
                                        ),
                                    ],
                                    selected: {app.readingLanguage},
                                    onSelectionChanged: (value) =>
                                        app.setReadingLanguage(value.single),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          const Divider(height: 1),
                          const SizedBox(height: 14),
                          _highlightWrap(
                            key: _dateScriptKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                AtmaText(
                                  'Date & Calendar System',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium,
                                ),
                                const SizedBox(height: 4),
                                AtmaText(
                                  'Select script style for Nepali (Bikram Sambat) and English (Gregorian) dates.',
                                  style: TextStyle(
                                    color: AtmaColors.muted(context),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                SizedBox(
                                  width: double.infinity,
                                  child: SegmentedButton<AppDateScript>(
                                    showSelectedIcon: false,
                                    segments: [
                                      ButtonSegment(
                                        value: AppDateScript.nepali,
                                        label: AtmaText(
                                          'नेपाली (वि.सं.)',
                                          translate: false,
                                        ),
                                      ),
                                      ButtonSegment(
                                        value: AppDateScript.english,
                                        label: AtmaText(
                                          'English (A.D.)',
                                          translate: false,
                                        ),
                                      ),
                                    ],
                                    selected: {app.dateScript},
                                    onSelectionChanged: (value) =>
                                        app.setDateScript(value.single),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              _highlightWrap(
                key: _readingKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionLabel('SCRIPTURE READING'),
                    Panel(
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: [
                          _highlightWrap(
                            key: _sanskritFontKey,
                            child: ListTile(
                              leading: const Icon(Icons.font_download_rounded),
                              title: const AtmaText('Sanskrit Verse Font'),
                              subtitle: AtmaText(
                                '${app.sanskritFont} · ${popularSanskritFonts.length} classic Devanagari fonts',
                                translate: false,
                              ),
                              trailing: const Icon(Icons.chevron_right_rounded),
                              onTap: () => showSanskritFontPicker(context, app),
                            ),
                          ),
                          const Divider(height: 1),
                          _highlightWrap(
                            key: _fontSizeKey,
                            child: ListTile(
                              leading: const Icon(Icons.format_size_rounded),
                              title: const AtmaText('Sanskrit Verse Font Size'),
                              subtitle: AtmaText(
                                '${context.tr(app.fontScale < .95
                                    ? 'Small · लघु'
                                    : app.fontScale > 1.1
                                    ? 'Large · दीर्घ'
                                    : 'Medium · मध्यम')} · ${context.tr('Sanskrit shlokas only')}',
                                translate: false,
                              ),
                              trailing: const Icon(Icons.chevron_right_rounded),
                              onTap: () => showSizePicker(context, app),
                            ),
                          ),
                          const Divider(height: 1),
                          _highlightWrap(
                            key: _layoutKey,
                            child: ListTile(
                              leading: const Icon(Icons.tune_rounded),
                              title: const AtmaText('Verse Layout'),
                              subtitle: const AtmaText(
                                'Reorder sections and configure visibility.',
                              ),
                              trailing: const Icon(Icons.chevron_right_rounded),
                              onTap: () => showLayerEditor(context, app),
                            ),
                          ),
                          const Divider(height: 1),
                          _highlightWrap(
                            key: _keepAwakeKey,
                            child: SwitchListTile(
                              secondary: const Icon(
                                Icons.screen_lock_portrait_outlined,
                              ),
                              title: const AtmaText('Keep Screen Awake'),
                              subtitle: const AtmaText(
                                'Continue reading without the display timing out.',
                              ),
                              value: app.keepAwake,
                              onChanged: app.setKeepAwake,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              _highlightWrap(
                key: _audioKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionLabel('CHANTING VOICE & AUDIO'),
                    Panel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AtmaText(
                            'Voice Engine',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          AtmaText(
                            'Choose how verses will be recited.',
                            style: TextStyle(color: AtmaColors.muted(context)),
                          ),
                          const SizedBox(height: 12),
                          for (final engine in const [
                            (
                              'Device TTS',
                              'Offline recitation using an installed device voice.',
                              Icons.phone_android_rounded,
                            ),
                            (
                              'AI powered TTS',
                              'Generated recitation with a Sanskrit Acharya reciter.',
                              Icons.auto_awesome_outlined,
                            ),
                          ])
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: ListTile(
                                dense: true,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(13),
                                  side: BorderSide(
                                    color:
                                        (engine.$1 == 'Device TTS' &&
                                                (app.speechEngine ==
                                                        'Device TTS' ||
                                                    app.speechEngine ==
                                                        'Device Voice')) ||
                                            (engine.$1 == 'AI powered TTS' &&
                                                (app.speechEngine ==
                                                        'AI powered TTS' ||
                                                    app.speechEngine ==
                                                        'Gemini AI Voice'))
                                        ? Theme.of(context).colorScheme.primary
                                        : AtmaColors.line(context),
                                  ),
                                ),
                                leading: Icon(engine.$3),
                                title: AtmaText(engine.$1),
                                subtitle: AtmaText(
                                  engine.$2,
                                  style: const TextStyle(fontSize: 12),
                                ),
                                trailing: Icon(
                                  (engine.$1 == 'Device TTS' &&
                                              (app.speechEngine ==
                                                      'Device TTS' ||
                                                  app.speechEngine ==
                                                      'Device Voice')) ||
                                          (engine.$1 == 'AI powered TTS' &&
                                              (app.speechEngine ==
                                                      'AI powered TTS' ||
                                                  app.speechEngine ==
                                                      'Gemini AI Voice'))
                                      ? Icons.radio_button_checked
                                      : Icons.radio_button_off,
                                ),
                                onTap: () {
                                  app.speechEngine = engine.$1;
                                  app.changed();
                                },
                              ),
                            ),
                          if (app.speechEngine == 'AI powered TTS' ||
                              app.speechEngine == 'Gemini AI Voice') ...[
                            const SizedBox(height: 12),
                            AtmaText(
                              'Sanskrit Reciter',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                for (final reciter in SanskritReciterVoice.all)
                                  ChoiceChip(
                                    label: AtmaText(
                                      reciter.label,
                                      translate: false,
                                    ),
                                    selected:
                                        SanskritReciterVoice.normalizeId(
                                          app.speechVoice,
                                        ) ==
                                        reciter.id,
                                    onSelected: (_) {
                                      app.speechVoice = reciter.id;
                                      app.changed();
                                    },
                                  ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            AtmaText(
                              SanskritReciterVoice.byId(app.speechVoice)
                                  .subtitle,
                              translate: false,
                              style: TextStyle(
                                fontSize: 12,
                                color: AtmaColors.muted(context),
                              ),
                            ),
                          ],
                          const SizedBox(height: 14),
                          AtmaText(
                            'Chanting Pace',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              for (final pace in const [
                                'Slow',
                                'Balanced',
                                'Quick',
                              ])
                                ChoiceChip(
                                  label: AtmaText(
                                    pace == 'Quick' ? 'Quick (Default)' : pace,
                                  ),
                                  selected: app.pace == pace,
                                  onSelected: (_) {
                                    app.pace = pace;
                                    app.changed();
                                  },
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              _highlightWrap(
                key: _syncKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionLabel('OFFLINE SCRIPTURES'),
                    ScriptureSyncCard(app: app, detailed: true),
                  ],
                ),
              ),
              _highlightWrap(
                key: _privacyKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionLabel('DATA & PRIVACY'),
                    Panel(
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: [
                          ListTile(
                            leading: const Icon(Icons.bookmark_border_rounded),
                            title: const AtmaText('Saved Verses'),
                            subtitle: AtmaText(
                              '${app.savedIds.length} saved verses',
                            ),
                            trailing: TextButton(
                              onPressed: () => _confirm(
                                'Clear saved verses?',
                                'Remove all saved verses from this app? Scripture content and reading preferences are kept.',
                                () => app.savedIds.clear(),
                              ),
                              child: const AtmaText('Clear'),
                            ),
                          ),
                          const Divider(height: 1),
                          const ListTile(
                            leading: Icon(Icons.lock_outline_rounded),
                            title: AtmaText('Private & secure'),
                            subtitle: AtmaText(
                              'API keys stay in secure storage. AI requests send your verse or question to your chosen provider.',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              _highlightWrap(
                key: _actionsKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionLabel('ACTIONS & RESET'),
                    Panel(
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: [
                          ListTile(
                            key: const ValueKey(
                              'reset_profile_settings_button',
                            ),
                            leading: const Icon(Icons.person_off_outlined),
                            title: const AtmaText(
                              'Reset Profile Settings to Default',
                            ),
                            subtitle: const AtmaText(
                              'Reset seeker title, spiritual intent, custom avatar, age, and occupation.',
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () => _confirm(
                              'Reset Profile Settings to Default?',
                              'This resets your custom seeker title, spiritual intent, avatar, age, and occupation to default values. Your saved verses and notes are kept.',
                              () => unawaited(app.resetProfileSettings()),
                            ),
                          ),
                          const Divider(height: 1),
                          ListTile(
                            leading: const Icon(Icons.restart_alt_rounded),
                            title: const AtmaText(
                              'Restore Appearance & Audio Defaults',
                            ),
                            subtitle: const AtmaText(
                              'Reset theme, Sanskrit font, verse size, layout, reciter voice, and pace.',
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () => _confirm(
                              'Restore default preferences?',
                              'Reset theme, verse size, text layers, voice and screen-awake settings?',
                              app.resetAppearance,
                            ),
                          ),
                          const Divider(height: 1),
                          ListTile(
                            leading: const Icon(
                              Icons.cleaning_services_outlined,
                            ),
                            title: const AtmaText(
                              'Clear Reading Progress & Notes',
                            ),
                            subtitle: AtmaText(
                              '${app.positions.length} active reading places · ${app.verseNotes.length} notes',
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () => _confirm(
                              'Clear Reading Progress & Notes?',
                              'Clear active scripture reading places and personal verse notes?',
                              app.clearReadingProgressAndNotes,
                            ),
                          ),
                          const Divider(height: 1),
                          ListTile(
                            leading: const Icon(Icons.explore_outlined),
                            title: const AtmaText('Replay Spiritual Journey'),
                            subtitle: const AtmaText(
                              'Return to the introduction and intention selection.',
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: app.replayJourney,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              _highlightWrap(
                key: _aboutKey,
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SectionLabel('ABOUT'),
                    Panel(
                      child: Column(
                        children: [
                          BrandLogo(size: 56),
                          SizedBox(height: 12),
                          AtmaText(
                            'Vedanta — ĀtmaDīpa',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          SizedBox(height: 4),
                          AtmaText('वेदान्त आत्मदीपः', translate: false),
                          SizedBox(height: 10),
                          AtmaText(
                            'Vedanta study · Android & iOS',
                            style: TextStyle(fontSize: 12),
                          ),
                          SizedBox(height: 6),
                          AtmaText(
                            'Read offline, receive published scripture updates and explore Vedanta with AI Acharya.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 12, height: 1.5),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              _highlightWrap(
                key: _aiKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionLabel('DEVELOPER OPTIONS & AI'),
                    AiSettingsPanel(app: app),
                  ],
                ),
              ),
              const SizedBox(height: 15),
              if (app.persistenceError != null)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.errorContainer,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Theme.of(context).colorScheme.error
                          .withValues(alpha: .35),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.error_outline_rounded,
                        size: 20,
                        color: Theme.of(context).colorScheme.error,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: AtmaText(
                          app.persistenceError!,
                          style: TextStyle(
                            color: Theme.of(context)
                                .colorScheme
                                .onErrorContainer,
                            fontSize: 13,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              if (app.displayError != null)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.errorContainer,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Theme.of(context).colorScheme.error
                          .withValues(alpha: .35),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.error_outline_rounded,
                        size: 20,
                        color: Theme.of(context).colorScheme.error,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: AtmaText(
                          app.displayError!,
                          style: TextStyle(
                            color: Theme.of(context)
                                .colorScheme
                                .onErrorContainer,
                            fontSize: 13,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );

  void _confirm(String title, String message, VoidCallback action) =>
      showGlassDialog<void>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: AtmaText(title),
          content: AtmaText(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const AtmaText('Cancel'),
            ),
            AtmaFilledButton(
              onPressed: () {
                action();
                app.changed();
                Navigator.pop(dialog);
                showMessage(context, 'Preferences updated');
              },
              child: const AtmaText('Confirm'),
            ),
          ],
        ),
      );
}

class _ThemeSelectionButton extends StatelessWidget {
  const _ThemeSelectionButton({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;

    return Semantics(
      button: true,
      selected: isSelected,
      label: '$label theme',
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        constraints: const BoxConstraints(minHeight: 48),
        decoration: BoxDecoration(
          color: isSelected
              ? primary.withValues(alpha: isDark ? .18 : .14)
              : AtmaColors.glassFill(context),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? primary.withValues(alpha: .7)
                : AtmaColors.glassEdge(context),
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    icon,
                    size: 18,
                    color: isSelected ? primary : AtmaColors.muted(context),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: isSelected
                            ? primary
                            : theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
