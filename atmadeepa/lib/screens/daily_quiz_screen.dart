import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../quiz/daily_quiz_service.dart';
import '../quiz/quiz_references.dart';
import '../quiz/quiz_copy.dart';
import '../quiz/quiz_question.dart';
import '../ui_components.dart';
import '../widgets/access_notice.dart';
import '../widgets/atma_skeletons.dart';
import '../widgets/dipa_widgets.dart';
import 'login_screen.dart';

class DailyQuizScreen extends StatefulWidget {
  const DailyQuizScreen({super.key, required this.app});
  final AppController app;

  @override
  State<DailyQuizScreen> createState() => _DailyQuizScreenState();
}

class _DailyQuizScreenState extends State<DailyQuizScreen>
    with WidgetsBindingObserver {
  AppController get app => widget.app;
  DailyQuizService get quiz => app.dipti.quiz;
  final _scroll = ScrollController();
  final _feedback = GlobalKey();
  Timer? _midnight;
  String get _owner => app.auth.currentUser?.id ?? 'guest';
  late String _startedOwner;
  String? _openingReference;

  String copy(String source) => quizCopy(context.appLanguage, source);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startedOwner = _owner;
    unawaited(QuizReferences.load());
    // The shell is building this route now; notify only after its first frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !app.isLimitedAccessMode && quiz.questions.isEmpty) {
        quiz.startToday();
      }
    });
    _scheduleMidnight();
  }

  void _scheduleMidnight() {
    _midnight?.cancel();
    final now = DateTime.now();
    _midnight = Timer(
      DateTime(now.year, now.month, now.day + 1).difference(now),
      () {
        if (mounted) setState(() {});
        _scheduleMidnight();
      },
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      setState(() {});
      _scheduleMidnight();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _midnight?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _source(QuizQuestion question) async {
    if (_openingReference != null) return;
    final owner = _owner;
    setState(() => _openingReference = question.id);
    try {
      final library = await QuizReferences.load();
      if (!mounted || _owner != owner) return;
      app.openReferencedPassage(library.resolve(question, app.catalog));
    } catch (_) {
      if (mounted) showMessage(context, copy('Could not open source'));
    } finally {
      if (mounted) setState(() => _openingReference = null);
    }
  }

  void _next() {
    quiz.next();
    _scroll.jumpTo(0);
    unawaited(app.flushPreferences());
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([app, app.auth, app.connectivity]),
    builder: (context, _) {
      if (app.isLimitedAccessMode) {
        return FeatureUnavailableScaffold(
          app: app,
          feature: RestrictedFeature.dailyQuiz,
          onBack: app.back,
        );
      }
      if (quiz.questions.isEmpty && !quiz.isExpired) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && !app.isLimitedAccessMode && quiz.questions.isEmpty) {
            quiz.startToday();
          }
        });
      }
      final staleOwner = _owner != _startedOwner;
      return Scaffold(
        appBar: PageHeader(
          title: copy('Daily quiz'),
          logo: false,
          onBack: () => app.back(),
        ),
        body: SafeArea(
          top: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: quiz.isExpired || staleOwner
                  ? _newDay()
                  : quiz.questions.isEmpty
                  ? const SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(24, 25, 24, 32),
                      child: AtmaQuizSkeleton(padding: EdgeInsets.zero),
                    )
                  : SingleChildScrollView(
                      key: PageStorageKey(
                        'quiz-scroll:$_owner:${quiz.activeDay ?? quiz.today}',
                      ),
                      controller: _scroll,
                      physics: AtmaScrollPhysics.elastic,
                      padding: const EdgeInsets.fromLTRB(24, 25, 24, 32),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: quiz.showingResult ? _results() : _question(),
                      ),
                    ),
            ),
          ),
        ),
      );
    },
  );

  Widget _newDay() => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AtmaText(
            copy('A new day'),
            translate: false,
            style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 24),
          AtmaFilledButton(
            onPressed: () {
              _startedOwner = _owner;
              quiz.startToday();
            },
            child: AtmaText(copy("Open today's quiz"), translate: false),
          ),
        ],
      ),
    ),
  );

  List<Widget> _question() {
    final index = quiz.index;
    final question = quiz.questions[index];
    final text = question.textFor(app.uiLanguage);
    final answered = quiz.answers.length > index;
    final selected = answered ? quiz.answers[index] : null;
    final accent = AtmaColors.accent(context);
    final scheme = Theme.of(context).colorScheme;
    return [
      Row(
        children: [
          AtmaText(
            context.localizeNumbers('${index + 1} / 3'),
            translate: false,
            style: TextStyle(
              color: scheme.onSurfaceVariant,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Row(
              children: [
                for (var i = 0; i < 3; i++)
                  Expanded(
                    child: Container(
                      height: 3,
                      margin: EdgeInsets.only(right: i < 2 ? 6 : 0),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(3),
                        color: i <= index ? accent : scheme.outlineVariant,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: 34),
      Semantics(
        header: true,
        child: AtmaText(
          text.question,
          key: ValueKey(question.id),
          translate: false,
          style: const TextStyle(
            fontSize: 27,
            height: 1.35,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      const SizedBox(height: 28),
      for (final option in quiz.orderFor(index)) ...[
        _option(text.options[option], option, selected),
        const SizedBox(height: 12),
      ],
      if (answered) ...[
        const SizedBox(height: 15),
        Semantics(
          key: _feedback,
          liveRegion: true,
          child: Row(
            children: [
              Icon(
                selected == 0
                    ? Icons.check_circle_outline_rounded
                    : Icons.info_outline_rounded,
                color: selected == 0 ? _success : scheme.error,
                size: 21,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: AtmaText(
                  copy(selected == 0 ? 'Correct' : 'Not quite'),
                  translate: false,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        AtmaText(
          text.explanation,
          translate: false,
          style: const TextStyle(fontSize: 17, height: 1.55),
        ),
        _reference(question),
        if (selected != 0)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: const ValueKey('quiz-ask-ai'),
              onPressed: () => app.go(
                Destination.acharya,
                id: 'quiz:${question.id}:$selected',
              ),
              icon: const Icon(Icons.auto_awesome_outlined, size: 18),
              label: AtmaText(copy('Ask AI why'), translate: false),
            ),
          ),
        const SizedBox(height: 20),
        AtmaFilledButton(
          key: const ValueKey('quiz-next'),
          onPressed: _next,
          child: AtmaText(
            copy(index == 2 ? 'Results' : 'Next'),
            translate: false,
          ),
        ),
      ] else if (!app.auth.isAuthenticated) ...[
        const SizedBox(height: 8),
        AtmaText(
          copy('Practice'),
          translate: false,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
        ),
      ],
    ];
  }

  Color get _success => Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFFB6D2A5)
      : const Color(0xFF38633D);

  Widget _option(String text, int option, int? selected) {
    final answered = selected != null;
    final correct = answered && option == 0;
    final wrong = answered && selected == option && option != 0;
    final scheme = Theme.of(context).colorScheme;
    final color = correct
        ? _success
        : wrong
        ? scheme.error
        : scheme.outlineVariant;
    return Semantics(
      button: true,
      enabled: !answered,
      selected: selected == option,
      label:
          '$text${correct
              ? ', ${copy('Correct answer')}'
              : wrong
              ? ', ${copy('Your answer')}'
              : ''}',
      child: Material(
        color: correct || wrong
            ? color.withValues(alpha: .09)
            : scheme.surface.withValues(alpha: .65),
        borderRadius: BorderRadius.circular(19),
        child: InkWell(
          key: ValueKey('quiz-option-$option'),
          borderRadius: BorderRadius.circular(19),
          onTap: answered
              ? null
              : () {
                  if (quiz.answer(option)) {
                    HapticFeedback.selectionClick();
                    unawaited(app.flushPreferences());
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      final feedbackContext = _feedback.currentContext;
                      if (mounted && feedbackContext != null) {
                        Scrollable.ensureVisible(
                          feedbackContext,
                          alignment: .15,
                          duration: MediaQuery.disableAnimationsOf(context)
                              ? Duration.zero
                              : const Duration(milliseconds: 200),
                        );
                      }
                    });
                  }
                },
          child: Container(
            constraints: const BoxConstraints(minHeight: 74),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(19),
              border: Border.all(color: color),
            ),
            child: Row(
              children: [
                Expanded(
                  child: ExcludeSemantics(
                    child: AtmaText(
                      text,
                      translate: false,
                      style: const TextStyle(
                        fontSize: 20,
                        height: 1.4,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Icon(
                  correct
                      ? Icons.check_circle_rounded
                      : wrong
                      ? Icons.cancel_outlined
                      : Icons.radio_button_unchecked_rounded,
                  size: 22,
                  color: correct || wrong
                      ? color
                      : scheme.onSurfaceVariant.withValues(alpha: .6),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _reference(QuizQuestion question) {
    final scripture = app.catalog.scripture(question.scriptureId);
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton(
        key: ValueKey('quiz-reference-${question.id}'),
        onPressed: () => _source(question),
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: AtmaText(
                '${scripture.titleFor(app.uiLanguage)} · ${question.locationFor(app.uiLanguage)}',
                translate: false,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 7),
            if (_openingReference == question.id)
              const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 1.5),
              )
            else
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                semanticLabel: copy('Read source'),
              ),
          ],
        ),
      ),
    );
  }

  List<Widget> _results() {
    final perfect = quiz.score == 3;
    final rewarded = quiz.rewardClaimed;
    final canClaim = app.auth.isAuthenticated && quiz.canClaimReward;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final claimedGreen = isDark
        ? const Color(0xFF66BB6A)
        : const Color(0xFF2E7D32);
    final accent = AtmaColors.accent(context);

    return [
      const SizedBox(height: 24),
      Center(
        child: rewarded
            ? Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: claimedGreen.withValues(alpha: isDark ? 0.22 : 0.14),
                ),
                child: Icon(
                  Icons.verified_rounded,
                  size: 40,
                  color: claimedGreen,
                ),
              )
            : const DipaIcon(size: 64),
      ),
      const SizedBox(height: 20),
      AtmaText(
        context.localizeNumbers('${quiz.score} / 3'),
        translate: false,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 54,
          fontWeight: FontWeight.w800,
          height: 1.15,
        ),
      ),
      const SizedBox(height: 8),
      AtmaText(
        copy(perfect ? 'Perfect' : 'Quiz complete'),
        translate: false,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 18),

      // Differentiated Reward Section: Manual Claim CTA vs. Claimed Green Card
      if (rewarded)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF14261B) : const Color(0xFFEAF7EE),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: claimedGreen.withValues(alpha: isDark ? 0.55 : 0.45),
              width: 1.3,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.check_circle_rounded, color: claimedGreen, size: 22),
              const SizedBox(width: 8),
              Flexible(
                child: AtmaText(
                  '${context.localizeNumbers('+${DailyQuizService.perfectReward}')} ${copy('Dipas earned')}',
                  key: const ValueKey('quiz-reward'),
                  translate: false,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: claimedGreen,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const DipaIcon(size: 20, animate: false),
            ],
          ),
        )
      else if (canClaim)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF281A12) : const Color(0xFFFFF6EC),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: accent.withValues(alpha: isDark ? 0.55 : 0.45),
              width: 1.3,
            ),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const DipaIcon(size: 22),
                  const SizedBox(width: 8),
                  Flexible(
                    child: AtmaText(
                      copy('Ready to claim'),
                      translate: false,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: accent,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: AtmaFilledButton.icon(
                  key: const ValueKey('quiz-claim-reward'),
                  onPressed: () {
                    HapticFeedback.mediumImpact();
                    app.dipti.claimQuizReward();
                    unawaited(app.flushPreferences());
                  },
                  icon: const DipaIcon(size: 18, animate: false),
                  label: AtmaText(
                    copy('Claim +${DailyQuizService.perfectReward} Dipas'),
                    translate: false,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            ],
          ),
        )
      else
        AtmaText(
          copy(app.auth.isAuthenticated ? '15 Dipas for 3/3' : 'Practice'),
          translate: false,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      const SizedBox(height: 12),
      AtmaText(
        copy('New questions tomorrow'),
        translate: false,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 14,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
      const SizedBox(height: 28),
      ExpansionTile(
        key: const PageStorageKey('quiz-review'),
        tilePadding: EdgeInsets.zero,
        title: AtmaText(
          copy('Review answers'),
          translate: false,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        children: [for (var i = 0; i < quiz.questions.length; i++) _review(i)],
      ),
      const SizedBox(height: 28),
      AtmaFilledButton(
        onPressed: () => app.back(),
        child: AtmaText(copy('Done'), translate: false),
      ),
      if (!app.auth.isAuthenticated) ...[
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => Navigator.of(context).push(
            AtmaPageRoute<void>(
              builder: (_) => LoginScreen(app: app, isPushed: true),
            ),
          ),
          child: AtmaText(copy('Sign in to earn Dipas'), translate: false),
        ),
      ],
    ];
  }

  Widget _review(int index) {
    final question = quiz.questions[index];
    final text = question.textFor(app.uiLanguage);
    final selected = quiz.answers[index];
    return Padding(
      padding: const EdgeInsets.only(bottom: 24, top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AtmaText(
            '${context.localizeNumbers(index + 1)}. ${text.question}',
            translate: false,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 10),
          if (selected != 0)
            AtmaText(
              '${copy('Your answer')}: ${text.options[selected]}',
              translate: false,
              style: TextStyle(
                color: Theme.of(context).colorScheme.error,
                fontSize: 15,
                height: 1.5,
              ),
            ),
          AtmaText(
            '${copy('Correct answer')}: ${text.options[0]}',
            translate: false,
            style: TextStyle(
              color: _success,
              fontSize: 16,
              height: 1.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          AtmaText(
            text.explanation,
            translate: false,
            style: const TextStyle(fontSize: 16, height: 1.5),
          ),
          _reference(question),
          if (selected != 0)
            TextButton.icon(
              onPressed: () => app.go(
                Destination.acharya,
                id: 'quiz:${question.id}:$selected',
              ),
              icon: const Icon(Icons.auto_awesome_outlined, size: 18),
              label: AtmaText(copy('Ask AI why'), translate: false),
            ),
        ],
      ),
    );
  }
}
