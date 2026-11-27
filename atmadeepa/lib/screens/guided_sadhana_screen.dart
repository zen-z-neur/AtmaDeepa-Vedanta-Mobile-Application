import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../services/sadhana_audio.dart';
import '../services/sadhana_experience_repository.dart';
import '../services/sadhana_journey.dart';
import '../services/sadhana_music.dart';
import '../services/sadhana_practices_data.dart';
import '../services/sadhana_timer.dart';
import '../ui_components.dart';
import '../widgets/access_notice.dart';
import '../widgets/sadhana_atmosphere.dart';
import '../widgets/sadhana_sound_sheet.dart';

/// Full-screen Guided Sādhana Sanctuary.
///
/// Unified lamp-lit sacred theme across both Light and Dark appearances:
/// - **Stage -1 (`_preparingPosture`)**: Silent Āsana & Saṅkalpa preparation
///   with upfront duration and soundscape choices. Music stays silent here.
/// - **Threshold I → Stages `0..steps.length - 1` (`_isInquiry`)**: Slow 4.2s
///   musical swell + ceremonial threshold wave into 4 concise Vicāra steps with
///   morphing sacred geometry.
/// - **Threshold II → Stage `steps.length` (`_sitting`)**: Dedicated
///   Nididhyāsana silent sitting with the Hiraṇmaya sphere and temple bell.
/// - **Threshold III → Stage `steps.length + 1` (`_closing`)**: Gentle audio
///   taper into Samarpaṇa closing & daily-life integration.
class GuidedSadhanaScreen extends StatefulWidget {
  const GuidedSadhanaScreen({
    super.key,
    required this.app,
    required this.practiceId,
    this.audio,
    this.now,
    this.soundStore,
  });

  final AppController app;
  final String practiceId;
  final SadhanaAudio? audio;
  final DateTime Function()? now;
  final SadhanaSoundStore? soundStore;

  @override
  State<GuidedSadhanaScreen> createState() => _GuidedSadhanaScreenState();
}

