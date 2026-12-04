import 'dart:async';

import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../content_catalog.dart';
import '../screens/login_screen.dart';
import '../services/acharya_service.dart';
import '../services/dipti_credit_service.dart';
import '../ui_components.dart';
import 'access_notice.dart';
import 'ai_request_feedback.dart';
import 'ai_safety_widgets.dart';
import 'dipa_widgets.dart';

class AiVerseStudy extends StatefulWidget {
  const AiVerseStudy({
    super.key,
    required this.app,
    required Passage this.verse,
    this.contemplation = false,
  }) : scripture = null,
       chapter = null,
       chapterBodyExcerpt = '';

  const AiVerseStudy.chapter({
    super.key,
    required this.app,
    required Scripture this.scripture,
    required ChapterInfo this.chapter,
    this.chapterBodyExcerpt = '',
    this.contemplation = false,
  }) : verse = null;

  final AppController app;
  final Passage? verse;
  final Scripture? scripture;
  final ChapterInfo? chapter;
  final String chapterBodyExcerpt;
  final bool contemplation;

  bool get isChapterMode => verse == null && chapter != null && scripture != null;

  @override
  State<AiVerseStudy> createState() => _AiVerseStudyState();
}

class _AiVerseStudyState extends State<AiVerseStudy> {
  CommentaryLength length = CommentaryLength.medium;
  bool busy = false;
  int _retryAttempt = 0;
  int _maxRetries = 3;
  String? error;
  int _generationSeq = 0;
  int? _activeGenerationId;

  String get _contextKeyPrefix => widget.verse != null
      ? widget.verse!.id
      : 'book:${widget.scripture!.id}:ch${widget.chapter!.number}';

  String get cacheKey =>
      '$_contextKeyPrefix:${widget.app.readingLanguage.code}:'
      '${widget.app.provider}:${widget.app.model}:${widget.contemplation}:${length.name}';

  void _cancelGeneration() {
    if (!busy) return;
    setState(() {
      _activeGenerationId = null;
      busy = false;
    });
  }

