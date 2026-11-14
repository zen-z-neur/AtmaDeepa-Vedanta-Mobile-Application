import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app_localizations.dart';
import '../app_theme.dart';
import '../services/acharya_service.dart';
import '../ui_components.dart';
import 'atma_loading_indicator.dart';

/// Shows the small recovery prompt used when an AI request cannot reach the
/// provider or takes too long.
Future<bool> showAiRequestFailureDialog(
  BuildContext context, {
  required AcharyaFailureKind kind,
}) async {
  final retry = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      final offline = kind == AcharyaFailureKind.offline;
      return AlertDialog(
        title: Text(offline ? 'No internet connection' : 'Request timed out'),
        content: Text(
          offline
              ? 'Connect to the internet to continue with Acharya AI.'
              : 'The AI request took too long. You can try again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          AtmaFilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Try again'),
          ),
        ],
      );
    },
  );
  return retry == true;
}

/// The contemplative context for Acharya-AI's response processing card.
enum AcharyaContemplationMode {
  satsang,
  innerGuidance,
  verseCommentary,
  nididhyasana,
  conceptDissection,
}

class _ContemplationStage {
  const _ContemplationStage({
    required this.sanskritPill,
    required this.title,
    required this.subtitle,
  });

  final String sanskritPill;
  final String title;
  final String subtitle;
}

/// A luminous, involving, sacred contemplation card shown while Acharya-AI
/// reflects and prepares a response across all screens.
class AcharyaContemplationCard extends StatefulWidget {
  const AcharyaContemplationCard({
    super.key,
    this.mode = AcharyaContemplationMode.satsang,
    this.language,
    this.onCancel,
    this.margin = const EdgeInsets.only(top: 6, bottom: 14),
  });

  final AcharyaContemplationMode mode;
  final AppLanguage? language;
  final VoidCallback? onCancel;
  final EdgeInsetsGeometry margin;

  @override
  State<AcharyaContemplationCard> createState() =>
      _AcharyaContemplationCardState();
}

