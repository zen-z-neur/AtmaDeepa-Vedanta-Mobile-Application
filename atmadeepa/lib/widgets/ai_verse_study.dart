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
import 'ai_request_feedback.dart';
import 'dipa_widgets.dart';

class AiVerseStudy extends StatefulWidget {
  const AiVerseStudy({
    super.key,
    required this.app,
    required this.verse,
    this.contemplation = false,
  });
  final AppController app;
  final Passage verse;
  final bool contemplation;
  @override
  State<AiVerseStudy> createState() => _AiVerseStudyState();
}

class _AiVerseStudyState extends State<AiVerseStudy> {
  CommentaryLength length = CommentaryLength.medium;
  bool busy = false;
  String? error;
  int _generationSeq = 0;
  int? _activeGenerationId;
  String get cacheKey =>
      '${widget.verse.id}:${widget.app.readingLanguage.code}:'
      '${widget.app.provider}:${widget.app.model}:${widget.contemplation}:${length.name}';

  void _cancelGeneration() {
    if (!busy) return;
    setState(() {
      _activeGenerationId = null;
      busy = false;
    });
  }

  Future<void> _generate() async {
    final app = widget.app;
    final action = widget.contemplation
        ? DiptiAction.nididhyasana
        : DiptiAction.verseCommentary;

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
    final task = widget.contemplation
        ? 'Provide a direct, practical, and authentic Nididhyasana (contemplative meditation) guide for this exact verse, rooted in genuine traditional Acharya methods (such as Adi Shankaracharya, Swami Paramarthananda, Swami Dayananda, Ramana Maharshi). '
              'Keep it concise, tight, and directly practical (around 120–160 words). Strictly avoid lengthy philosophical lectures, wordy intros, or generic modern relaxation advice. '
              'Structure strictly into three short parts:\n'
              '1) **Brief Seed (संक्षिप्त पृष्ठभूमि)**: Exactly 1 to 2 short sentences anchoring the core verse truth to contemplate.\n'
              '2) **Direct Contemplation Technique (प्रत्यक्ष साधना विधि)**: Teach an authentic, practical contemplation technique step-by-step as taught by genuine Acharyas (such as Drg-Drsya-Viveka / Seer vs. Seen, Sakshi-Bhava / Witness consciousness, Neti-Neti, or Atma-Vichara self-inquiry). Give experiential, practical steps: how to sit and turn inward, how to observe and discriminate thoughts/sensations as seen objects (drsya), and the exact inquiry question/pointer to abide as the changeless witness (Sakshi).\n'
              '3) **In-Action Living (दैनिक व्यवहारमा प्रयोग)**: A crisp 1 to 2-sentence practical trigger for daily life—a quick real-world trigger to recall and rest in the witness presence during work or stress.\n'
              'Distinguish preparation through karma yoga from assimilation of self-knowledge; do not promise enlightenment or prescribe suppression of feelings.'
        : switch (length) {
            CommentaryLength.short =>
              'Write an original commentary and Vedantic purport for this exact verse in ${length.target}. '
                  'It must be strictly ONE single concise paragraph without any headings, sub-headings, or bullet points. '
                  'Directly distill the core Advaita Vedantic truth and its immediate significance in lucid, elegant language. '
                  'Remain faithful to the supplied verse and do not invent surrounding verses.',
            CommentaryLength.medium =>
              'Write an original commentary and Vedantic purport for this exact verse in ${length.target}. '
                  'Keep it reasonably sized and not excessively long (2 clear, balanced paragraphs). '
                  'Paragraph 1 explains the immediate context, central non-dual teaching, and essential Sanskrit concepts in plain language. '
                  'Paragraph 2 provides a fresh everyday analogy and addresses a common misunderstanding with practical spiritual insight. '
                  'Remain faithful to the supplied verse, distinguish interpretation from literal meaning, and avoid filler.',
            CommentaryLength.long =>
              'Write an original, in-depth commentary and Vedantic purport for this exact verse in ${length.target}. '
                  'Provide detailed reasoning and philosophical depth while keeping the length disciplined and not overly long (3 to 4 focused paragraphs). '
                  'Carefully develop: 1) Immediate context and central non-dual vision; 2) Key Sanskrit terms and subtle philosophical distinctions; '
                  '3) A clarifying everyday analogy and resolution of a common misunderstanding; 4) A practical self-inquiry (Atma-Vichara) contemplation. '
                  'Remain faithful to the supplied verse and distinguish interpretation from literal meaning.',
          };
    final thisId = ++_generationSeq;
    _activeGenerationId = thisId;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final answer = await app.generateAcharyaResponse(
        instruction:
            '${AcharyaService.teacherInstruction(language.name)}\n$task\n'
            'The entire answer, including headings, must be in ${language.name}. '
            'Use Devanagari for Hindi and Nepali. This is the verse-page language, independent of the interface language.',
        messages: [
          {
            'role': 'user',
            'content':
                'Study this verse: ${AcharyaService.verseContext(widget.verse, language.code)}',
          },
        ],
        maxTokens: 2048,
      );
      if (!mounted || _activeGenerationId != thisId) return;
      app.aiStudyResults[targetKey] = answer;
      if (app.dipti.hasEnough(action)) {
        app.dipti.consume(action, note: 'Verse ${widget.verse.location}');
        app.changed();
      }
      // Changing verses, provider, language, or length cannot attach an old
      // result to the newly selected study context.
      if (mounted && cacheKey == targetKey) setState(() {});
    } catch (e) {
      if (mounted && _activeGenerationId == thisId && cacheKey == targetKey) {
        if (e is AcharyaException && e.isOffline) {
          app.connectivity.setOffline();
        }
        setState(
          () => error = e is AcharyaException ? e.message : 'Could not connect to AI. Check your internet connection and try again.',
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
          const Tag('AI-generated guidance'),
          const SizedBox(height: 10),
          CleanCommentaryView(text: answer, fontSize: 16, lineHeight: 1.6),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: DipaOfferingStatusBadge(
              app: app,
              dipaOffered:
                  (widget.contemplation
                          ? DiptiAction.nididhyasana
                          : DiptiAction.verseCommentary)
                      .cost,
              isCustomApiKey: app.aiAccessMode != AiAccessMode.diptiCredits,
            ),
          ),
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
                        final action = widget.contemplation
                            ? DiptiAction.nididhyasana
                            : DiptiAction.verseCommentary;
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
                            widget.contemplation
                                ? 'Bring this verse into daily life'
                                : 'More commentary from Acharya AI',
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
              const SizedBox(height: 6),
              DipaCostBadge(
                cost:
                    (widget.contemplation
                            ? DiptiAction.nididhyasana
                            : DiptiAction.verseCommentary)
                        .cost,
                size: 13,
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
                MaterialPageRoute(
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