  String _buildTaskPrompt() {
    if (!widget.isChapterMode) {
      return widget.contemplation
          ? 'Provide ONLY a direct, structured Nididhyasana (contemplative meditation) guidance rooted directly in this specific shloka\'s teaching and key insight (never generic meditation). '
                'Do NOT explain the verse, give background commentary, or write any greeting/introduction—start immediately with the practice. '
                'Keep it crisp, immersive, and concise (90–120 words total) using this exact clean structure:\n'
                '**1. Anchor** (1 short sentence): The single non-dual truth of this shloka to hold in awareness.\n'
                '**2. Practice** (3–4 short, actionable steps): Step-by-step inward Nididhyasana guidance (such as Sakshi-Bhava, Drg-Drsya-Viveka, Neti-Neti, or Atma-Vichara) to gently disidentify from passing thoughts/feelings and rest as the silent Witness.\n'
                '**3. Abidance** (1–2 crisp lines): A memorable, grounded pointer for staying anchored in this awareness during daily life.'
          : switch (length) {
              CommentaryLength.short =>
                'Write a direct, lucid Advaita Vedanta commentary aligned closely with this exact shloka in ${length.target}. '
                    'Begin immediately with the shloka\'s explanation—do NOT include any greeting, welcome message, or self-introduction. '
                    'It must be strictly ONE single concise paragraph without any headings, sub-headings, or bullet points. '
                    'Directly unpack the shloka\'s key Sanskrit terms and core non-dual truth in clear, elegant language. '
                    'Remain faithful to the supplied verse and do not invent surrounding verses.',
              CommentaryLength.medium =>
                'Write a direct, insightful Advaita Vedanta commentary aligned closely with this exact shloka in ${length.target}. '
                    'Begin immediately with the shloka\'s explanation—do NOT include any greeting, welcome message, or self-introduction. '
                    'Keep it well-proportioned (2 clear, balanced paragraphs). '
                    'Paragraph 1 directly unfolds what this exact shloka teaches, weaving in its key Sanskrit words and context in clear, accessible language. '
                    'Paragraph 2 illuminates that insight with a vivid everyday analogy (drstanta) and resolves a common practical misunderstanding. '
                    'Remain faithful to the supplied verse, distinguish interpretation from literal meaning, and avoid filler.',
              CommentaryLength.long =>
                'Write a direct, in-depth Advaita Vedanta commentary aligned closely with this exact shloka in ${length.target}. '
                    'Begin immediately with the shloka\'s explanation—do NOT include any greeting, welcome message, or self-introduction. '
                    'Provide philosophical depth and clear reasoning while keeping the length disciplined (3 to 4 focused paragraphs). '
                    'Carefully develop: 1) Direct verse-aligned exposition and immediate context; 2) Unpacking key Sanskrit words from the verse and subtle Advaitic distinctions; '
                    '3) A clarifying everyday analogy (drstanta) and resolution of a common misunderstanding; 4) A grounded self-inquiry (Atma-Vichara) takeaway. '
                    'Remain faithful to the supplied verse and distinguish interpretation from literal meaning.',
            };
    }

    return widget.contemplation
        ? 'Provide ONLY a direct, structured Nididhyasana (contemplative reflection and inner practice) rooted directly in this specific chapter\'s narrative teaching and spiritual essence (never generic meditation). '
              'Do NOT summarize the story or write any greeting/introduction—start immediately with the practice. '
              'Keep it crisp, immersive, and concise (90–120 words total) using this exact clean structure:\n'
              '**1. Anchor** (1 short sentence): The single non-dual or dharmic truth of this chapter to hold in awareness.\n'
              '**2. Practice** (3–4 short, actionable steps): Step-by-step inward Nididhyasana guidance (such as Sakshi-Bhava, surrender, or Atma-Vichara) connecting the chapter\'s symbolism to immediate inner experience.\n'
              '**3. Abidance** (1–2 crisp lines): A memorable, grounded pointer for carrying this insight into daily life.'
        : switch (length) {
            CommentaryLength.short =>
              'Write a direct, lucid Advaita Vedanta explanation illuminating the inner spiritual symbolism and teaching of this chapter in ${length.target}. '
                  'Begin immediately with the insight—do NOT include any greeting, welcome message, or self-introduction. '
                  'It must be strictly ONE single concise paragraph without headings or bullet points. '
                  'Remain faithful to the supplied chapter without inventing unrelated episodes.',
            CommentaryLength.medium =>
              'Write a direct, insightful Advaita Vedanta explanation illuminating the deeper spiritual symbolism and non-dual meaning of this chapter in ${length.target}. '
                  'Begin immediately with the explanation—do NOT include any greeting, welcome message, or self-introduction. '
                  'Keep it well-proportioned (2 clear, balanced paragraphs). '
                  'Paragraph 1 unfolds the chapter\'s inner Vedantic meaning and spiritual symbolism in clear, respectful language. '
                  'Paragraph 2 connects that insight with a vivid everyday analogy (drstanta) and practical dharma/self-inquiry takeaway. '
                  'Remain faithful to the supplied chapter and distinguish interpretation from literal narration.',
            CommentaryLength.long =>
              'Write a direct, in-depth Advaita Vedanta explanation illuminating the philosophical and spiritual purport of this chapter in ${length.target}. '
                  'Begin immediately with the explanation—do NOT include any greeting, welcome message, or self-introduction. '
                  'Keep the length disciplined (3 to 4 focused paragraphs) covering: '
                  '1) The chapter\'s core spiritual message; 2) Advaita Vedanta symbolism behind the characters, events, or prayers; '
                  '3) A clarifying everyday analogy (drstanta) resolving common literalist misunderstandings; 4) A grounded self-inquiry (Atma-Vichara) takeaway.',
          };
  }