class _AcharyaContemplationCardState extends State<AcharyaContemplationCard>
    with SingleTickerProviderStateMixin {
  int _stageIndex = 0;
  int _elapsedSeconds = 0;
  late final DateTime _startedAt;
  Timer? _stageTimer;
  Timer? _elapsedTimer;
  late final AnimationController _auraController;

  List<_ContemplationStage> _stagesFor(AppLanguage lang) {
    return switch (widget.mode) {
      AcharyaContemplationMode.satsang => switch (lang) {
        AppLanguage.nepali => const [
          _ContemplationStage(
            sanskritPill: 'श्रवणम् · ŚRAVAṆA',
            title: 'गहिरो श्रवण र प्रश्न ग्रहण...',
            subtitle:
                'तपाईंको जिज्ञासाको मर्मलाई अद्वैत दृष्टीले आत्मसात् गर्दै',
          ),
          _ContemplationStage(
            sanskritPill: 'प्रस्थानत्रयी · ŚĀSTRA',
            title: 'उपनिषद् र गीताका प्रमाणहरूको अन्वेषण...',
            subtitle:
                'शास्त्रीय श्लोक, दृष्टान्त र आचार्य परम्पराको मन्थन हुँदैछ',
          ),
          _ContemplationStage(
            sanskritPill: 'मननम् · MANANA',
            title: 'सूक्ष्म वेदान्तिक विचार र युक्ति...',
            subtitle:
                'दृग्-दृश्य विवेकद्वारा संशय निवारणको सूत्र बुनिँदैछ',
          ),
          _ContemplationStage(
            sanskritPill: 'निदिध्यासनम् · CLARITY',
            title: 'साक्षी चैतन्यको प्रत्यक्ष दिग्दर्शन...',
            subtitle:
                'तपाईंको अन्तरतम आत्मातर्फ इशारा गर्ने स्पष्ट उत्तर तयार हुँदैछ',
          ),
        ],
        AppLanguage.hindi => const [
          _ContemplationStage(
            sanskritPill: 'श्रवणम् · ŚRAVAṆA',
            title: 'गहन श्रवण एवं प्रश्न का आकलन...',
            subtitle:
                'आपकी जिज्ञासा के मूल भाव को अद्वैत दृष्टि से सुना जा रहा है',
          ),
          _ContemplationStage(
            sanskritPill: 'प्रस्थानत्रयी · ŚĀSTRA',
            title: 'उपनिषद् एवं भगवद्गीता के प्रमाणों का मंथन...',
            subtitle:
                'प्रामाणिक श्लोकों, दृष्टान्तों तथा आचार्य वाणी का चयन हो रहा है',
          ),
          _ContemplationStage(
            sanskritPill: 'मननम् · MANANA',
            title: 'सूक्ष्म वेदान्तिक मनन एवं युक्ति...',
            subtitle:
                'दृग्-दृश्य विवेक द्वारा संशय निवारण का सूत्र पिरोया जा रहा है',
          ),
          _ContemplationStage(
            sanskritPill: 'निदिध्यासनम् · CLARITY',
            title: 'साक्षी चैतन्य का प्रत्यक्ष दिग्दर्शन...',
            subtitle:
                'आपके निज स्वरूप की ओर संकेत करता आलोकित उत्तर सज्जित हो रहा है',
          ),
        ],
        AppLanguage.english => const [
          _ContemplationStage(
            sanskritPill: 'ŚRAVAṆA · DEEP LISTENING',
            title: 'Attuning to the heart of your inquiry…',
            subtitle:
                'Receiving your question in the quiet light of non-dual awareness',
          ),
          _ContemplationStage(
            sanskritPill: 'PRASTHĀNA TRAYĪ · SCRIPTURE',
            title: 'Consulting Upaniṣads & Bhagavad Gītā…',
            subtitle:
                'Gathering classical pramāṇa verses and traditional commentaries',
          ),
          _ContemplationStage(
            sanskritPill: 'MANANA · VEDĀNTIC REFLECTION',
            title: 'Weaving yukti logic & living metaphors…',
            subtitle:
                'Distinguishing the changeless Seer from the changing seen',
          ),
          _ContemplationStage(
            sanskritPill: 'NIDIDHYĀSANA · DIRECT POINTER',
            title: 'Distilling luminous clarity for you…',
            subtitle:
                'Preparing a direct pointer to the Witness shining within',
          ),
        ],
      },
      AcharyaContemplationMode.innerGuidance => switch (lang) {
        AppLanguage.nepali => const [
          _ContemplationStage(
            sanskritPill: 'करुणा · SACRED SPACE',
            title: 'पूर्ण करुणा र आत्मीयतासाथ श्रवण...',
            subtitle:
                'तपाईंको मनको भावनालाई शान्त र सुरक्षित आकाशमा ग्रहण गर्दै',
          ),
          _ContemplationStage(
            sanskritPill: 'साक्षी-भाव · WITNESSING',
            title: 'मनका तरङ्गहरूलाई साक्षी भावले नियाल्दै...',
            subtitle:
                'भावनाको हलचलभन्दा पर रहेको अचल शान्तिको स्मरण हुँदैछ',
          ),
          _ContemplationStage(
            sanskritPill: 'आत्म-विचार · INNER LIGHT',
            title: 'अन्तरमनको स्पष्टता र शान्तिको स्पर्श...',
            subtitle:
                'तपाईंको हृदयलाई हल्का र आलोकित बनाउने मार्गदर्शन तयार हुँदैछ',
          ),
        ],
        AppLanguage.hindi => const [
          _ContemplationStage(
            sanskritPill: 'करुणा · SACRED SPACE',
            title: 'पूर्ण करुणा एवं आत्मीयता से श्रवण...',
            subtitle:
                'आपकी मनःस्थिति को शांत एवं सुरक्षित आकाश में ग्रहण किया जा रहा है',
          ),
          _ContemplationStage(
            sanskritPill: 'साक्षी-भाव · WITNESSING',
            title: 'मन की तरंगों का साक्षी-भाव से अवलोकन...',
            subtitle:
                'विचारों के कोलाहल से परे अचल शांति के स्रोत का स्मरण हो रहा है',
          ),
          _ContemplationStage(
            sanskritPill: 'आत्म-विचार · INNER LIGHT',
            title: 'आंतरिक स्पष्टता एवं बोध का आलोक...',
            subtitle:
                'आपके हृदय को शांत व आलोकित करने वाला मार्गदर्शन सज्जित हो रहा है',
          ),
        ],
        AppLanguage.english => const [
          _ContemplationStage(
            sanskritPill: 'KARUṆĀ · SACRED SPACE',
            title: 'Holding your inner state in quiet warmth…',
            subtitle:
                'Listening to what stirs in your heart without judgment or haste',
          ),
          _ContemplationStage(
            sanskritPill: 'SĀKṢĪ-BHĀVA · WITNESS INQUIRY',
            title: 'Tracing the wave back to the still ocean…',
            subtitle:
                'Gently discerning the passing feeling from the changeless Seer',
          ),
          _ContemplationStage(
            sanskritPill: 'ĀTMA-BODHA · INNER CLARITY',
            title: 'Kindling a gentle pointer to inner peace…',
            subtitle:
                'Preparing compassionate Vedāntic guidance for this moment',
          ),
        ],
      },
      AcharyaContemplationMode.verseCommentary => switch (lang) {
        AppLanguage.nepali => const [
          _ContemplationStage(
            sanskritPill: 'ान्वय · VERSE STUDY',
            title: 'श्लोकको गम्भीर तात्पर्य मन्थन हुँदैछ...',
            subtitle:
                'संस्कृत पदावली र अद्वैत दर्शनको मूल आशय उजागर गर्दै',
          ),
          _ContemplationStage(
            sanskritPill: 'भाष्यम् · PURPORT',
            title: 'शास्त्रीय दृष्टान्त र सूक्ष्म विवेचन...',
            subtitle:
                'आचार्य परम्पराअनुसार स्पष्ट र जीवन्त व्याख्या बुनिँदैछ',
          ),
          _ContemplationStage(
            sanskritPill: 'स्वाध्याय · ILLUMINATION',
            title: 'आत्म-बोधको आलोकित व्याख्या तयार हुँदैछ...',
            subtitle:
                'अध्ययन र आत्म-चिन्तनका लागि सारगर्भित भाष्य प्रस्तुत गरिँदैछ',
          ),
        ],
        AppLanguage.hindi => const [
          _ContemplationStage(
            sanskritPill: 'अन्वय · VERSE STUDY',
            title: 'श्लोक के गूढ़ तात्पर्य का मंथन...',
            subtitle:
                'संस्कृत पदावली एवं अद्वैत सिद्धांत के मूल आशय का उन्मीलन हो रहा है',
          ),
          _ContemplationStage(
            sanskritPill: 'भाष्यम् · PURPORT',
            title: 'शास्त्रीय दृष्टान्त एवं सूक्ष्म विवेचन...',
            subtitle:
                'आचार्य परम्परा के आलोक में सुस्पष्ट एवं जीवंत व्याख्या रची जा रही है',
          ),
          _ContemplationStage(
            sanskritPill: 'स्वाध्याय · ILLUMINATION',
            title: 'आत्म-बोध से युक्त भाष्य सज्जित हो रहा है...',
            subtitle:
                'स्वाध्याय एवं चिंतन हेतु सारगर्भित मार्गदर्शन प्रस्तुत किया जा रहा है',
          ),
        ],
        AppLanguage.english => const [
          _ContemplationStage(
            sanskritPill: 'ANVAYA · VERSE CONTEMPLATION',
            title: 'Unfolding the sacred purport of this verse…',
            subtitle:
                'Illuminating the Sanskrit terms and central non-dual teaching',
          ),
          _ContemplationStage(
            sanskritPill: 'BHĀṢYA · TRADITIONAL INSIGHT',
            title: 'Weaving classical analogies & subtle distinctions…',
            subtitle:
                'Drawing from traditional Advaita commentary to dissolve doubts',
          ),
          _ContemplationStage(
            sanskritPill: 'SVĀDHYĀYA · LIVING WISDOM',
            title: 'Distilling lucid commentary for your study…',
            subtitle:
                'Preparing a clear, contemplative exposition anchored in the text',
          ),
        ],
      },
      AcharyaContemplationMode.nididhyasana => switch (lang) {
        AppLanguage.nepali => const [
          _ContemplationStage(
            sanskritPill: 'निदिध्यासनम् · CONTEMPLATION',
            title: 'श्लोकको सत्यलाई प्रत्यक्ष साधनामा उतारिँदैछ...',
            subtitle:
                'दृग्-दृश्य विवेक र साक्षी-भावको व्यावहारिक विधि तयार हुँदैछ',
          ),
          _ContemplationStage(
            sanskritPill: 'अपरोक्षानुभूति · ABIDANCE',
            title: 'दैनिक जीवनमा आत्म-स्मरणको सूत्र बुनिँदैछ...',
            subtitle:
                'कर्म र व्यवहारको बीचमा साक्षी स्वरूपमा अडिग रहने कुञ्जी',
          ),
        ],
        AppLanguage.hindi => const [
          _ContemplationStage(
            sanskritPill: 'निदिध्यासनम् · CONTEMPLATION',
            title: 'श्लोक के सत्य को प्रत्यक्ष साधना में पिरोया जा रहा है...',
            subtitle:
                'दृग्-दृश्य विवेक एवं साक्षी-भाव की प्रायोगिक विधि सज्जित हो रही है',
          ),
          _ContemplationStage(
            sanskritPill: 'अपरोक्षानुभूति · ABIDANCE',
            title: 'दैनिक जीवन में आत्म-स्मरण का सूत्र...',
            subtitle:
                'व्यवहार के मध्य शांत साक्षी स्वरूप में स्थित रहने की कुंजी',
          ),
        ],
        AppLanguage.english => const [
          _ContemplationStage(
            sanskritPill: 'NIDIDHYĀSANA · MEDITATIVE INQUIRY',
            title: 'Crafting a direct contemplative practice…',
            subtitle:
                'Translating this verse into step-by-step Sākṣī-Bhāva & Ātma-Vicāra',
          ),
          _ContemplationStage(
            sanskritPill: 'JĪVANMUKTI · LIVING THE TRUTH',
            title: 'Anchoring wisdom into everyday life…',
            subtitle:
                'Preparing an immediate trigger to rest as the Witness in action',
          ),
        ],
      },
      AcharyaContemplationMode.conceptDissection => switch (lang) {
        AppLanguage.nepali => const [
          _ContemplationStage(
            sanskritPill: 'युक्ति-विचार · ANALYTICAL DISSECTION',
            title: 'वेदान्तिक युक्तिद्वारा संशयको सूक्ष्म चिरफार...',
            subtitle:
                'भ्रमको मूल कारण पहिचान गरी अद्वैत तर्कले स्पष्ट पार्दै',
          ),
          _ContemplationStage(
            sanskritPill: 'स्वानुभव · DIRECT VERIFICATION',
            title: 'प्रत्यक्ष स्वानुभवको कसौटी तयार हुँदैछ...',
            subtitle:
                'अहिले नै आफ्नो चेतनामा सत्य परख गर्ने स्पष्ट निर्देश',
          ),
        ],
        AppLanguage.hindi => const [
          _ContemplationStage(
            sanskritPill: 'युक्ति-विचार · ANALYTICAL DISSECTION',
            title: 'वेदान्तिक युक्ति द्वारा संशय का सूक्ष्म विश्लेषण...',
            subtitle:
                'भ्रान्ति के मूल कारण को पहचान कर अद्वैत तर्क से स्पष्ट किया जा रहा है',
          ),
          _ContemplationStage(
            sanskritPill: 'स्वानुभव · DIRECT VERIFICATION',
            title: 'प्रत्यक्ष स्वानुभव की कसौटी सज्जित हो रही है...',
            subtitle:
                'इसी क्षण अपने चैतन्य में सत्य को परखने का सीधा संकेत',
          ),
        ],
        AppLanguage.english => const [
          _ContemplationStage(
            sanskritPill: 'YUKTI-VICĀRA · ANALYTICAL DISSECTION',
            title: 'Dissecting the cognitive knot with Advaitic logic…',
            subtitle:
                'Examining the root assumption behind this doubt through classical Nyāya',
          ),
          _ContemplationStage(
            sanskritPill: 'SVĀNUBHAVA · SELF-VERIFICATION',
            title: 'Forging a razor-sharp pointer to direct experience…',
            subtitle:
                'Preparing an immediate test you can verify in awareness right now',
          ),
        ],
      },
    };
  }

  @override
  void initState() {
    super.initState();
    _startedAt = DateTime.now();
    _auraController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);

    _stageTimer = Timer.periodic(const Duration(milliseconds: 2800), (_) {
      if (!mounted) return;
      setState(() {
        _stageIndex++;
      });
    });

    _elapsedTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _elapsedSeconds = DateTime.now().difference(_startedAt).inSeconds;
      });
    });
  }

  @override
  void dispose() {
    _stageTimer?.cancel();
    _elapsedTimer?.cancel();
    _auraController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.language ?? context.appLanguage;
    final stages = _stagesFor(lang);
    final currentStage = stages[_stageIndex % stages.length];
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = AtmaColors.accent(context);
    final gold = AtmaColors.gold;

    final titleColor = isDark
        ? const Color(0xFFFAF3EB)
        : const Color(0xFF23150C);
    final subtitleColor = isDark
        ? const Color(0xFFC8B9AC)
        : const Color(0xFF66564B);

    final stopLabel = switch (lang) {
      AppLanguage.hindi => 'रोकें',
      AppLanguage.nepali => 'रोक्नुहोस्',
      AppLanguage.english => 'Stop',
    };

    return Padding(
      padding: widget.margin,
      child: AnimatedBuilder(
        animation: _auraController,
        builder: (context, _) {
          final pulse = Curves.easeInOutSine.transform(_auraController.value);
          final borderAlpha = isDark
              ? (0.28 + pulse * 0.28)
              : (0.22 + pulse * 0.24);
          final glowAlpha = isDark
              ? (0.14 + pulse * 0.14)
              : (0.08 + pulse * 0.09);

          return Container(
            key: const ValueKey('acharya-contemplation-card'),
            constraints: const BoxConstraints(maxWidth: 680),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isDark
                    ? [
                        const Color(0xFF261A13),
                        Color.lerp(
                          const Color(0xFF1C130E),
                          const Color(0xFF2E1D13),
                          pulse,
                        )!,
                      ]
                    : [
                        const Color(0xFFFFFCF8),
                        Color.lerp(
                          const Color(0xFFFAF1E6),
                          const Color(0xFFFFF4E4),
                          pulse,
                        )!,
                      ],
              ),
              border: Border.all(
                color: Color.lerp(accent, gold, pulse)!.withValues(
                  alpha: borderAlpha,
                ),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: accent.withValues(alpha: glowAlpha),
                  blurRadius: 18 + pulse * 8,
                  spreadRadius: pulse * 1.5,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(21),
              child: Stack(
                children: [
                  // Subtle ambient corner radial light
                  Positioned(
                    top: -28,
                    left: -24,
                    child: IgnorePointer(
                      child: Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              gold.withValues(
                                alpha: isDark
                                    ? (0.16 + pulse * 0.10)
                                    : (0.14 + pulse * 0.08),
                              ),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Top metadata bar: Sacred stage pill + Elapsed timer + Optional Stop button
                        Row(
                          children: [
                            Flexible(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 3.5,
                                ),
                                decoration: BoxDecoration(
                                  color: accent.withValues(
                                    alpha: isDark ? 0.18 : 0.10,
                                  ),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: accent.withValues(
                                      alpha: isDark ? 0.32 : 0.22,
                                    ),
                                    width: 0.8,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.auto_awesome_rounded,
                                      size: 12,
                                      color: Color.lerp(accent, gold, pulse),
                                    ),
                                    const SizedBox(width: 5),
                                    Flexible(
                                      child: AnimatedSwitcher(
                                        duration: const Duration(
                                          milliseconds: 260,
                                        ),
                                        child: Text(
                                          currentStage.sanskritPill,
                                          key: ValueKey(
                                            'pill_${widget.mode.name}_$_stageIndex',
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 0.6,
                                            color: accent,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            // Elapsed time capsule
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: (isDark ? Colors.white : Colors.black)
                                    .withValues(alpha: 0.06),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '${_elapsedSeconds}s',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: subtitleColor,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                            if (widget.onCancel != null) ...[
                              const SizedBox(width: 8),
                              Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  key: const ValueKey(
                                    'acharya-contemplation-stop',
                                  ),
                                  onTap: widget.onCancel,
                                  borderRadius: BorderRadius.circular(999),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: accent.withValues(
                                        alpha: isDark ? 0.22 : 0.12,
                                      ),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: accent.withValues(alpha: 0.4),
                                        width: 0.9,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.stop_rounded,
                                          size: 14,
                                          color: accent,
                                        ),
                                        const SizedBox(width: 3),
                                        Text(
                                          stopLabel,
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                            color: accent,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 12),
                        // Main content row: Sacred Diya emblem with breathing halo + Animated stage copy
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            // Sacred Diya with pulsing concentric aura
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  colors: [
                                    gold.withValues(
                                      alpha: isDark
                                          ? (0.24 + pulse * 0.16)
                                          : (0.20 + pulse * 0.14),
                                    ),
                                    accent.withValues(alpha: 0.05),
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                              child: const Center(
                                child: AtmaLoadingIndicator(
                                  size: 38,
                                  strokeWidth: 2.0,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 340),
                                switchInCurve: Curves.easeOutCubic,
                                switchOutCurve: Curves.easeInCubic,
                                transitionBuilder: (child, animation) {
                                  return FadeTransition(
                                    opacity: animation,
                                    child: SlideTransition(
                                      position: Tween<Offset>(
                                        begin: const Offset(0.0, 0.14),
                                        end: Offset.zero,
                                      ).animate(animation),
                                      child: child,
                                    ),
                                  );
                                },
                                child: Column(
                                  key: ValueKey(
                                    'stage_${widget.mode.name}_$_stageIndex',
                                  ),
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      currentStage.title,
                                      style: TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w800,
                                        color: titleColor,
                                        height: 1.28,
                                        letterSpacing: -0.1,
                                      ),
                                    ),
                                    const SizedBox(height: 3.5),
                                    Text(
                                      currentStage.subtitle,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w500,
                                        color: subtitleColor,
                                        height: 1.35,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        // Stage progression dots + breathing wave indicator
                        Row(
                          children: [
                            for (int i = 0; i < stages.length; i++) ...[
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 300),
                                curve: Curves.easeOutCubic,
                                width: (i == _stageIndex % stages.length)
                                    ? 22
                                    : 6,
                                height: 4.5,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(999),
                                  gradient: (i == _stageIndex % stages.length)
                                      ? LinearGradient(
                                          colors: [accent, gold],
                                        )
                                      : null,
                                  color: (i == _stageIndex % stages.length)
                                      ? null
                                      : accent.withValues(
                                          alpha: isDark ? 0.22 : 0.16,
                                        ),
                                ),
                              ),
                              if (i < stages.length - 1)
                                const SizedBox(width: 5),
                            ],
                            const Spacer(),
                            _SacredWaveDots(
                              progress: _auraController.value,
                              color: Color.lerp(accent, gold, pulse)!,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SacredWaveDots extends StatelessWidget {
  const _SacredWaveDots({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(3, (index) {
        final phase = (progress * math.pi * 2) + (index * 0.9);
        final wave = (math.sin(phase) + 1) / 2;
        return Container(
          margin: const EdgeInsets.only(left: 4),
          width: 4.5,
          height: 4.5,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color.withValues(alpha: 0.30 + wave * 0.65),
          ),
        );
      }),
    );
  }
}

/// Compact, live request status with elapsed seconds (delegates to the sacred
/// contemplation card so all AI surfaces share the elevated visual identity).
class AiThinkingStatus extends StatelessWidget {
  const AiThinkingStatus({
    super.key,
    this.label = 'Thinking…',
    this.mode = AcharyaContemplationMode.satsang,
    this.onCancel,
  });

  final String label;
  final AcharyaContemplationMode mode;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) => AcharyaContemplationCard(
    mode: mode,
    onCancel: onCancel,
  );
}