class _GuidedSadhanaScreenState extends State<GuidedSadhanaScreen>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  late final SadhanaAudio _audio;
  late final SadhanaTimer _timer;
  late final AnimationController _sectionWave;
  final _scroll = ScrollController();
  final TextEditingController _experienceController = TextEditingController();
  String _experienceDraftId = newSadhanaExperienceId();
  bool _submittingExperience = false;
  bool _experienceShared = false;
  String? _sharedExperienceBody;
  String? _experienceError;

  int _stage = -1;
  bool _quiet = false;
  bool _music = true;
  bool _bells = true;
  double _volume = .65;
  SadhanaMusicTrack _track = SadhanaMusicTrack.defaultTrack;
  late final SadhanaSoundStore _soundStore;
  bool _soundTouched = false;
  bool _foreground = true;
  bool _interrupted = false;
  bool _recorded = false;
  bool _started = false;
  bool _forward = true;
  bool _crossedSection = false;
  String? _portalStageTag;
  String? _portalEyebrow;
  String? _portalTitle;
  String? _portalSubtitle;
  int _bellTrigger = 0;

  AppController get app => widget.app;
  SadhanaPractice get practice =>
      SadhanaPracticesData.findById(widget.practiceId) ??
      SadhanaPracticesData.dailyPracticeFor();

  int get _sittingStage => practice.steps.length;
  int get _closingStage => practice.steps.length + 1;

  bool get _preparingPosture => _stage < 0;
  bool get _sitting => _stage == _sittingStage;
  bool get _closing => _stage >= _closingStage;

  Color get _ink => SadhanaPalette.ink;
  Color get _muted => SadhanaPalette.muted;
  Color get _gold => SadhanaPalette.gold;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    app.addListener(_checkAccess);
    app.auth.addListener(_checkAccess);
    _sectionWave = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2150),
    );
    _audio = widget.audio ?? AssetSadhanaAudio();
    _soundStore = widget.soundStore ?? SadhanaSoundStore();
    _audio.addListener(_refresh);
    _timer = SadhanaTimer(minutes: practice.durationMinutes, now: widget.now)
      ..onFinished = _onTimerFinished
      ..onPrepared = _onPrepared;

    _enterImmersiveFullscreen();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _prepareAudioSilently(),
    );
  }

  void _enterImmersiveFullscreen() {
    if (app.isLimitedAccessMode) return;
    unawaited(
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky),
    );
  }

  void _restoreSystemUi() {
    unawaited(
      SystemChrome.setEnabledSystemUIMode(
        app.fullscreen ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
      ),
    );
  }

  /// Preloads saved sound preferences and audio buffers in complete silence
  /// during the "Before You Begin" preparation stage. Music starts ONLY after
  /// the seeker crosses out of preparation into the Sadhana journey.
  Future<void> _prepareAudioSilently() async {
    if (!mounted || app.isLimitedAccessMode) return;
    final settings = await _soundStore.load();
    if (!mounted || app.isLimitedAccessMode) return;
    if (!_soundTouched) {
      setState(() {
        _track = settings.track;
        _music = settings.music;
        _bells = settings.bells;
        _volume = settings.volume;
      });
      await _audio.selectTrack(_track);
      await _audio.setVolume(_volume);
      if (_music) {
        await _audio.preload(_track);
      } else {
        await _audio.ambience(false);
      }
      if (_bells) {
        await _audio.prepareBell();
      }
    }
    if (!mounted || app.isLimitedAccessMode) return;
    if (app.speechService.isPlaying) await app.stopChant();
    // If the seeker already advanced past preparation before async prefs loaded,
    // begin the slow musical swell now.
    if (mounted &&
        _foreground &&
        !_interrupted &&
        !_preparingPosture &&
        !_closing &&
        !app.isLimitedAccessMode) {
      await _audio.ambience(_music, slowFade: true);
    }
  }

  void _checkAccess() {
    if (app.isLimitedAccessMode) {
      _timer.pause();
      unawaited(_audio.pause());
      _awake(false);
      _restoreSystemUi();
    }
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  void _awake(bool enabled) {
    unawaited(
      WakelockPlus.toggle(enable: enabled || app.keepAwake)
          .catchError((Object _) {}),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      _foreground = false;
      _timer.pause();
      unawaited(_audio.pause());
      _awake(false);
      if (mounted) {
        setState(() {
          _foreground = false;
          if (!_preparingPosture && !_closing) {
            _interrupted = true;
          }
        });
      }
    } else if (mounted) {
      _enterImmersiveFullscreen();
      setState(() => _foreground = true);
    }
  }

  @override
  void didUpdateWidget(GuidedSadhanaScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.practiceId != widget.practiceId) {
      _timer.pause();
      _timer.select(practice.durationMinutes);
      _stage = -1;
      _quiet = false;
      _recorded = false;
      _started = false;
      _crossedSection = false;
      _portalStageTag = null;
      _portalEyebrow = null;
      _portalTitle = null;
      _portalSubtitle = null;
      _bellTrigger = 0;
      _experienceController.clear();
      _experienceDraftId = newSadhanaExperienceId();
      _submittingExperience = false;
      _experienceShared = false;
      _sharedExperienceBody = null;
      _experienceError = null;
      _awake(false);
      unawaited(_audio.pause());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    app.removeListener(_checkAccess);
    app.auth.removeListener(_checkAccess);
    _audio.removeListener(_refresh);
    _sectionWave.dispose();
    _timer.dispose();
    _scroll.dispose();
    _experienceController.dispose();
    _awake(false);
    _restoreSystemUi();
    unawaited(_audio.close());
    super.dispose();
  }

  void _onTimerFinished() {
    _awake(false);
    if (_bells && _foreground && !app.isLimitedAccessMode) {
      unawaited(_audio.bell());
      if (mounted) setState(() => _bellTrigger++);
    }
  }

  void _onPrepared() {
    if (!mounted || !_foreground || !_sitting || app.isLimitedAccessMode) {
      _timer.pause();
      return;
    }
    setState(() {
      _started = true;
      if (_bells) _bellTrigger++;
    });
    if (_bells) unawaited(_audio.bell());
  }

  void _toggleTimer() {
    if (!_foreground || app.isLimitedAccessMode) return;
    HapticFeedback.lightImpact();
    if (_timer.running || _timer.preparing) {
      final settling = _timer.preparing;
      _timer.pause();
      if (settling) setState(() => _quiet = false);
      _awake(false);
    } else {
      final fresh = !_started || _timer.finished;
      final wasInterrupted = _interrupted;
      setState(() {
        _interrupted = false;
        _quiet = true;
      });
      if (_scroll.hasClients) _scroll.jumpTo(0);
      if (fresh) {
        _started = false;
        if (_bells) unawaited(_audio.prepareBell());
        _timer.prepare();
      } else {
        _timer.start();
      }
      _awake(true);
      if (wasInterrupted) {
        unawaited(_audio.ambience(_music));
      }
    }
  }

  void _resetTimer() {
    HapticFeedback.selectionClick();
    _timer.reset();
    setState(() {
      _started = false;
      _quiet = false;
    });
    _awake(false);
  }

  void _triggerSectionCeremony({
    required String stageTag,
    required String eyebrow,
    required String title,
    required String subtitle,
  }) {
    _crossedSection = true;
    _portalStageTag = stageTag;
    _portalEyebrow = eyebrow;
    _portalTitle = title;
    _portalSubtitle = subtitle;
    if (!MediaQuery.disableAnimationsOf(context)) {
      _sectionWave.forward(from: 0);
    }
  }

  void _go(int nextStage) {
    HapticFeedback.selectionClick();
    final lang = context.appLanguage;
    final previousStage = _stage;
    final wasPreparing = previousStage < 0;
    final wasInquiry = previousStage >= 0 && previousStage < _sittingStage;
    final wasSitting = previousStage == _sittingStage;

    _timer.pause();
    _awake(false);

    final enteringInquiryFromPrep = wasPreparing && nextStage == 0;
    final enteringSitting = wasInquiry && nextStage == _sittingStage;
    final enteringClosing = nextStage >= _closingStage;

    if (enteringClosing) {
      unawaited(_audio.ambience(false, slowFade: true));
    } else if (enteringInquiryFromPrep) {
      if (_foreground && !app.isLimitedAccessMode) {
        _interrupted = false;
        unawaited(_audio.ambience(_music, slowFade: true));
      }
    } else if (wasSitting && nextStage < _sittingStage) {
      if (_foreground && !app.isLimitedAccessMode && nextStage >= 0) {
        unawaited(_audio.ambience(_music));
      } else {
        unawaited(_audio.pause());
      }
    }

    setState(() {
      _forward = nextStage > previousStage;
      _stage = nextStage;
      _quiet = false;
      if (enteringInquiryFromPrep) {
        _triggerSectionCeremony(
          stageTag: 'I',
          eyebrow: context.tr('ŚRAVAṆA & VICĀRA'),
          title: practice.titleFor(lang),
          subtitle: context.tr('Turning attention toward the Witness'),
        );
      } else if (enteringSitting) {
        _triggerSectionCeremony(
          stageTag: 'II',
          eyebrow: context.tr('NIDIDHYĀSANA'),
          title: context.tr('Silent Sitting'),
          subtitle: context.tr(
            'Let words fall away. Abide in effortless stillness.',
          ),
        );
      } else if (enteringClosing) {
        _triggerSectionCeremony(
          stageTag: 'III',
          eyebrow: context.tr('SAMARPAṆA'),
          title: context.tr('Carry the stillness.'),
          subtitle: context.tr('Carrying the quiet light into living action'),
        );
      } else {
        _crossedSection = false;
        _portalStageTag = null;
        _portalEyebrow = null;
        _portalTitle = null;
        _portalSubtitle = null;
        _sectionWave.stop();
      }
    });

    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _complete() {
    if (_recorded || app.isLimitedAccessMode) return;
    HapticFeedback.mediumImpact();
    setState(() => _recorded = true);
    app.recordSadhanaCompleted(practice.id);
    unawaited(_audio.pause());
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  Future<void> _submitExperience() async {
    if (_submittingExperience) return;
    final raw = _experienceController.text.trim();
    final err = validateSadhanaExperience(raw);
    if (err != null) {
      setState(() => _experienceError = context.tr(err));
      return;
    }
    final user = app.auth.currentUser;
    if (!app.auth.isAuthenticated || user == null) {
      setState(
        () =>
            _experienceError = context.tr('Please sign in again to continue.'),
      );
      return;
    }
    setState(() {
      _submittingExperience = true;
      _experienceError = null;
    });
    try {
      final exp = SadhanaExperience(
        id: _experienceDraftId,
        practiceId: practice.id,
        authorId: user.id,
        authorName: user.displayName.trim().isNotEmpty
            ? user.displayName.trim()
            : 'Seeker',
        authorAvatarUrl: user.avatarUrl ?? '',
        body: raw,
        createdAt: DateTime.now(),
      );
      await app.sadhanaExperiences.share(user.id, exp);
      if (!mounted) return;
      _experienceController.clear();
      FocusManager.instance.primaryFocus?.unfocus();
      setState(() {
        _experienceDraftId = newSadhanaExperienceId();
        _sharedExperienceBody = raw;
        _experienceShared = true;
      });
    } catch (e) {
      if (mounted) {
        setState(
          () => _experienceError =
              FirestoreSadhanaExperienceRepository.errorMessage(e),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _submittingExperience = false);
      }
    }
  }

  String _clock() => context.localizeNumbers(
    '${(_timer.seconds ~/ 60).toString().padLeft(2, '0')}:'
    '${(_timer.seconds % 60).toString().padLeft(2, '0')}',
  );

  SadhanaSoundSettings get _soundSettingsValue => SadhanaSoundSettings(
    track: _track,
    music: _music,
    bells: _bells,
    volume: _volume,
  );

  void _soundSettings(BuildContext themedContext) {
    showModalBottomSheet<void>(
      context: themedContext,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: SadhanaPalette.sheetSurface,
      builder: (_) => SadhanaSoundSheet(
        settings: _soundSettingsValue,
        audio: _audio,
        onChanged: (settings) {
          if (!mounted) return;
          final trackChanged = _track != settings.track;
          final musicChanged = _music != settings.music;
          final volumeChanged = _volume != settings.volume;
          setState(() {
            _soundTouched = true;
            _track = settings.track;
            _music = settings.music;
            _bells = settings.bells;
            _volume = settings.volume;
          });
          unawaited(_soundStore.save(settings));
          if (volumeChanged) unawaited(_audio.setVolume(_volume));
          if (trackChanged) unawaited(_audio.selectTrack(_track));

          if (_preparingPosture) {
            // Keep Before You Begin in serene silence; only preload or mark
            // explicit silence until the seeker taps Begin Sadhana.
            if (!_music) {
              unawaited(_audio.ambience(false));
            } else if (trackChanged || musicChanged) {
              unawaited(_audio.preload(_track));
            }
          } else if (musicChanged || trackChanged || _audio.unavailable) {
            if (_foreground && !_closing && !app.isLimitedAccessMode) {
              setState(() => _interrupted = false);
              unawaited(_audio.ambience(_music));
            }
          }
        },
      ),
    );
  }

  List<int> get _durationOptions =>
      {3, 5, 7, 10, 15, practice.durationMinutes}.toList()..sort();

  Widget _durationSelectorStrip() => ListenableBuilder(
    listenable: _timer,
    builder: (context, _) => Wrap(
      alignment: WrapAlignment.center,
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final minutes in _durationOptions)
          Semantics(
            selected: _timer.selectedMinutes == minutes,
            button: true,
            child: InkWell(
              key: ValueKey('sadhana-duration-$minutes'),
              onTap: (_timer.running || _timer.preparing)
                  ? null
                  : () {
                      HapticFeedback.selectionClick();
                      _timer.select(minutes);
                      setState(() => _started = false);
                    },
              borderRadius: BorderRadius.circular(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 42),
                child: AnimatedContainer(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 9,
                  ),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    color: _timer.selectedMinutes == minutes
                        ? _gold.withValues(alpha: 0.18)
                        : SadhanaPalette.surface.withValues(alpha: 0.55),
                    border: Border.all(
                      color: _timer.selectedMinutes == minutes
                          ? _gold.withValues(alpha: 0.68)
                          : SadhanaPalette.hairline,
                    ),
                  ),
                  child: Text(
                    context.appLanguage == AppLanguage.english
                        ? '${minutes}m'
                        : '${context.localizeNumbers(minutes)} मि.',
                    style: TextStyle(
                      fontSize: 13,
                      color: _timer.selectedMinutes == minutes ? _ink : _muted,
                      fontWeight: _timer.selectedMinutes == minutes
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );

  Widget _preparationContent({bool inSheet = false}) => Column(
    key: inSheet ? null : const ValueKey('sadhana-preparation'),
    children: [
      SadhanaStagger(
        index: 0,
        child: Column(
          children: [
            const SadhanaLotusEmblem(size: 46),
            const SizedBox(height: 12),
            AtmaText(
              'Arrive as you are.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _ink,
                fontSize: 31,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.4,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 8),
            AtmaText(
              inSheet
                  ? 'A quiet place. A comfortable seat. A few moments for yourself.'
                  : 'Settle the body in silence. Music begins gently as you enter.',
              textAlign: TextAlign.center,
              style: TextStyle(color: _muted, fontSize: 13.5, height: 1.55),
            ),
          ],
        ),
      ),
      const SizedBox(height: 18),
      SadhanaStagger(
        index: 1,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 206,
              height: 206,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    _gold.withValues(alpha: 0.16),
                    SadhanaPalette.amber.withValues(alpha: 0.05),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.58, 1.0],
                ),
              ),
            ),
            Image.asset(
              'assets/illustrations/sadhana_posture.png',
              key: inSheet
                  ? null
                  : const ValueKey('sadhana-posture-illustration'),
              height: 196,
              cacheWidth: 640,
              fit: BoxFit.contain,
              semanticLabel: context.tr(
                'Seated cross-legged, with the right hand resting over the left in the lap.',
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 18),
      SadhanaStagger(
        index: 2,
        child: Column(
          children: [
            _preparationLine(
              '01',
              'Upright, unstrained spine',
              'Cross-legged on a cushion, or seated comfortably on a chair.',
            ),
            _preparationLine(
              '02',
              'Hands resting in the lap',
              'Right palm gently over left, shoulders soft and unhurried.',
            ),
            _preparationLine(
              '03',
              'Natural, unforced breath',
              'No breath control needed—simply let attention turn within.',
            ),
          ],
        ),
      ),
    ],
  );

  Widget _preparationLine(String number, String title, String body) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 3, right: 14),
          child: Text(
            context.localizeNumbers(number),
            style: TextStyle(
              color: _gold,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AtmaText(
                title,
                style: TextStyle(
                  color: _ink,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 3),
              AtmaText(
                body,
                style: TextStyle(color: _muted, fontSize: 12.5, height: 1.5),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  void _revisitPreparation(BuildContext themedContext) {
    _timer.pause();
    _awake(false);
    showModalBottomSheet<void>(
      context: themedContext,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: SadhanaPalette.sheetSurface,
      builder: (_) => SadhanaSanctuaryScope(
        child: SafeArea(
          child: SizedBox(
            height: MediaQuery.sizeOf(context).height * .82,
            child: SingleChildScrollView(
              physics: AtmaScrollPhysics.elastic,
              padding: const EdgeInsets.fromLTRB(28, 0, 28, 28),
              child: _preparationContent(inSheet: true),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([app, app.auth, app.connectivity]),
    builder: (context, _) {
      if (app.isLimitedAccessMode) {
        return SadhanaAtmosphere(
          child: FeatureUnavailableScaffold(
            app: app,
            feature: RestrictedFeature.sadhana,
            onBack: app.back,
          ),
        );
      }
      final disableMotion = MediaQuery.disableAnimationsOf(context);
      return SadhanaAtmosphere(
        intensity: _sitting ? 0.72 : 1.0,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: Stack(
            fit: StackFit.expand,
            children: [
              SafeArea(
                child: Column(
                  children: [
                    Builder(builder: _header),
                    if (_audio.unavailable)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: AtmaText(
                          'Sound is unavailable. You can continue in silence.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: _muted, fontSize: 12),
                        ),
                      ),
                    if (_interrupted)
                      TextButton(
                        onPressed: () {
                          setState(() => _interrupted = false);
                          if (_foreground && !_preparingPosture && !_closing) {
                            unawaited(_audio.ambience(_music, slowFade: true));
                          }
                        },
                        child: AtmaText(
                          'Paused while away · resume sound',
                          style: TextStyle(color: _gold),
                        ),
                      ),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, viewport) => SingleChildScrollView(
                          key: const ValueKey('sadhana-guidance-scroll'),
                          controller: _scroll,
                          physics: AtmaScrollPhysics.elastic,
                          padding: const EdgeInsets.fromLTRB(28, 6, 28, 16),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: (viewport.maxHeight - 22).clamp(
                                0.0,
                                double.infinity,
                              ),
                            ),
                            child: Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 510,
                                ),
                                child: AnimatedSwitcher(
                                  duration: disableMotion
                                      ? Duration.zero
                                      : (_crossedSection
                                            ? const Duration(milliseconds: 520)
                                            : const Duration(
                                                milliseconds: 340,
                                              )),
                                  switchInCurve: Curves.linear,
                                  switchOutCurve: Curves.easeInCubic,
                                  layoutBuilder: (current, previous) => Stack(
                                    alignment: Alignment.center,
                                    children: [...previous, ?current],
                                  ),
                                  transitionBuilder: (child, animation) {
                                    if (child.key ==
                                        ValueKey('stage-wrap-$_stage')) {
                                      return child;
                                    }
                                    final exit = CurvedAnimation(
                                      parent: animation,
                                      curve: Curves.easeInCubic,
                                    );
                                    return IgnorePointer(
                                      child: ExcludeSemantics(
                                        child: FadeTransition(
                                          opacity: exit,
                                          child: SlideTransition(
                                            position: Tween<Offset>(
                                              begin: const Offset(0, -0.025),
                                              end: Offset.zero,
                                            ).animate(exit),
                                            child: ScaleTransition(
                                              scale: Tween<double>(
                                                begin: 0.94,
                                                end: 1.0,
                                              ).animate(exit),
                                              child: child,
                                            ),
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                  child: KeyedSubtree(
                                    key: ValueKey('stage-wrap-$_stage'),
                                    child: _stageEntrance(
                                      _preparingPosture
                                          ? _preparationContent()
                                          : _closing
                                          ? _closingContent()
                                          : _sitting
                                          ? _sittingContent()
                                          : _guidance(),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 560),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(24, 6, 24, 14),
                          child: _footer(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Ceremonial Portal Overlay shown across major section transitions
              // (Before You Begin → Śravaṇa & Vicāra → Nididhyāsana → Samarpaṇa).
              Positioned.fill(
                child: IgnorePointer(
                  child: ExcludeSemantics(
                    child: AnimatedBuilder(
                      animation: _sectionWave,
                      builder: (context, _) {
                        if (disableMotion ||
                            !_sectionWave.isAnimating ||
                            _portalEyebrow == null ||
                            _portalTitle == null ||
                            _portalSubtitle == null) {
                          return const SizedBox.shrink();
                        }
                        return SadhanaSectionPortal(
                          stageTag: _portalStageTag,
                          eyebrow: _portalEyebrow!,
                          title: _portalTitle!,
                          subtitle: _portalSubtitle!,
                          progress: _sectionWave.value,
                        );
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );

  /// Choreographed stage entrance: when crossing between major sections,
  /// reveals gradually beneath [SadhanaSectionPortal] over 2100ms; between
  /// adjacent inquiry steps, uses a fluid 560ms directional glide.
  Widget _stageEntrance(Widget child) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final crossed = _crossedSection;
    final duration = crossed
        ? const Duration(milliseconds: 2100)
        : const Duration(milliseconds: 560);
    return TweenAnimationBuilder<double>(
      key: ValueKey(_stage),
      duration: duration,
      tween: Tween(begin: 0, end: 1),
      curve: crossed ? Curves.linear : Curves.easeOutQuart,
      child: child,
      builder: (context, progress, child) {
        final revealed = crossed
            ? (0.04 * progress + 0.96 * math.pow(progress, 2.3)).clamp(0.0, 1.0)
            : progress.clamp(0.0, 1.0);
        final glide = crossed
            ? Curves.easeOutQuart.transform(
                ((progress - 0.35) / 0.65).clamp(0.0, 1.0),
              )
            : progress;
        final scale = crossed ? (0.955 + 0.045 * glide) : 1.0;
        return Opacity(
          opacity: revealed,
          child: FractionalTranslation(
            translation: Offset(
              crossed ? 0 : (_forward ? .04 : -.04) * (1 - glide),
              (crossed ? .032 : .018) * (1 - glide),
            ),
            transformHitTests: false,
            child: Transform.scale(scale: scale, child: child),
          ),
        );
      },
    );
  }

  Widget _header(BuildContext themedContext) {
    final totalSegments = practice.steps.length + 1;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
      child: Row(
        children: [
          IconButton(
            key: const ValueKey('sadhana-guided-close-btn'),
            tooltip: context.tr('Close'),
            onPressed: app.back,
            icon: Icon(Icons.close_rounded, color: _muted, size: 22),
          ),
          Expanded(
            child: Column(
              children: [
                AtmaText(
                  _preparingPosture
                      ? 'BEFORE YOU BEGIN'
                      : _closing
                      ? 'RETURN GENTLY'
                      : _sitting
                      ? 'NIDIDHYĀSANA · STILLNESS'
                      : 'VICĀRA · INQUIRY',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _gold,
                    fontSize: 10,
                    letterSpacing: 2.2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 9),
                SizedBox(
                  width: 124,
                  child: Row(
                    children: [
                      for (var i = 0; i < totalSegments; i++)
                        Expanded(
                          child: AnimatedContainer(
                            duration: MediaQuery.disableAnimationsOf(context)
                                ? Duration.zero
                                : const Duration(milliseconds: 420),
                            curve: Curves.easeOutCubic,
                            height: i == _stage ? 2.2 : 1.5,
                            margin: const EdgeInsets.symmetric(horizontal: 2.5),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(2),
                              color: _gold.withValues(
                                alpha: _closing
                                    ? 0.85
                                    : i == _stage
                                    ? 0.95
                                    : i < _stage
                                    ? 0.52
                                    : 0.16,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            key: const ValueKey('sadhana-sound-settings'),
            tooltip: context.tr('Sound settings'),
            onPressed: () => _soundSettings(themedContext),
            icon: Icon(
              _music ? Icons.music_note_outlined : Icons.music_off_outlined,
              color: _music ? _gold : _muted,
              size: 21,
            ),
          ),
        ],
      ),
    );
  }

  Widget _stepTitle(String title) => Semantics(
    header: true,
    child: AtmaText(
      title,
      translate: false,
      textAlign: TextAlign.center,
      style: TextStyle(
        color: _ink,
        fontSize: 30,
        height: 1.22,
        letterSpacing: -0.45,
        fontWeight: FontWeight.w600,
      ),
    ),
  );

  Widget _instruction(SadhanaStep step) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 420),
    child: AtmaText(
      step.instructionFor(context.appLanguage),
      translate: false,
      textAlign: TextAlign.center,
      style: TextStyle(color: _muted, fontSize: 16.5, height: 1.58),
    ),
  );

  Widget _inquiry(String inquiryText) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 440),
    child: AtmaText(
      inquiryText,
      translate: false,
      textAlign: TextAlign.center,
      style: TextStyle(
        color: _ink,
        fontSize: 21.5,
        height: 1.44,
        fontWeight: FontWeight.w500,
      ),
    ),
  );

  Widget _guidance() {
    final lang = context.appLanguage;
    final step = practice.steps[_stage];
    final stepNum = context.localizeNumbers('0${_stage + 1}');
    final totalNum = context.localizeNumbers('0${practice.steps.length}');

    return Column(
      key: ValueKey('sadhana-guided-step-$_stage'),
      children: [
        SadhanaInquiryGeometry(
          stage: _stage,
          totalStages: practice.steps.length,
          size: 132,
        ),
        const SizedBox(height: 12),
        AtmaText(
          '${practice.titleFor(lang)} · $stepNum / $totalNum',
          translate: false,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: _gold.withValues(alpha: 0.88),
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 14),
        SadhanaStagger(
          key: ValueKey('title-$_stage'),
          index: 0,
          offsetY: 10,
          child: _stepTitle(step.titleFor(lang)),
        ),
        if (!_quiet) ...[
          const SizedBox(height: 18),
          SadhanaStagger(
            key: ValueKey('inst-$_stage'),
            index: 1,
            offsetY: 10,
            child: _instruction(step),
          ),
        ],
        const SizedBox(height: 24),
        SadhanaAnimatedRule(
          key: ValueKey('rule-$_stage'),
          width: _quiet ? 68 : 48,
          color: _gold,
        ),
        const SizedBox(height: 22),
        SadhanaStagger(
          key: ValueKey('inq-$_stage'),
          index: 2,
          offsetY: 12,
          child: _inquiry(step.inquiryFor(lang)),
        ),
        const SizedBox(height: 14),
        TextButton(
          key: const ValueKey('sadhana-quiet-guidance'),
          onPressed: () => setState(() => _quiet = !_quiet),
          child: AtmaText(
            _quiet ? 'Read guidance' : 'Rest with this question',
            textAlign: TextAlign.center,
            style: TextStyle(color: _gold, fontSize: 13),
          ),
        ),
      ],
    );
  }

  Widget _sittingContent() {
    final lang = context.appLanguage;
    final compact =
        MediaQuery.textScalerOf(context).scale(16) > 24 ||
        MediaQuery.sizeOf(context).height < 700;

    return ListenableBuilder(
      listenable: _timer,
      builder: (context, _) => Column(
        key: ValueKey('sadhana-guided-step-$_stage'),
        children: [
          Semantics(
            header: true,
            child: AtmaText(
              'Silent Sitting',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _ink,
                fontSize: 28,
                height: 1.24,
                letterSpacing: -0.35,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (!_quiet) ...[
            const SizedBox(height: 10),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: AtmaText(
                practice.inquiryQuestionFor(lang),
                translate: false,
                textAlign: TextAlign.center,
                style: TextStyle(color: _muted, fontSize: 15.5, height: 1.52),
              ),
            ),
          ],
          const SizedBox(height: 6),
          SadhanaSphere(
            size: compact ? 182 : 236,
            active: _foreground,
            bellTrigger: _bellTrigger,
            progress: _timer.running
                ? _timer.progress
                : _timer.finished
                ? 1.0
                : 0.0,
          ),
          _timerContent(),
        ],
      ),
    );
  }

  Widget _timerContent() {
    final disableMotion = MediaQuery.disableAnimationsOf(context);
    final clockText = Text(
      _timer.preparing
          ? context.localizeNumbers(
              _timer.preparationSeconds.toString().padLeft(2, '0'),
            )
          : _clock(),
      key: const ValueKey('sadhana-clock'),
      style: TextStyle(
        color: _ink,
        fontSize: 50,
        fontWeight: FontWeight.w300,
        letterSpacing: 3,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
    return Column(
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: disableMotion || !_timer.preparing
              ? clockText
              : TweenAnimationBuilder<double>(
                  key: ValueKey('prep-beat-${_timer.preparationSeconds}'),
                  tween: Tween(begin: 0.90, end: 1.0),
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOutBack,
                  child: clockText,
                  builder: (context, scale, child) =>
                      Transform.scale(scale: scale, child: child),
                ),
        ),
        const SizedBox(height: 6),
        AtmaText(
          _timer.preparing
              ? 'Settle comfortably. Gently close your eyes.'
              : _timer.finished
              ? 'Your sitting is complete.'
              : _timer.running
              ? 'Nothing to do. Nowhere to arrive.'
              : _started
              ? 'Take your time. Continue when ready.'
              : _bells
              ? 'Five seconds to settle. Then a gentle bell.'
              : 'Five seconds to settle. Then your quiet sitting.',
          textAlign: TextAlign.center,
          style: TextStyle(color: _muted, fontSize: 13.5, height: 1.5),
        ),
        const SizedBox(height: 16),
        if (_timer.finished) ...[
          AtmaText(
            'Let your eyes open gently. Take a moment before you move.',
            textAlign: TextAlign.center,
            style: TextStyle(color: _gold, fontSize: 13, height: 1.6),
          ),
          const SizedBox(height: 10),
        ],
        if (_timer.preparing)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: AtmaText(
              _bells
                  ? 'The bell will sound shortly.'
                  : 'Your quiet sitting will begin shortly.',
              textAlign: TextAlign.center,
              style: TextStyle(color: _gold, fontSize: 12),
            ),
          )
        else if (_timer.running)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 18),
            child: LinearProgressIndicator(
              value: _timer.progress,
              minHeight: 1.2,
              color: _gold,
              backgroundColor: _gold.withValues(alpha: .14),
            ),
          )
        else ...[
          _durationSelectorStrip(),
          const SizedBox(height: 6),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            children: [
              if (!_timer.finished)
                TextButton(
                  key: const ValueKey('sadhana-quiet-guidance'),
                  onPressed: () => setState(() => _quiet = !_quiet),
                  child: AtmaText(
                    _quiet ? 'Show inquiry' : 'Pure silence',
                    style: TextStyle(color: _gold, fontSize: 13),
                  ),
                ),
              TextButton(
                key: const ValueKey('sadhana-posture-reminder'),
                onPressed: () => _revisitPreparation(context),
                child: AtmaText(
                  'Posture & preparation',
                  style: TextStyle(color: _gold, fontSize: 13),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 10),
      ],
    );
  }

  Widget _closingContent() {
    final lang = context.appLanguage;
    if (_recorded) {
      return Column(
        key: const ValueKey('sadhana-guided-closing-recorded'),
        children: [
          const SizedBox(height: 4),
          const _ClosingSanctuarySeal(recorded: true),
          const SizedBox(height: 10),
          const Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 6,
            children: [
              Icon(
                Icons.check_circle_rounded,
                size: 15,
                color: SadhanaPalette.sage,
              ),
              AtmaText(
                'Practice recorded',
                style: TextStyle(
                  color: SadhanaPalette.sage,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          AtmaText(
            'A little more present.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _ink,
              fontSize: 25,
              height: 1.24,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            decoration: BoxDecoration(
              color: SadhanaPalette.surface.withValues(alpha: 0.64),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _gold.withValues(alpha: 0.18)),
            ),
            child: Column(
              children: [
                AtmaText(
                  'IN YOUR DAY',
                  style: TextStyle(
                    color: _gold,
                    fontSize: 10,
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 5),
                AtmaText(
                  practice.category.carryIntoDay,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: _ink, fontSize: 13.5, height: 1.48),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _closingExperienceCard(),
        ],
      );
    }

    return Column(
      key: const ValueKey('sadhana-guided-closing'),
      children: [
        const SizedBox(height: 12),
        const _ClosingSanctuarySeal(recorded: false),
        const SizedBox(height: 18),
        AtmaText(
          'Carry the stillness.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: _ink,
            fontSize: 29,
            height: 1.24,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 10),
        AtmaText(
          'Before you move on, let one ordinary action become your practice.',
          textAlign: TextAlign.center,
          style: TextStyle(color: _muted, fontSize: 14, height: 1.55),
        ),
        const SizedBox(height: 20),
        SadhanaAnimatedRule(width: 56, color: _gold),
        const SizedBox(height: 18),
        AtmaText(
          practice.inquiryQuestionFor(lang),
          translate: false,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: _ink,
            fontSize: 19.5,
            height: 1.48,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 20),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
          decoration: BoxDecoration(
            color: SadhanaPalette.surface.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _gold.withValues(alpha: 0.24)),
          ),
          child: Column(
            children: [
              AtmaText(
                'IN YOUR DAY',
                style: TextStyle(
                  color: _gold,
                  fontSize: 10,
                  letterSpacing: 1.6,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              AtmaText(
                practice.category.carryIntoDay,
                textAlign: TextAlign.center,
                style: TextStyle(color: _ink, fontSize: 15, height: 1.56),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        AtmaText(
          practice.sourceRefFor(lang),
          translate: false,
          textAlign: TextAlign.center,
          style: TextStyle(color: _gold, fontSize: 12, height: 1.5),
        ),
      ],
    );
  }

  Widget _closingExperienceCard() {
    final lang = context.appLanguage;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        color: SadhanaPalette.surface.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _experienceShared
              ? SadhanaPalette.sage.withValues(alpha: 0.48)
              : _gold.withValues(alpha: 0.26),
        ),
      ),
      child: AnimatedSwitcher(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 280),
        child: _experienceShared
            ? Column(
                key: const ValueKey('sadhana-closing-shared-state'),
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    children: [
                      Icon(
                        Icons.auto_awesome_rounded,
                        size: 17,
                        color: SadhanaPalette.sage,
                      ),
                      AtmaText(
                        'Experience shared.',
                        style: TextStyle(
                          color: SadhanaPalette.sage,
                          fontWeight: FontWeight.w700,
                          fontSize: 14.5,
                        ),
                      ),
                    ],
                  ),
                  if ((_sharedExperienceBody ?? '').isNotEmpty) ...[
                    const SizedBox(height: 10),
                    AtmaText(
                      '“${_sharedExperienceBody!}”',
                      translate: false,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _muted,
                        fontSize: 13.5,
                        height: 1.5,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ],
              )
            : Column(
                key: const ValueKey('sadhana-closing-composer-state'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(Icons.edit_note_rounded, size: 18, color: _gold),
                      const SizedBox(width: 7),
                      Expanded(
                        child: AtmaText(
                          'Share your experience',
                          style: TextStyle(
                            color: _gold,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.1,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          color: SadhanaPalette.hairline.withValues(alpha: 0.45),
                        ),
                        child: const AtmaText(
                          'Optional',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: SadhanaPalette.muted,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    key: const ValueKey('sadhana-closing-experience-input'),
                    controller: _experienceController,
                    minLines: 3,
                    maxLines: 5,
                    enabled: !_submittingExperience,
                    scrollPadding: const EdgeInsets.only(bottom: 130),
                    textCapitalization: TextCapitalization.sentences,
                    style: TextStyle(color: _ink, fontSize: 14, height: 1.5),
                    onChanged: (_) => setState(() => _experienceError = null),
                    decoration: InputDecoration(
                      hintText: practice.experiencePromptFor(lang),
                      hintStyle: TextStyle(
                        color: _muted.withValues(alpha: 0.65),
                        fontSize: 13.5,
                      ),
                      filled: true,
                      fillColor: SadhanaPalette.canvasDeep.withValues(
                        alpha: 0.55,
                      ),
                      contentPadding: const EdgeInsets.all(14),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: SadhanaPalette.hairline,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: SadhanaPalette.hairline,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(
                          color: _gold.withValues(alpha: 0.72),
                        ),
                      ),
                    ),
                  ),
                  if (_experienceError != null) ...[
                    const SizedBox(height: 8),
                    AtmaText(
                      _experienceError!,
                      translate: false,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  const Row(
                    children: [
                      Icon(
                        Icons.public_outlined,
                        size: 13.5,
                        color: SadhanaPalette.subtle,
                      ),
                      SizedBox(width: 6),
                      Expanded(
                        child: AtmaText(
                          'Visible to signed-in seekers',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: SadhanaPalette.subtle,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
      ),
    );
  }

  Widget _primary({
    required Key key,
    required String text,
    required VoidCallback? action,
  }) => SizedBox(
    width: double.infinity,
    child: AtmaFilledButton(
      key: key,
      onPressed: action,
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 17),
        shape: const StadiumBorder(),
        minimumSize: const Size(0, 54),
      ),
      child: AtmaText(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
      ),
    ),
  );

  Widget _footer() {
    if (_preparingPosture) {
      return _primary(
        key: const ValueKey('sadhana-preparation-ready'),
        text: 'I’m ready',
        action: () => _go(0),
      );
    }
    if (_closing) {
      if (!_recorded) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _primary(
              key: const ValueKey('sadhana-complete-btn'),
              text: 'Complete Practice',
              action: _complete,
            ),
            TextButton(
              key: const ValueKey('sadhana-return-intro-btn'),
              onPressed: app.back,
              child: AtmaText(
                'Return to Practice',
                style: TextStyle(color: _gold),
              ),
            ),
          ],
        );
      }
      if (_experienceShared) {
        return _primary(
          key: const ValueKey('sadhana-return-intro-btn'),
          text: 'Return to Practice',
          action: app.back,
        );
      }
      final hasExperienceText = _experienceController.text.trim().isNotEmpty;
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _primary(
            key: const ValueKey('sadhana-closing-submit-experience-btn'),
            text: _submittingExperience ? 'Submitting…' : 'Submit',
            action: (hasExperienceText && !_submittingExperience)
                ? _submitExperience
                : null,
          ),
          TextButton(
            key: const ValueKey('sadhana-return-intro-btn'),
            onPressed: app.back,
            child: AtmaText(
              'Return to Practice',
              style: TextStyle(color: _gold),
            ),
          ),
        ],
      );
    }
    if (_sitting) {
      return ListenableBuilder(
        listenable: _timer,
        builder: (context, _) => AnimatedOpacity(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 400),
          opacity: _timer.running ? 0.78 : 1.0,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _primary(
                key: const ValueKey('sadhana-timer-toggle'),
                text: _timer.preparing
                    ? 'Cancel preparation'
                    : _timer.running
                    ? 'Pause sitting'
                    : _timer.finished
                    ? 'Sit again'
                    : _started
                    ? 'Resume sitting'
                    : 'Start meditation',
                action: _toggleTimer,
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  IconButton(
                    tooltip: context.tr('Previous step'),
                    onPressed: () => _go(_stage - 1),
                    icon: Icon(
                      Icons.arrow_back_rounded,
                      color: _muted,
                      size: 20,
                    ),
                  ),
                  Expanded(
                    child: TextButton(
                      key: const ValueKey('sadhana-guided-next-btn'),
                      onPressed: () => _go(_closingStage),
                      child: AtmaText(
                        _started || _timer.finished
                            ? 'Close your practice'
                            : 'Continue without a timer',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: _gold, fontSize: 13),
                      ),
                    ),
                  ),
                  IconButton(
                    key: const ValueKey('sadhana-timer-reset'),
                    tooltip: context.tr('Reset timer'),
                    onPressed: _resetTimer,
                    icon: Icon(
                      Icons.restart_alt_rounded,
                      color: _muted,
                      size: 20,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    // Inquiry stages (0 .. practice.steps.length - 1)
    final isFinalInquiryStep = _stage == practice.steps.length - 1;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _primary(
          key: const ValueKey('sadhana-guided-next-btn'),
          text: isFinalInquiryStep ? 'Enter stillness' : 'Continue gently',
          action: () => _go(_stage + 1),
        ),
        if (_stage > 0)
          TextButton(
            onPressed: () => _go(_stage - 1),
            child: AtmaText(
              'Previous step',
              style: TextStyle(color: _muted, fontSize: 12),
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 4),
            child: AtmaText(
              'Move at your own pace.',
              style: TextStyle(color: _muted, fontSize: 11),
            ),
          ),
      ],
    );
  }
}

/// Blooming golden lotus completion seal on the Samarpaṇa closing page.
class _ClosingSanctuarySeal extends StatelessWidget {
  const _ClosingSanctuarySeal({required this.recorded});

  final bool recorded;

  @override
  Widget build(BuildContext context) {
    final disableMotion = MediaQuery.disableAnimationsOf(context);
    final boxHeight = recorded ? 116.0 : 84.0;
    final lotusSize = recorded ? 88.0 : 56.0;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: recorded ? 0.0 : 0.0, end: recorded ? 1.0 : 0.0),
      duration: disableMotion
          ? Duration.zero
          : const Duration(milliseconds: 850),
      curve: Curves.easeOutCubic,
      builder: (context, bloom, _) {
        final lotusScale = recorded && !disableMotion
            ? 0.80 + 0.20 * Curves.easeOutBack.transform(bloom)
            : 1.0;

        return SizedBox(
          width: 164,
          height: boxHeight,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              if (recorded) ...[
                // Radiant warm golden-amber & sage blossom aura
                Container(
                  width: 112 + 34 * bloom,
                  height: 112 + 34 * bloom,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        const Color(
                          0xFFFFE5AE,
                        ).withValues(alpha: 0.28 * bloom),
                        SadhanaPalette.gold.withValues(alpha: 0.14 * bloom),
                        SadhanaPalette.amber.withValues(alpha: 0.06 * bloom),
                        Colors.transparent,
                      ],
                      stops: const [0.0, 0.42, 0.72, 1.0],
                    ),
                  ),
                ),
                // Outer subtle sanctuary halo ring
                Container(
                  width: 102 + 26 * bloom,
                  height: 102 + 26 * bloom,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: SadhanaPalette.gold.withValues(alpha: 0.22 * bloom),
                      width: 0.85,
                    ),
                  ),
                ),
                // Inner delicate sage completion ring
                Container(
                  width: 86 + 16 * bloom,
                  height: 86 + 16 * bloom,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: SadhanaPalette.sage.withValues(alpha: 0.34 * bloom),
                      width: 1.0,
                    ),
                  ),
                ),
              ],
              Transform.scale(
                scale: lotusScale,
                child: SadhanaLotusEmblem(
                  size: lotusSize,
                  showAura: !recorded,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