  Future<void> _generate() async {
    final app = widget.app;
    final action = widget.contemplation
        ? DiptiAction.nididhyasana
        : DiptiAction.forCommentaryLength(length);

    if (app.aiAccessMode == AiAccessMode.diptiCredits) {
      if (!app.auth.isAuthenticated) {
        if (mounted) {
          _showRequireLoginDialog(context);
        }
        return;
      }
      if (!app.dipti.hasEnough(action)) {
        if (mounted) {
          _showInsufficientDipaDialog(context, action);
        }
        return;
      }
    }

    var apiKey = await app.effectiveAiKey;
    if (apiKey.isEmpty) {
      apiKey = app.apiKeyDraft.trim();
      if (apiKey.isEmpty) {
        apiKey = (await app.aiKeyFor(app.provider)).trim();
        app.apiKeyDraft = apiKey;
      }
    }
    if (apiKey.isEmpty || app.model.trim().isEmpty) {
      if (mounted) showMessage(context, 'Set up AI in Settings first.');
      return;
    }
    if (app.connectivity.isOffline) {
      if (!mounted) return;
      final retry = await showAiRequestFailureDialog(
        context,
        kind: AcharyaFailureKind.offline,
      );
      if (retry && mounted) {
        await app.connectivity.checkConnection();
        if (mounted) return _generate();
      }
      return;
    }
    if (busy) return;
    final targetKey = cacheKey;
    final language = app.readingLanguage;
    final task = _buildTaskPrompt();
    final userContent = widget.isChapterMode
        ? 'Study this chapter: ${AcharyaService.chapterContext(widget.scripture!, widget.chapter!, language.code, bodyExcerpt: widget.chapterBodyExcerpt)}'
        : 'Study this verse: ${AcharyaService.verseContext(widget.verse!, language.code)}';
    final thisId = ++_generationSeq;
    _activeGenerationId = thisId;
    setState(() {
      app.aiStudyResults.remove(targetKey);
      busy = true;
      _retryAttempt = 0;
      error = null;
    });
    try {
      final answer = await app.generateAcharyaResponse(
        instruction:
            '${AcharyaService.teacherInstruction(language.name)}\n'
            'CRITICAL OPENING RULE: You are writing an embedded scripture-page note, NOT a chat greeting. Never greet, welcome, or introduce yourself (no "Hari Om", "Namaskaram", "Welcome from Acharya-AI", "आचार्य-AI को तर्फबाट स्वागत छ"). Start immediately with the substance of the ${widget.isChapterMode ? 'chapter' : 'shloka'}.\n'
            '$task\n'
            'The entire answer, including headings, must be in ${language.name}. '
            'Use Devanagari for Hindi and Nepali. This is the reading-page language, independent of the interface language.',
        messages: [
          {'role': 'user', 'content': userContent},
        ],
        maxTokens: widget.contemplation ? 512 : 2048,
        onRetry: (attempt, maxRetries) {
          if (!mounted || _activeGenerationId != thisId) return;
          setState(() {
            _retryAttempt = attempt;
            _maxRetries = maxRetries;
          });
        },
      );
      if (!mounted || _activeGenerationId != thisId) return;
      app.aiStudyResults[targetKey] = answer;
      if (app.aiAccessMode == AiAccessMode.diptiCredits &&
          app.dipti.hasEnough(action)) {
        final note = widget.isChapterMode
            ? '${widget.scripture!.title} Ch ${widget.chapter!.effectiveChapterNumber}'
            : 'Verse ${widget.verse!.location}';
        app.dipti.consume(action, note: note);
      }
      if (widget.contemplation) {
        app.dipti.recordNididhyasana();
      } else {
        app.dipti.recordAcharyaStudy();
      }
      app.changed();
      if (mounted && cacheKey == targetKey) setState(() {});
    } catch (e) {
      if (mounted && _activeGenerationId == thisId && cacheKey == targetKey) {
        if (e is AcharyaException && e.isOffline) {
          app.connectivity.setOffline();
        }
        setState(
          () => error = e is AcharyaException
              ? e.message
              : 'Could not connect to AI. Check your internet connection and try again.',
        );
        if (e is AcharyaException && (e.isOffline || e.isTimeout)) {
          _activeGenerationId = null;
          setState(() => busy = false);
          final retry = await showAiRequestFailureDialog(context, kind: e.kind);
          if (retry && mounted) return _generate();
        }
      }
    } finally {
      if (mounted && _activeGenerationId == thisId) {
        _activeGenerationId = null;
        setState(() => busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    final answer = app.aiStudyResults[cacheKey];
    final actionLabel = widget.contemplation
        ? (widget.isChapterMode
              ? 'Bring this chapter into daily life'
              : 'Bring this verse into daily life')
        : 'More commentary from Acharya AI';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (busy) ...[
          const SizedBox(height: 12),
          AcharyaContemplationCard(
            mode: widget.contemplation
                ? AcharyaContemplationMode.nididhyasana
                : AcharyaContemplationMode.verseCommentary,
            language: app.readingLanguage,
            retryAttempt: _retryAttempt,
            maxRetries: _maxRetries,
            onCancel: _cancelGeneration,
            margin: const EdgeInsets.only(bottom: 12),
          ),
        ],
        if (error != null) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: AtmaText(
              error!,
              textAlign: TextAlign.center,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextButton(
                onPressed: busy ? null : _generate,
                child: const AtmaText('Try again'),
              ),
              const SizedBox(width: 8),
              TextButton.icon(
                onPressed: () => app.openSettings(section: 'ai'),
                icon: const Icon(Icons.settings_suggest_rounded, size: 16),
                label: const AtmaText('AI Settings'),
              ),
            ],
          ),
        ],
        if (answer != null) ...[
          const Divider(height: 20),
          Row(
            children: [
              const Tag('AI-generated guidance'),
              const Spacer(),
              IconButton(
                key: const ValueKey('ai-report-verse-study'),
                icon: Icon(
                  app.reportedAiResponseIds.contains(cacheKey)
                      ? Icons.flag_rounded
                      : Icons.flag_outlined,
                  size: 18,
                  color: app.reportedAiResponseIds.contains(cacheKey)
                      ? Theme.of(context).colorScheme.primary
                      : null,
                ),
                tooltip: context.tr('Report response'),
                style: IconButton.styleFrom(
                  minimumSize: const Size(32, 32),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  padding: EdgeInsets.zero,
                ),
                onPressed: () => showAiReportSheet(
                  context,
                  app,
                  surface: widget.isChapterMode
                      ? 'chapter_study'
                      : 'verse_study',
                  messageId: cacheKey,
                  promptExcerpt: widget.isChapterMode
                      ? '${widget.scripture!.title} Ch ${widget.chapter!.effectiveChapterNumber}'
                      : '${widget.verse!.reference} (${widget.contemplation ? 'Nididhyasana' : 'Commentary'})',
                  responseExcerpt: answer,
                  referenceId: _contextKeyPrefix,
                  language: app.readingLanguage.code,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          CleanCommentaryView(text: answer, fontSize: 16, lineHeight: 1.6),
          const SizedBox(height: 18),
        ],
        Align(
          alignment: Alignment.center,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: app.aiReady
                    ? null
                    : () {
                        if (app.isLimitedAccessMode) {
                          showFeatureUnavailableSheet(
                            context: context,
                            app: app,
                            feature: RestrictedFeature.aiStudy,
                          );
                          return;
                        }
                        final action = widget.contemplation
                            ? DiptiAction.nididhyasana
                            : DiptiAction.forCommentaryLength(length);
                        if (app.aiAccessMode == AiAccessMode.diptiCredits &&
                            app.auth.isAuthenticated &&
                            !app.dipti.hasEnough(action)) {
                          _showInsufficientDipaDialog(context, action);
                        } else if (app.aiAccessMode ==
                                AiAccessMode.diptiCredits &&
                            !app.auth.isAuthenticated &&
                            app.managedApiKey.isNotEmpty) {
                          _showRequireLoginDialog(context);
                        } else {
                          showMessage(context, 'Set up AI in Settings first.');
                        }
                      },
                child: AbsorbPointer(
                  absorbing: !app.aiReady,
                  child: OutlinedButton(
                    key: ValueKey(
                      widget.contemplation
                          ? 'nididhyasana_ai_action'
                          : 'commentary_ai_action',
                    ),
                    onPressed: !app.aiReady || busy ? null : _generate,
                    style: OutlinedButton.styleFrom(
                      backgroundColor:
                          Theme.of(context).brightness == Brightness.dark
                          ? const Color(0xFF381F15)
                          : const Color(0xFFFFF2E7),
                      foregroundColor: AtmaColors.accent(context),
                      disabledForegroundColor: AtmaColors.accent(context),
                      disabledBackgroundColor:
                          Theme.of(context).brightness == Brightness.dark
                          ? const Color(0xFF301A11)
                          : const Color(0xFFFAF0E6),
                      side: BorderSide(
                        color: AtmaColors.accent(context).withValues(
                          alpha: Theme.of(context).brightness == Brightness.dark
                              ? 0.85
                              : 0.70,
                        ),
                        width: 1.5,
                      ),
                      elevation: 1,
                      shadowColor: AtmaColors.accent(context).withValues(
                        alpha: Theme.of(context).brightness == Brightness.dark
                            ? 0.35
                            : 0.20,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 22,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.auto_awesome_rounded,
                          size: 17,
                          color: AtmaColors.accent(context),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: AtmaText(
                            actionLabel,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                              color: AtmaColors.accent(context),
                              letterSpacing: 0.2,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (!widget.contemplation) ...[
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.center,
            child: Wrap(
              key: const ValueKey('commentary_length_options'),
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final option in CommentaryLength.values)
                  ChoiceChip(
                    label: AtmaText(
                      option.label,
                      style: TextStyle(
                        fontWeight: length == option
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: length == option
                            ? AtmaColors.onAction
                            : AtmaColors.headingContrast(context),
                      ),
                    ),
                    selected: length == option,
                    selectedColor: AtmaColors.primaryCta,
                    checkmarkColor: AtmaColors.onAction,
                    backgroundColor:
                        Theme.of(context).brightness == Brightness.dark
                        ? const Color(0xFF261912)
                        : const Color(0xFFF2E6DC),
                    side: BorderSide(
                      color: length == option
                          ? AtmaColors.accent(context)
                          : AtmaColors.line(context).withValues(alpha: 0.3),
                    ),
                    onSelected: busy
                        ? null
                        : (_) => setState(() {
                            length = option;
                            error = null;
                          }),
                  ),
              ],
            ),
          ),
        ],
        if (!app.aiReady)
          Align(
            alignment: Alignment.center,
            child: TextButton.icon(
              onPressed: () {
                if (app.aiAccessMode == AiAccessMode.diptiCredits &&
                    !app.auth.isAuthenticated) {
                  _showRequireLoginDialog(context);
                } else {
                  showMessage(context, 'Set up AI in Settings first.');
                  app.openSettings(section: 'ai');
                }
              },
              icon: Icon(
                app.aiAccessMode == AiAccessMode.diptiCredits &&
                        !app.auth.isAuthenticated &&
                        app.managedApiKey.isNotEmpty
                    ? Icons.lock_outline_rounded
                    : Icons.settings_outlined,
                size: 17,
              ),
              label: AtmaText(
                app.aiAccessMode == AiAccessMode.diptiCredits &&
                        !app.auth.isAuthenticated &&
                        app.managedApiKey.isNotEmpty
                    ? 'Sign in to use AI features'
                    : 'Set up AI in Settings first.',
              ),
            ),
          ),
      ],
    );
  }

  void _showRequireLoginDialog(BuildContext context) {
    showGlassDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: const [
            DipaIcon(size: 24),
            SizedBox(width: 10),
            AtmaText('Sign In Required'),
          ],
        ),
        content: const AtmaText(
          'Please sign in to your account to ignite your Dipa offerings and unfold contemplative AI commentary and guided Nididhyāsana.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const AtmaText('Cancel'),
          ),
          AtmaFilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.of(context).push(
                AtmaPageRoute(
                  builder: (_) => LoginScreen(app: widget.app, isPushed: true),
                ),
              );
            },
            child: const AtmaText('Sign In'),
          ),
        ],
      ),
    );
  }

  void _showInsufficientDipaDialog(BuildContext context, DiptiAction action) {
    showInsufficientDipaDialog(
      context: context,
      app: widget.app,
      action: action,
    );
  }
}
