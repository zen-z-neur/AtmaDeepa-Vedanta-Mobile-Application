import 'dart:async';
import 'dart:io' show Platform;
import 'dart:isolate';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:flutter/services.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../content_catalog.dart';
import '../services/acharya_service.dart';
import '../services/dipti_credit_service.dart';
import '../services/vedantic_concepts_data.dart';
import '../ui_components.dart';
import '../widgets/access_notice.dart';
import '../widgets/ai_request_feedback.dart';
import '../widgets/atma_skeletons.dart';
import '../widgets/dipa_widgets.dart';
import '../widgets/vedantic_concept_art.dart';

class DictionaryScreen extends StatefulWidget {
  const DictionaryScreen({super.key, required this.app});
  final AppController app;
  @override
  State<DictionaryScreen> createState() => _DictionaryScreenState();
}

class _DictionaryScreenState extends State<DictionaryScreen> {
  final TextEditingController _searchController = TextEditingController();
  String query = '', category = 'All Words';
  int _featuredOffset = 0;
  bool _sortAlphabetical = false;

  static const List<(String, IconData)> _categories = [
    ('All Words', Icons.apps_rounded),
    ('Tattva', Icons.wb_sunny_outlined),
    ('Pramana', Icons.visibility_outlined),
    ('Sadhana', Icons.self_improvement_rounded),
    ('Consciousness', Icons.psychology_outlined),
    ('Moksha', Icons.auto_awesome_outlined),
    ('Cosmology', Icons.public_rounded),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Color _categoryAccent(String rawCategory, bool isDark) {
    final c = rawCategory.toLowerCase();
    if (c.contains('tattva')) {
      return isDark ? const Color(0xFFF59E0B) : const Color(0xFFD97706);
    }
    if (c.contains('pramana')) {
      return isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7);
    }
    if (c.contains('sadhana')) {
      return isDark ? const Color(0xFF34D399) : const Color(0xFF059669);
    }
    if (c.contains('consciousness')) {
      return isDark ? const Color(0xFFA78BFA) : const Color(0xFF7C3AED);
    }
    if (c.contains('moksha')) {
      return isDark ? const Color(0xFFE4C391) : const Color(0xFF876338);
    }
    if (c.contains('cosmology')) {
      return isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0D9488);
    }
    return isDark ? AtmaColors.primaryDark : AtmaColors.primaryLight;
  }

  IconData _categoryIcon(String rawCategory) {
    final c = rawCategory.toLowerCase();
    if (c.contains('tattva')) return Icons.wb_sunny_outlined;
    if (c.contains('pramana')) return Icons.visibility_outlined;
    if (c.contains('sadhana')) return Icons.self_improvement_rounded;
    if (c.contains('consciousness')) return Icons.psychology_outlined;
    if (c.contains('moksha')) return Icons.auto_awesome_outlined;
    if (c.contains('cosmology')) return Icons.public_rounded;
    return Icons.menu_book_rounded;
  }

  bool _matchesQuery(Json e, String rawQuery) {
    final q = rawQuery.trim();
    if (q.isEmpty) return true;

    // 1. Direct Sanskrit check (supports Devanagari input)
    final sanskrit = (e['sanskritWord'] as String? ?? '').trim();
    if (sanskrit.toLowerCase().contains(q.toLowerCase())) return true;

    // 2. Transliteration (IAST) normalized search
    final normQ = normalizeSearch(q);
    if (normQ.isEmpty) return true;

    final normTranslit = normalizeSearch(e['transliteration'] as String? ?? '');
    if (normTranslit.contains(normQ)) return true;

    // 3. ID match (e.g. moksha, adhyaropa)
    final id = normalizeSearch(e['id'] as String? ?? '');
    if (id.contains(normQ)) return true;

    // 4. Meanings/Category match so concepts are discoverable in any language
    final combined = normalizeSearch(
      '${e['literalMeaning']} ${e['vedanticMeaning']} ${e['category']} ${e['rootAndBreakdown']}',
    );
    return combined.contains(normQ);
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = AtmaColors.accent(context);
    final allWords = app.catalog.dictionary;

    final entries = allWords
        .where(
          (e) =>
              (category == 'All Words' ||
                  (e['category'] as String).contains(category)) &&
              _matchesQuery(e, query),
        )
        .toList();

    if (_sortAlphabetical) {
      entries.sort(
        (a, b) => normalizeSearch(a['transliteration'] as String? ?? '')
            .compareTo(normalizeSearch(b['transliteration'] as String? ?? '')),
      );
    }

    final featuredPool = category == 'All Words'
        ? allWords
        : allWords
              .where((e) => (e['category'] as String).contains(category))
              .toList();
    final featuredWord = featuredPool.isNotEmpty
        ? featuredPool[(DateTime.now().day + _featuredOffset) %
              featuredPool.length]
        : null;

    return Scaffold(
      appBar: PageHeader(
        title: 'वेदान्त-शब्दावली',
        actions: [
          if (featuredPool.length > 1)
            IconButton(
              tooltip: context.tr('Discover another term'),
              icon: Icon(Icons.shuffle_rounded, size: 20, color: accent),
              onPressed: () {
                HapticFeedback.selectionClick();
                setState(() => _featuredOffset++);
              },
            ),
        ],
      ),
      body: Column(
        children: [
          // 1. Minimal Translucent Search Bar (Borderless)
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 6, 18, 10),
            child: Container(
              decoration: BoxDecoration(
                color: isDark
                    ? AtmaColors.surfaceDark.withValues(alpha: 0.78)
                    : Colors.white.withValues(alpha: 0.84),
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
                    blurRadius: 12,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: TextField(
                controller: _searchController,
                onChanged: (v) => setState(() => query = v),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: isDark ? Colors.white : const Color(0xFF1E120C),
                ),
                decoration: InputDecoration(
                  filled: false,
                  labelText: context.tr('Search word in Sanskrit or English'),
                  labelStyle: TextStyle(
                    fontSize: 13.5,
                    color: AtmaColors.muted(context),
                  ),
                  hintText: context.tr('Try: atman, maya, moksha, आत्मन्...'),
                  hintStyle: TextStyle(
                    fontSize: 13.5,
                    color: isDark ? Colors.white38 : Colors.black38,
                  ),
                  prefixIcon: Container(
                    margin: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: isDark ? 0.16 : 0.10),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.search_rounded, size: 19, color: accent),
                  ),
                  suffixIcon: query.isNotEmpty
                      ? IconButton(
                          icon: Icon(
                            Icons.clear_rounded,
                            size: 19,
                            color: accent,
                          ),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => query = '');
                          },
                        )
                      : null,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                ),
              ),
            ),
          ),

          // 2. Translucent Borderless Category Pills
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              children: [
                for (final (value, iconData) in _categories)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _buildCategoryChip(
                      context,
                      label: value,
                      icon: iconData,
                      selected: category == value,
                      isDark: isDark,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => category = value);
                      },
                    ),
                  ),
              ],
            ),
          ),

          // 3. Count & Sort Control Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 6),
            child: Row(
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accent,
                  ),
                ),
                const SizedBox(width: 7),
                AtmaText(
                  '${entries.length} words',
                  style: TextStyle(
                    color: AtmaColors.muted(context),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _sortAlphabetical = !_sortAlphabetical);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: _sortAlphabetical
                          ? accent.withValues(alpha: isDark ? 0.20 : 0.12)
                          : (isDark
                                ? AtmaColors.surfaceDark.withValues(alpha: 0.72)
                                : Colors.white.withValues(alpha: 0.80)),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.sort_by_alpha_rounded,
                          size: 14,
                          color: accent,
                        ),
                        const SizedBox(width: 4),
                        AtmaText(
                          _sortAlphabetical ? 'A–Z Sorted' : 'Canonical Order',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 4. Vocabulary Feed (Spotlight Hero + Contrasting Word Cards)
          Expanded(
            child: entries.isEmpty
                ? const ContentList(
                    children: [
                      EmptyState(
                        icon: Icons.translate_rounded,
                        title: 'No terms found',
                        message: 'Try another word or category.',
                      ),
                    ],
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
                    scrollCacheExtent: const ScrollCacheExtent.pixels(1200),
                    itemCount:
                        entries.length +
                        (query.trim().isEmpty && featuredWord != null ? 1 : 0),
                    itemBuilder: (context, index) {
                      final hasHero =
                          query.trim().isEmpty && featuredWord != null;
                      if (hasHero && index == 0) {
                        return _buildSpotlightCard(
                          context,
                          app,
                          featuredWord,
                          isDark,
                        );
                      }
                      final e = entries[hasHero ? index - 1 : index];
                      return _buildVocabularyCard(context, app, e, isDark);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryChip(
    BuildContext context, {
    required String label,
    required IconData icon,
    required bool selected,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    final accent = _categoryAccent(label, isDark);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
          decoration: BoxDecoration(
            gradient: selected ? AtmaColors.actionFill(context) : null,
            color: selected
                ? null
                : (isDark
                      ? AtmaColors.surfaceDark.withValues(alpha: 0.74)
                      : Colors.white.withValues(alpha: 0.82)),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: selected
                    ? AtmaColors.primaryCta.withValues(
                        alpha: isDark ? 0.28 : 0.20,
                      )
                    : Colors.black.withValues(alpha: isDark ? 0.18 : 0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 14.5,
                color: selected ? AtmaColors.onAction : accent,
              ),
              const SizedBox(width: 6),
              AtmaText(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected
                      ? AtmaColors.onAction
                      : (isDark ? Colors.white : const Color(0xFF1E120C)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSpotlightCard(
    BuildContext context,
    AppController app,
    Json word,
    bool isDark,
  ) {
    final sanskrit = word['sanskritWord'] as String? ?? '';
    final translit = word['transliteration'] as String? ?? '';
    final cat = word['category'] as String? ?? '';
    final literal = word['literalMeaning'] as String? ?? '';
    final root = word['rootAndBreakdown'] as String? ?? '';
    final accent = AtmaColors.accent(context);
    final catAccent = _categoryAccent(cat, isDark);

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? [
                    const Color(0xFF2D1F18).withValues(alpha: 0.84),
                    const Color(0xFF1E1612).withValues(alpha: 0.84),
                  ]
                : [
                    const Color(0xFFFFFAF5).withValues(alpha: 0.92),
                    const Color(0xFFF6E9DD).withValues(alpha: 0.88),
                  ],
          ),
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.30 : 0.06),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: () => app.openWord(word['id'] as String),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 15, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          gradient: AtmaColors.actionFill(context),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Icon(
                              Icons.auto_awesome_rounded,
                              size: 12,
                              color: Colors.white,
                            ),
                            SizedBox(width: 5),
                            AtmaText(
                              'Word of Contemplation',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: catAccent.withValues(
                              alpha: isDark ? 0.16 : 0.11,
                            ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: AtmaText(
                            cat,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: catAccent,
                            ),
                          ),
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: context.tr('Pronunciation'),
                        onPressed: () {
                          unawaited(
                            app.speakText(
                              sanskrit,
                              id: 'spotlight_${word['id']}',
                            ),
                          );
                        },
                        icon: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: accent.withValues(
                              alpha: isDark ? 0.18 : 0.12,
                            ),
                          ),
                          child: Icon(
                            Icons.volume_up_rounded,
                            size: 16,
                            color: accent,
                          ),
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: context.tr('Next term'),
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          setState(() => _featuredOffset++);
                        },
                        icon: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: accent.withValues(
                              alpha: isDark ? 0.18 : 0.12,
                            ),
                          ),
                          child: Icon(
                            Icons.refresh_rounded,
                            size: 16,
                            color: accent,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Flexible(
                        child: AtmaText(
                          sanskrit,
                          translate: false,
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: isDark
                                ? Colors.white
                                : const Color(0xFF1C100B),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: AtmaText(
                          translit,
                          translate: false,
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            color: accent,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (literal.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    AtmaText(
                      literal,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.45,
                        color: isDark
                            ? const Color(0xFFD6CEC7)
                            : const Color(0xFF3E352F),
                      ),
                    ),
                  ],
                  if (root.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          Icons.account_tree_outlined,
                          size: 13,
                          color: catAccent,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: AtmaText(
                            root,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: AtmaColors.muted(context),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          Icons.arrow_forward_rounded,
                          size: 16,
                          color: accent,
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildVocabularyCard(
    BuildContext context,
    AppController app,
    Json e,
    bool isDark,
  ) {
    final sanskrit = e['sanskritWord'] as String? ?? '';
    final transliteration = e['transliteration'] as String? ?? '';
    final rawCat = e['category'] as String? ?? '';
    final literal = e['literalMeaning'] as String? ?? '';
    final vedantic = e['vedanticMeaning'] as String? ?? '';
    final preview = literal.isNotEmpty ? literal : vedantic;
    final catColor = _categoryAccent(rawCat, isDark);
    final catIcon = _categoryIcon(rawCat);

    return Padding(
      key: ValueKey('vocabulary_${e['id']}'),
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        decoration: BoxDecoration(
          color: isDark
              ? AtmaColors.surfaceDark.withValues(alpha: 0.76)
              : Colors.white.withValues(alpha: 0.84),
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => app.openWord(e['id'] as String),
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 13, 12, 13),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Balanced Translucent Category Badge (Borderless)
                  Container(
                    width: 44,
                    height: 44,
                    margin: const EdgeInsets.only(top: 2),
                    decoration: BoxDecoration(
                      color: catColor.withValues(alpha: isDark ? 0.16 : 0.11),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    alignment: Alignment.center,
                    child: Icon(catIcon, size: 20, color: catColor),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Wrap(
                                spacing: 8,
                                runSpacing: 2,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  AtmaText(
                                    sanskrit,
                                    translate: false,
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.2,
                                      color: isDark
                                          ? Colors.white
                                          : const Color(0xFF1C100B),
                                    ),
                                  ),
                                  AtmaText(
                                    transliteration,
                                    translate: false,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: catColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: catColor.withValues(
                                  alpha: isDark ? 0.15 : 0.10,
                                ),
                                borderRadius: BorderRadius.circular(9),
                              ),
                              child: AtmaText(
                                rawCat,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: catColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (preview.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          AtmaText(
                            preview,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.45,
                              color: AtmaColors.muted(context),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 32,
                          minHeight: 32,
                        ),
                        tooltip: context.tr('Pronunciation'),
                        onPressed: () {
                          unawaited(
                            app.speakText(sanskrit, id: 'vocab_${e['id']}'),
                          );
                        },
                        icon: Icon(
                          Icons.volume_up_rounded,
                          size: 18,
                          color: catColor,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: AtmaColors.muted(context),
                      ),
                    ],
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

class WordDetailScreen extends StatelessWidget {
  const WordDetailScreen({super.key, required this.app, required this.wordId});

  final AppController app;
  final String wordId;

  @override
  Widget build(BuildContext context) {
    final e = app.catalog.dictionary
        .where((w) => w['id'] == wordId)
        .firstOrNull;

    if (e == null) {
      return Scaffold(
        appBar: PageHeader(title: 'शब्दावली', onBack: app.back),
        body: const ContentList(
          children: [
            EmptyState(
              icon: Icons.translate_rounded,
              title: 'Word not found',
              message: 'This term could not be located in the vocabulary.',
            ),
          ],
        ),
      );
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = AtmaColors.accent(context);
    final sanskrit = e['sanskritWord'] as String;
    final transliteration = e['transliteration'] as String;
    final category = e['category'] as String;
    final grammatical = e['grammaticalCategory'] as String? ?? '';
    final literalMeaning = e['literalMeaning'] as String? ?? '';
    final vedanticMeaning = e['vedanticMeaning'] as String? ?? '';
    final rootBreakdown = e['rootAndBreakdown'] as String? ?? '';
    final analogy = e['classicalAnalogy'] as String? ?? '';
    final keyVerses = List<String>.from(e['keyVerses'] as List? ?? []);

    final sameCatTerms = app.catalog.dictionary
        .where(
          (w) =>
              w['id'] != wordId &&
              (w['category'] as String? ?? '').contains(
                category.split('·').first.trim(),
              ),
        )
        .toList();
    final relatedTerms =
        (sameCatTerms.isNotEmpty
                ? sameCatTerms
                : app.catalog.dictionary.where((w) => w['id'] != wordId))
            .take(6)
            .toList();

    return Scaffold(
      appBar: PageHeader(
        title: sanskrit,
        onBack: app.back,
        actions: [
          IconButton(
            icon: const Icon(Icons.copy_rounded, size: 20),
            tooltip: context.tr('Copy Word & Meaning'),
            onPressed: () {
              Clipboard.setData(
                ClipboardData(
                  text:
                      '$sanskrit ($transliteration)\n\n'
                      'Literal: $literalMeaning\n\n'
                      'Vedantic: $vedanticMeaning\n\n'
                      'Root: $rootBreakdown\n\n'
                      '— Vedānta Śabdāvalī',
                ),
              );
              showMessage(context, 'Copied');
            },
          ),
          IconButton(
            icon: const Icon(Icons.share_outlined, size: 20),
            tooltip: context.tr('Share'),
            onPressed: () => shareWord(context, e),
          ),
        ],
      ),
      body: ContentList(
        children: [
          // 1. Translucent Borderless Hero Card (No Watermark)
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isDark
                    ? [
                        const Color(0xFF2D1F18).withValues(alpha: 0.84),
                        const Color(0xFF1E1612).withValues(alpha: 0.84),
                      ]
                    : [
                        const Color(0xFFFFFAF5).withValues(alpha: 0.92),
                        const Color(0xFFF6E9DD).withValues(alpha: 0.88),
                      ],
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.30 : 0.06),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Tag(category, icon: Icons.category_outlined),
                      if (grammatical.isNotEmpty) Tag(grammatical),
                    ],
                  ),
                  const SizedBox(height: 16),
                  AtmaText(
                    sanskrit,
                    translate: false,
                    style: TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.3,
                      color: isDark ? Colors.white : const Color(0xFF1C100B),
                    ),
                  ),
                  const SizedBox(height: 4),
                  AtmaText(
                    transliteration,
                    translate: false,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: accent,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      AtmaFilledButton.icon(
                        onPressed: () {
                          unawaited(
                            app.speakText(sanskrit, id: 'word_$wordId'),
                          );
                          showMessage(
                            context,
                            'Pronunciation for $transliteration',
                          );
                        },
                        icon: const Icon(Icons.volume_up_rounded, size: 18),
                        label: const AtmaText('Pronunciation'),
                      ),
                      FilledButton.tonalIcon(
                        style: FilledButton.styleFrom(
                          backgroundColor: isDark
                              ? Colors.white.withValues(alpha: 0.08)
                              : Colors.white.withValues(alpha: 0.80),
                          foregroundColor: accent,
                          side: BorderSide.none,
                          shape: const StadiumBorder(),
                        ),
                        onPressed: () {
                          if (app.isLimitedAccessMode) {
                            showFeatureUnavailableSheet(
                              context: context,
                              app: app,
                              feature: RestrictedFeature.acharya,
                            );
                            return;
                          }
                          app.go(Destination.acharya);
                          unawaited(
                            app.sendInquiry(
                              'Explain the Vedantic meaning, root, and significance of $sanskrit ($transliteration).',
                            ),
                          );
                        },
                        icon: Icon(
                          Icons.auto_awesome_rounded,
                          size: 17,
                          color: accent,
                        ),
                        label: const AtmaText('Inquire with Acharya'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // 2. सरलार्थः · Literal Meaning (Balanced Translucent Surface Card)
          if (literalMeaning.isNotEmpty) ...[
            const SectionLabel(
              'सरलार्थः · Literal Meaning',
              tone: AtmaTone.meaning,
            ),
            _buildContrastingDetailCard(
              context,
              icon: Icons.lightbulb_outline_rounded,
              accentColor: accent,
              bgColor: isDark
                  ? AtmaColors.surfaceDark.withValues(alpha: 0.78)
                  : Colors.white.withValues(alpha: 0.86),
              child: AtmaText(
                literalMeaning,
                style: TextStyle(
                  fontSize: 15.5,
                  height: 1.65,
                  fontWeight: FontWeight.w500,
                  color: isDark
                      ? const Color(0xFFF3ECE6)
                      : const Color(0xFF1E140E),
                ),
              ),
            ),
          ],

          // 3. वेदान्त-तात्पर्यम् · Vedantic Meaning (Sacred Gold Translucent Card)
          if (vedanticMeaning.isNotEmpty) ...[
            const SectionLabel(
              'वेदान्त-तात्पर्यम् · Vedantic Purport',
              tone: AtmaTone.wisdom,
            ),
            _buildContrastingDetailCard(
              context,
              icon: Icons.auto_awesome_rounded,
              accentColor: isDark
                  ? const Color(0xFFE4C391)
                  : const Color(0xFF876338),
              bgColor: isDark
                  ? const Color(0xFF231D16).withValues(alpha: 0.78)
                  : const Color(0xFFFAF6EE).withValues(alpha: 0.86),
              child: AtmaText(
                vedanticMeaning,
                style: TextStyle(
                  fontSize: 15.5,
                  height: 1.7,
                  color: isDark
                      ? const Color(0xFFF3ECE6)
                      : const Color(0xFF221A12),
                ),
              ),
            ),
          ],

          // 4. संस्कृत-व्युत्पत्तिः · Root & Morphology (Luminous Azure Translucent Card)
          if (rootBreakdown.isNotEmpty) ...[
            const SectionLabel(
              'संस्कृत-व्युत्पत्तिः · Root & Morphology',
              tone: AtmaTone.study,
            ),
            _buildContrastingDetailCard(
              context,
              icon: Icons.account_tree_outlined,
              accentColor: isDark
                  ? const Color(0xFF38BDF8)
                  : const Color(0xFF0284C7),
              bgColor: isDark
                  ? const Color(0xFF162028).withValues(alpha: 0.78)
                  : const Color(0xFFF3F8FC).withValues(alpha: 0.86),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AtmaText(
                    rootBreakdown,
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.7,
                      fontWeight: FontWeight.w600,
                      color: isDark
                          ? const Color(0xFFEBF3F9)
                          : const Color(0xFF162430),
                    ),
                  ),
                  if (grammatical.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color:
                            (isDark
                                    ? const Color(0xFF38BDF8)
                                    : const Color(0xFF0284C7))
                                .withValues(alpha: isDark ? 0.16 : 0.11),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: AtmaText(
                        grammatical,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? const Color(0xFF38BDF8)
                              : const Color(0xFF0284C7),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],

          // 5. दृष्टान्तः · Classical Analogy (Contemplative Sage Translucent Card)
          if (analogy.isNotEmpty) ...[
            const SectionLabel(
              'दृष्टान्तः · Classical Analogy',
              tone: AtmaTone.contemplation,
            ),
            _buildContrastingDetailCard(
              context,
              icon: Icons.spa_outlined,
              accentColor: isDark
                  ? const Color(0xFF66BB6A)
                  : const Color(0xFF2E7D32),
              bgColor: isDark
                  ? const Color(0xFF172219).withValues(alpha: 0.78)
                  : const Color(0xFFF3F8F3).withValues(alpha: 0.86),
              child: AtmaText(
                analogy,
                style: TextStyle(
                  fontSize: 15,
                  height: 1.65,
                  color: isDark
                      ? const Color(0xFFE6F0E8)
                      : const Color(0xFF172E1E),
                ),
              ),
            ),
          ],

          // 6. प्रमाण-श्लोकाः · Key Canonical Verses
          if (keyVerses.isNotEmpty) ...[
            const SectionLabel('प्रमाण-श्लोकाः · Canonical Scripture Verses'),
            for (final id in keyVerses)
              if (app.catalog.findPassage(id) != null)
                PassageTile(passage: app.catalog.findPassage(id)!, app: app),
          ],

          // 7. Related Terms in this Domain (Translucent Borderless Cards)
          if (relatedTerms.isNotEmpty) ...[
            const SectionLabel('Related Vocabulary'),
            SizedBox(
              height: 82,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: relatedTerms.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, idx) {
                  final rel = relatedTerms[idx];
                  return Container(
                    width: 185,
                    decoration: BoxDecoration(
                      color: isDark
                          ? AtmaColors.surfaceDark.withValues(alpha: 0.76)
                          : Colors.white.withValues(alpha: 0.84),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: isDark ? 0.24 : 0.04,
                          ),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => app.openWord(rel['id'] as String),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              AtmaText(
                                rel['sanskritWord'] as String? ?? '',
                                translate: false,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 3),
                              AtmaText(
                                rel['transliteration'] as String? ?? '',
                                translate: false,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: accent,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildContrastingDetailCard(
    BuildContext context, {
    required IconData icon,
    required Color accentColor,
    required Color bgColor,
    required Widget child,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.04),
            blurRadius: 14,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            margin: const EdgeInsets.only(top: 2),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: isDark ? 0.18 : 0.12),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, size: 19, color: accentColor),
          ),
          const SizedBox(width: 14),
          Expanded(child: child),
        ],
      ),
    );
  }
}

class SavedScreen extends StatefulWidget {
  const SavedScreen({super.key, required this.app});
  final AppController app;
  @override
  State<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends State<SavedScreen> {
  String query = '', scriptureId = 'all';
  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    return ListenableBuilder(
      listenable: Listenable.merge([app, app.auth, app.connectivity]),
      builder: (context, _) {
        if (app.isGuest) {
          return FeatureUnavailableScaffold(
            app: app,
            feature: RestrictedFeature.saved,
            onBack: app.back,
          );
        }
        final all = app.catalog.passages
            .where((v) => app.savedIds.contains(v.id) || app.hasVerseNote(v.id))
            .toList();
        final results = all
            .where(
              (v) =>
                  (scriptureId == 'all' || v.scriptureId == scriptureId) &&
                  '${v.original} ${v.meaning} ${v.reference} ${app.getVerseNote(v.id)}'
                      .toLowerCase()
                      .contains(query.toLowerCase()),
            )
            .toList();
        return Scaffold(
          appBar: PageHeader(title: 'सङ्गृहीतमन्त्राः', onBack: app.back),
          body: ContentList(
            children: [
              if (app.isOffline) ...[
                AccessRestrictionBanner(app: app, compact: true),
                const SizedBox(height: 12),
              ],
              if (all.isEmpty)
                EmptyState(
                  icon: Icons.bookmark_border_rounded,
                  title: 'शान्तिः · No Bookmarked Verses',
                  message: 'Save a passage while reading to return to it for daily contemplation.',
                  action: AtmaFilledButton.icon(
                    onPressed: () => app.go(Destination.darshanam),
                    icon: const Icon(Icons.explore_outlined),
                    label: const AtmaText('Explore Scriptures'),
                  ),
                )
              else ...[
                TextField(
                  onChanged: (v) => setState(() => query = v),
                  decoration: InputDecoration(
                    hintText: context.tr('Filter saved verses…'),
                    prefixIcon: const Icon(Icons.search_rounded),
                  ),
                ),
                const SizedBox(height: 13),
                DropdownButtonFormField<String>(
                  initialValue: scriptureId,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: context.tr('Scripture'),
                  ),
                  items: [
                    DropdownMenuItem(
                      value: 'all',
                      child: AtmaText(
                        (app.uiLanguage != AppLanguage.english ||
                                app.readingLanguage != AppLanguage.english)
                            ? UiCopy.translate(
                                'All Scriptures',
                                app.uiLanguage != AppLanguage.english
                                    ? app.uiLanguage
                                    : app.readingLanguage,
                              )
                            : 'All Scriptures',
                        translate: false,
                      ),
                    ),
                    for (final id in all.map((v) => v.scriptureId).toSet())
                      DropdownMenuItem(
                        value: id,
                        child: AtmaText(
                          app.catalog
                              .scripture(id)
                              .titleFor(
                                app.uiLanguage != AppLanguage.english
                                    ? app.uiLanguage
                                    : app.readingLanguage,
                              ),
                          translate: false,
                        ),
                      ),
                  ],
                  onChanged: (v) => setState(() => scriptureId = v!),
                ),
                const SizedBox(height: 20),
                for (final verse in results) ...[
                  Panel(
                    tone: AtmaTone.scripture,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            BookThumbnail(
                              assetPath: app.catalog
                                  .scripture(verse.scriptureId)
                                  .coverAssetPath,
                              width: 22,
                              height: 32,
                              elevation: 1.5,
                              showSpine: false,
                              fallbackSymbol: app.catalog
                                  .scripture(verse.scriptureId)
                                  .symbol,
                              fallbackTitle: app.catalog
                                  .scripture(verse.scriptureId)
                                  .latinMonogram,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: AtmaText(
                                '${app.catalog.scripture(verse.scriptureId).title} · ${verse.location}',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: context.tr('Remove bookmark'),
                              icon: const Icon(Icons.bookmark_rounded),
                              onPressed: () {
                                app.toggleSaved(verse.id);
                                showMessage(
                                  context,
                                  'Bookmark removed',
                                  actionLabel: 'Undo',
                                  onAction: () => app.toggleSaved(verse.id),
                                  duration: const Duration(milliseconds: 3200),
                                );
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          verse.original,
                          style: AtmaType.scripture(
                            size: 19 * app.fontScale,
                            height: 1.45,
                          ),
                        ),
                        if (app.visibleLayers.contains(
                          VerseLayer.transliteration,
                        )) ...[
                          const SizedBox(height: 14),
                          AtmaText(
                            verse.transliteration,
                            translate: false,
                            style: TextStyle(
                              fontStyle: FontStyle.italic,
                              color: AtmaColors.muted(context),
                              height: 1.6,
                            ),
                          ),
                        ],
                        const Divider(),
                        AtmaText(
                          verse.meaningFor(app.readingLanguage.code),
                          translate: false,
                          style: const TextStyle(fontSize: 15, height: 1.7),
                        ),
                        if (app.hasVerseNote(verse.id)) ...[
                          const SizedBox(height: 12),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.primary
                                  .withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: Theme.of(context).colorScheme.primary
                                    .withValues(alpha: 0.20),
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.edit_note_rounded,
                                  size: 18,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    app.getVerseNote(verse.id),
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontStyle: FontStyle.italic,
                                      height: 1.45,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 5,
                          children: [
                            for (final c in verse.concepts.take(3)) Tag(c),
                          ],
                        ),
                        const SizedBox(height: 13),
                        Row(
                          children: [
                            IconButton(
                              tooltip: context.tr('Copy verse'),
                              onPressed: () => copyText(
                                context,
                                '${verse.reference}\n${verse.original}\n${verse.meaningFor(app.readingLanguage.code)}',
                              ),
                              icon: const Icon(Icons.copy_outlined, size: 20),
                            ),
                            IconButton(
                              tooltip: context.tr('Share verse'),
                              onPressed: () => sharePassage(context, verse),
                              icon: const Icon(
                                Icons.ios_share_rounded,
                                size: 20,
                              ),
                            ),
                            const Spacer(),
                            TextButton.icon(
                              onPressed: () => app.openPassage(verse.id),
                              iconAlignment: IconAlignment.end,
                              icon: const Icon(
                                Icons.arrow_forward_rounded,
                                size: 17,
                              ),
                              label: const AtmaText('Read in Context'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                if (results.isEmpty)
                  const EmptyState(
                    icon: Icons.search_off_rounded,
                    title: 'No saved matches',
                    message: 'Try another filter.',
                  ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, required this.app, this.initialQuery});
  final AppController app;
  final String? initialQuery;
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  late final query = TextEditingController(text: widget.initialQuery ?? '');
  String scripture = 'all';
  int? chapter;
  bool byNumber = false, submitted = false, isSearching = false;
  List<Passage> results = [];
  int shown = 50;
  int _searchSeq = 0;

  @override
  void initState() {
    super.initState();
    if (widget.initialQuery != null) _runSearchSyncOrAsync(inInitState: true);
  }

  @override
  void dispose() {
    query.dispose();
    super.dispose();
  }

  static Future<List<int>> _filterSearchRecordsAsync(
    String rawQuery,
    List<(int, String)> records,
  ) => Isolate.run(
    () => <int>[
      for (final entry in records)
        if (matchesSearchIndex(rawQuery, entry.$2)) entry.$1,
    ],
  );

  void _startSearch() {
    _runSearchSyncOrAsync(inInitState: false);
  }

  void _runSearchSyncOrAsync({required bool inInitState}) {
    final rawQuery = query.text.trim();
    final q = normalizeSearch(rawQuery);
    final selectedScripture = scripture;
    final selectedChapter = chapter;
    final searchByNumber = byNumber;

    if (searchByNumber && selectedScripture == 'all') {
      results = [];
      submitted = true;
      isSearching = false;
      shown = 50;
      if (!inInitState && mounted) setState(() {});
      return;
    }

    final catalog = widget.app.catalog;
    final needsHydration = !kIsWeb &&
        catalog is LocalCatalog &&
        catalog.isSplitCatalog &&
        (selectedScripture != 'all'
            ? !catalog.isScriptureHydrated(selectedScripture)
            : catalog.scriptures.any(
                (s) => !catalog.isScriptureHydrated(s.id),
              ));

    if (!needsHydration &&
        (kIsWeb ||
            catalog.passages.length <= 80 ||
            Platform.environment.containsKey('FLUTTER_TEST'))) {
      final verseNum = searchByNumber ? int.tryParse(q) : null;
      final scriptureIdx = <String, String>{
        for (final s in catalog.scriptures) s.id: s.searchIndex,
      };
      results = catalog.passages.where((v) {
        if (selectedScripture != 'all' && v.scriptureId != selectedScripture) {
          return false;
        }
        if (selectedChapter != null && v.chapter != selectedChapter) {
          return false;
        }
        if (q.isEmpty) return true;
        if (searchByNumber) {
          if (verseNum == null || verseNum < 1) return false;
          return v.number == verseNum;
        }
        return matchesSearchIndex(
          rawQuery,
          '${scriptureIdx[v.scriptureId] ?? ''} ${v.searchIndex}',
        );
      }).toList();
      submitted = true;
      isSearching = false;
      shown = 50;
      if (!inInitState && mounted) setState(() {});
      return;
    }

    unawaited(_search());
  }

  Future<void> _search() async {
    final seq = ++_searchSeq;
    final rawQuery = query.text.trim();
    final q = normalizeSearch(rawQuery);
    final selectedScripture = scripture;
    final selectedChapter = chapter;
    final searchByNumber = byNumber;

    if (searchByNumber && selectedScripture == 'all') {
      if (!mounted) return;
      setState(() {
        results = [];
        submitted = true;
        isSearching = false;
        shown = 50;
      });
      return;
    }

    setState(() {
      submitted = true;
      isSearching = true;
      shown = 50;
    });

    if (selectedScripture != 'all' &&
        widget.app.catalog.versesFor(selectedScripture).isEmpty) {
      await widget.app.ensureScriptureLoaded(selectedScripture);
      if (!mounted || seq != _searchSeq) return;
    } else if (selectedScripture == 'all' && widget.app.catalog is LocalCatalog) {
      await (widget.app.catalog as LocalCatalog)
          .hydrateRemainingSplitScriptures();
      if (!mounted || seq != _searchSeq) return;
    }

    final candidates = widget.app.catalog.passages.where((v) {
      if (selectedScripture != 'all' && v.scriptureId != selectedScripture) {
        return false;
      }
      if (selectedChapter != null && v.chapter != selectedChapter) return false;
      return true;
    }).toList();

    final verseNum = searchByNumber ? int.tryParse(q) : null;
    if (q.isEmpty) {
      if (!mounted || seq != _searchSeq) return;
      setState(() {
        results = candidates;
        submitted = true;
        isSearching = false;
      });
      return;
    }

    if (searchByNumber) {
      final matched = (verseNum == null || verseNum < 1)
          ? <Passage>[]
          : candidates.where((v) => v.number == verseNum).toList();
      if (!mounted || seq != _searchSeq) return;
      setState(() {
        results = matched;
        submitted = true;
        isSearching = false;
      });
      return;
    }

    final scriptureIdx = <String, String>{
      for (final s in widget.app.catalog.scriptures) s.id: s.searchIndex,
    };

    List<Passage> filterLocally() => [
      for (final v in candidates)
        if (matchesSearchIndex(
          rawQuery,
          '${scriptureIdx[v.scriptureId] ?? ''} ${v.searchIndex}',
        ))
          v,
    ];

    final List<Passage> matched;
    if (kIsWeb ||
        candidates.length <= 80 ||
        Platform.environment.containsKey('FLUTTER_TEST')) {
      matched = filterLocally();
    } else {
      final records = <(int, String)>[
        for (var i = 0; i < candidates.length; i++)
          (
            i,
            '${scriptureIdx[candidates[i].scriptureId] ?? ''} ${candidates[i].searchIndex}',
          ),
      ];
      final matchingIndices = await _filterSearchRecordsAsync(rawQuery, records);
      if (!mounted || seq != _searchSeq) return;
      matched = [for (final i in matchingIndices) candidates[i]];
    }

    if (!mounted || seq != _searchSeq) return;
    setState(() {
      results = matched;
      submitted = true;
      isSearching = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    final searchLang = app.uiLanguage != AppLanguage.english
        ? app.uiLanguage
        : app.readingLanguage;
    final chapters = scripture == 'all'
        ? <ChapterInfo>[]
        : app.catalog.chaptersFor(scripture);
    final hasScriptureFilter = scripture != 'all';

    final List<String> chips;
    if (!byNumber) {
      chips = const [
        'Brahman',
        'Atman',
        'Maya',
        'Tat Tvam Asi',
        'Karma',
        'Viveka',
      ];
    } else if (!hasScriptureFilter) {
      chips = const [];
    } else {
      final totalVerses = chapter != null
          ? chapters
                .firstWhere(
                  (c) => c.number == chapter,
                  orElse: () => chapters.first,
                )
                .verses
                .length
          : app.catalog.versesFor(scripture).length;
      const candidates = [1, 2, 5, 10, 20, 50, 100];
      final valid = candidates
          .where((n) => n <= totalVerses)
          .map((n) => '$n')
          .toList();
      chips = valid.isNotEmpty
          ? valid
          : [for (int i = 1; i <= math.min(totalVerses, 3); i++) '$i'];
    }

    return Scaffold(
      appBar: PageHeader(title: 'अन्वेषणम्', onBack: app.back),
      body: ContentList(
        children: [
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: scripture,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: context.tr('Scripture'),
                  ),
                  items: [
                    DropdownMenuItem(
                      value: 'all',
                      child: AtmaText(
                        searchLang == AppLanguage.english
                            ? 'All Scriptures'
                            : UiCopy.translate('All Scriptures', searchLang),
                        translate: false,
                      ),
                    ),
                    for (final s in app.catalog.scriptures)
                      DropdownMenuItem(
                        value: s.id,
                        child: AtmaText(
                          s.titleFor(searchLang),
                          translate: false,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (v) => setState(() {
                    scripture = v!;
                    chapter = null;
                    if (scripture == 'all' && byNumber) {
                      query.clear();
                      results = [];
                      submitted = false;
                    }
                  }),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int?>(
                  key: ValueKey('$scripture:${searchLang.code}'),
                  initialValue: chapter,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: context.tr('Chapter')),
                  items: [
                    DropdownMenuItem<int?>(
                      value: null,
                      child: AtmaText(
                        searchLang == AppLanguage.english
                            ? 'All Chapters'
                            : UiCopy.translate('All Chapters', searchLang),
                        translate: false,
                      ),
                    ),
                    for (final c in chapters)
                      DropdownMenuItem<int?>(
                        value: c.number,
                        child: AtmaText(
                          searchLang == AppLanguage.english
                              ? '${c.number} · ${c.title.isEmpty ? 'Chapter ${c.number}' : c.title}'
                              : '${c.number} · ${c.titleFor(searchLang)}',
                          translate: false,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: scripture == 'all'
                      ? null
                      : (v) => setState(() => chapter = v),
                ),
                const SizedBox(height: 17),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(
                      value: false,
                      label: AtmaText('Keywords'),
                      icon: Icon(Icons.search_rounded, size: 17),
                    ),
                    ButtonSegment(
                      value: true,
                      label: AtmaText('Verse #'),
                      icon: Icon(Icons.tag_rounded, size: 17),
                    ),
                  ],
                  selected: {byNumber},
                  showSelectedIcon: false,
                  onSelectionChanged: (v) => setState(() {
                    byNumber = v.first;
                    if (byNumber && int.tryParse(query.text) == null) {
                      query.clear();
                    }
                  }),
                ),
                if (byNumber && !hasScriptureFilter) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary
                          .withAlpha(20),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: Theme.of(context).colorScheme.primary
                            .withAlpha(50),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          size: 18,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: AtmaText(
                            context.tr(
                              'Select a scripture filter above first to search by verse number.',
                            ),
                            style: TextStyle(
                              fontSize: 12,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 15),
                TextField(
                  controller: query,
                  enabled: !byNumber || hasScriptureFilter,
                  keyboardType: byNumber
                      ? TextInputType.number
                      : TextInputType.text,
                  inputFormatters: byNumber
                      ? [
                          FilteringTextInputFormatter.allow(
                            RegExp(r'[0-9०-९]'),
                          ),
                          FilteringTextInputFormatter.deny(RegExp(r'^[0०]+')),
                        ]
                      : null,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) {
                    if (byNumber && !hasScriptureFilter) return;
                    _startSearch();
                  },
                  decoration: InputDecoration(
                    hintText: context.tr(
                      byNumber
                          ? (hasScriptureFilter
                                ? (chapter != null
                                      ? 'Enter verse number in Chapter $chapter (e.g. 1)'
                                      : 'Enter verse number (e.g. 1)')
                                : 'Select a scripture filter above first')
                          : 'Search a word or concept',
                    ),
                    prefixIcon: Icon(
                      byNumber ? Icons.tag_rounded : Icons.search_rounded,
                    ),
                    suffixIcon: IconButton(
                      tooltip: context.tr('Clear query'),
                      onPressed: () => query.clear(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ),
                ),
                if (chips.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 7,
                    runSpacing: 5,
                    children: [
                      for (final q in chips)
                        ActionChip(
                          label: AtmaText(q),
                          onPressed: () {
                            query.text = q;
                            _startSearch();
                          },
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 15),
                SizedBox(
                  width: double.infinity,
                  child: AtmaFilledButton.icon(
                    onPressed: (byNumber && !hasScriptureFilter)
                        ? null
                        : () {
                            FocusScope.of(context).unfocus();
                            _startSearch();
                          },
                    icon: const Icon(Icons.search_rounded),
                    label: const AtmaText('Search · अन्वेषणम्'),
                  ),
                ),
              ],
            ),
          ),
          if (!submitted)
            if (byNumber && !hasScriptureFilter)
              const EmptyState(
                icon: Icons.filter_alt_outlined,
                title: 'Select a Scripture Filter',
                message: 'Choose a scripture filter above first to search by verse number.',
              )
            else
              const EmptyState(
                icon: Icons.manage_search_rounded,
                title: 'Begin an inquiry',
                message: 'Choose a scripture, chapter, keyword or verse number, then tap Search.',
              )
          else if (isSearching)
            const AtmaListSkeleton(
              itemCount: 4,
              padding: EdgeInsets.symmetric(vertical: 8),
            )
          else if (results.isEmpty)
            if (byNumber && !hasScriptureFilter)
              const EmptyState(
                icon: Icons.filter_alt_outlined,
                title: 'Select a Scripture Filter',
                message: 'Choose a scripture filter above first to search by verse number.',
              )
            else
              const EmptyState(
                icon: Icons.search_off_rounded,
                title: 'No Verses Found',
                message:
                    'Try adjusting your scripture, chapter or search term.',
              )
          else ...[
            SectionLabel('Results · ${results.length} verses'),
            for (final verse in results.take(shown))
              PassageTile(passage: verse, app: app),
            if (shown < results.length)
              OutlinedButton(
                onPressed: () => setState(() => shown += 50),
                child: AtmaText(
                  'Show more · ${results.length - shown} remaining',
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// Minimal, elegant screen for Vedantic Concepts & Classical Metaphors (Nyayas)
class ConceptsScreen extends StatefulWidget {
  const ConceptsScreen({super.key, required this.app, this.conceptId});
  final AppController app;
  final String? conceptId;

  @override
  State<ConceptsScreen> createState() => _ConceptsScreenState();
}

class _ConceptsScreenState extends State<ConceptsScreen> {
  AppController get app => widget.app;

  String? _selectedConceptId;
  ConceptCategory? _selectedCategory;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  // Acharya AI Dissection State
  bool _isDissecting = false;
  int _dissectionRetryAttempt = 0;
  int _dissectionMaxRetries = 3;
  String? _dissectionResult;
  String? _currentDissectionQuestion;
  String? _dissectionError;
  int _dissectionSeq = 0;
  int? _activeDissectionId;

  void _cancelDissection() {
    if (!_isDissecting) return;
    setState(() {
      _activeDissectionId = null;
      _isDissecting = false;
    });
  }

  @override
  void initState() {
    super.initState();
    _selectedConceptId = widget.conceptId;
    _searchController.addListener(() {
      if (mounted) {
        setState(() {
          _searchQuery = _searchController.text.trim().toLowerCase();
        });
      }
    });
  }

  @override
  void didUpdateWidget(covariant ConceptsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.conceptId != oldWidget.conceptId) {
      setState(() {
        _selectedConceptId = widget.conceptId;
        _dissectionResult = null;
        _dissectionError = null;
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  VedanticConcept? get _activeConcept {
    if (_selectedConceptId == null) return null;
    return VedanticConceptsData.findById(_selectedConceptId!) ??
        VedanticConceptsData.all.first;
  }

  List<VedanticConcept> get _filteredConcepts {
    return VedanticConceptsData.all.where((c) {
      if (_selectedCategory != null && c.category != _selectedCategory) {
        return false;
      }
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery;
        return c.standardTitle.toLowerCase().contains(q) ||
            c.englishMeaning.toLowerCase().contains(q) ||
            c.principle.toLowerCase().contains(q) ||
            c.metaphor.toLowerCase().contains(q);
      }
      return true;
    }).toList();
  }

  Future<void> _dissectWithAcharya(
    VedanticConcept concept,
    String question,
  ) async {
    if (_isDissecting) return;

    if (app.aiAccessMode == AiAccessMode.diptiCredits) {
      if (!app.auth.isAuthenticated) {
        _showRequireLoginDialog();
        return;
      }
      if (!app.dipti.hasEnough(DiptiAction.conceptDissection)) {
        _showInsufficientDipaDialog(DiptiAction.conceptDissection);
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
      if (mounted) {
        showMessage(
          context,
          'Set up AI in Settings first to dissect with Acharya.',
        );
      }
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
        if (mounted) return _dissectWithAcharya(concept, question);
      }
      return;
    }

    final thisId = ++_dissectionSeq;
    _activeDissectionId = thisId;
    setState(() {
      _isDissecting = true;
      _dissectionRetryAttempt = 0;
      _dissectionError = null;
      _dissectionResult = null;
      _currentDissectionQuestion = question;
    });

    try {
      final language = app.uiLanguage.name;
      final instruction =
          '''
You are AI Acharya, a compassionate, intellectually rigorous teacher of Advaita Vedanta.
Dissect this Vedantic concept and dissolve the seeker's confusion with razor-sharp analytical clarity.

Concept: ${concept.standardTitle} (${concept.sanskritTitle})
Principle: "${concept.principle}"
Metaphor: ${concept.metaphor}
Seeker's Doubt: "$question"

Provide a concise, direct response in 2 short, powerful paragraphs:
Paragraph 1: Dissect the cognitive error in the seeker's doubt using classical Advaitic logic (Yukti).
Paragraph 2: Provide an immediate, direct pointer for the seeker to verify the truth right now in their conscious presence.

Answer in $language. Keep it lucid, elegant, and directly to the point. Start directly with the analysis—never include greetings, welcome messages, or self-introductions (no 'Hari Om', 'Namaskaram', or 'Welcome from Acharya-AI'). No fluff, no tables.
''';

      final result = await app.generateAcharyaResponse(
        instruction: instruction,
        messages: [
          {'role': 'user', 'content': 'Dissect this confusion: "$question"'},
        ],
        onRetry: (attempt, maxRetries) {
          if (!mounted || _activeDissectionId != thisId) return;
          setState(() {
            _dissectionRetryAttempt = attempt;
            _dissectionMaxRetries = maxRetries;
          });
        },
      );

      if (!mounted || _activeDissectionId != thisId) return;

      if (app.aiAccessMode == AiAccessMode.diptiCredits &&
          app.dipti.hasEnough(DiptiAction.conceptDissection)) {
        app.dipti.consume(
          DiptiAction.conceptDissection,
          note: 'Dissect: ${concept.standardTitle}',
        );
      }

      if (mounted) {
        setState(() {
          _activeDissectionId = null;
          _isDissecting = false;
          _dissectionResult = result;
        });
      }
    } catch (e) {
      if (mounted && _activeDissectionId == thisId) {
        if (e is AcharyaException && e.isOffline) {
          app.connectivity.setOffline();
        }
        setState(() {
          _activeDissectionId = null;
          _isDissecting = false;
          _dissectionError = e is AcharyaException ? e.message : e.toString();
        });
        if (e is AcharyaException && (e.isOffline || e.isTimeout)) {
          final retry = await showAiRequestFailureDialog(context, kind: e.kind);
          if (retry && mounted) return _dissectWithAcharya(concept, question);
        }
      }
    }
  }

  void _showRequireLoginDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: AtmaText(
          'Sign In Required',
          style: TextStyle(
            color: Theme.of(ctx).brightness == Brightness.dark
                ? Colors.white
                : Colors.black,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: const AtmaText('Please sign in to converse with Acharya AI.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const AtmaText('Cancel'),
          ),
          AtmaFilledButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              app.go(Destination.profile);
            },
            child: const AtmaText('Sign In'),
          ),
        ],
      ),
    );
  }

  void _showInsufficientDipaDialog(DiptiAction action) {
    showInsufficientDipaDialog(context: context, app: app, action: action);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([app, app.auth, app.connectivity]),
      builder: (context, _) {
        if (app.isLimitedAccessMode) {
          return FeatureUnavailableScaffold(
            app: app,
            feature: RestrictedFeature.concepts,
            onBack: app.back,
          );
        }
        final activeConcept = _activeConcept;

        if (activeConcept != null) {
          final isDark = Theme.of(context).brightness == Brightness.dark;
          final canvasColor = isDark
              ? AtmaColors.canvasDark
              : AtmaColors.canvasLight;
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle.light.copyWith(
              statusBarColor: Colors.transparent,
              systemNavigationBarColor: canvasColor,
              systemNavigationBarIconBrightness: isDark
                  ? Brightness.light
                  : Brightness.dark,
            ),
            child: Scaffold(
              backgroundColor: canvasColor,
              body: _buildDetailView(context, activeConcept),
            ),
          );
        }

        return Scaffold(
          appBar: PageHeader(
            title: app.uiLanguage == AppLanguage.english
                ? 'Vedānta Concepts & Nyāyas'
                : 'वेदान्त सिद्धान्ताः दृष्टान्ताश्च',
            onBack: app.back,
            actions: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: DipaBalancePill(
                  app: app,
                  compact: true,
                  onTap: app.openDipaHub,
                ),
              ),
              IconButton(
                tooltip: context.tr('Search'),
                onPressed: () => app.go(Destination.search),
                icon: const Icon(Icons.search_rounded),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: _buildGalleryView(context),
        );
      },
    );
  }

  /// --------------------------------------------------------------------------
  /// 1. MINIMAL GALLERY OVERVIEW
  /// --------------------------------------------------------------------------
  Widget _buildGalleryView(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final concepts = _filteredConcepts;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 110),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Elegant, minimal header without cluttered boxes
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Vedānta Concepts & Nyāyas',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.4,
                    color: isDark
                        ? const Color(0xFFFAF5EE)
                        : const Color(0xFF1E1008),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Universal laws and classical analogies that unveil the non-dual Self.',
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.45,
                    color: isDark ? Colors.white70 : const Color(0xFF555555),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Search Input Bar (Translucent surface, no box border)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: isDark
                  ? AtmaColors.surfaceDark.withValues(alpha: 0.78)
                  : Colors.white.withValues(alpha: 0.84),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
                  blurRadius: 12,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: TextField(
              controller: _searchController,
              style: TextStyle(
                fontSize: 15,
                color: isDark ? Colors.white : Colors.black87,
              ),
              decoration: InputDecoration(
                hintText: 'Search concepts, metaphors, or terms...',
                hintStyle: TextStyle(
                  fontSize: 14.5,
                  color: isDark ? Colors.white38 : Colors.black38,
                ),
                prefixIcon: Icon(
                  Icons.search_rounded,
                  size: 20,
                  color: AtmaColors.accent(context),
                ),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Category Chips in App's Orange / Ivory palette
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildCategoryPill(
                  label: app.uiLanguage == AppLanguage.english
                      ? 'All Concepts'
                      : 'सर्वे सिद्धान्ताः',
                  isSelected: _selectedCategory == null,
                  onTap: () => setState(() => _selectedCategory = null),
                ),
                for (final cat in ConceptCategory.values) ...[
                  const SizedBox(width: 8),
                  _buildCategoryPill(
                    label: cat.labelFor(app.uiLanguage == AppLanguage.english),
                    isSelected: _selectedCategory == cat,
                    onTap: () => setState(() => _selectedCategory = cat),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Concepts List
          for (final concept in concepts) ...[
            _buildConceptCard(context, concept),
            const SizedBox(height: 14),
          ],
        ],
      ),
    );
  }

  Widget _buildCategoryPill({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
        decoration: BoxDecoration(
          gradient: isSelected ? AtmaColors.actionFill(context) : null,
          color: isSelected
              ? null
              : (isDark
                    ? AtmaColors.surfaceDark.withValues(alpha: 0.74)
                    : Colors.white.withValues(alpha: 0.82)),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
            color: isSelected
                ? AtmaColors.onAction
                : (isDark ? Colors.white : const Color(0xFF1E120C)),
          ),
        ),
      ),
    );
  }

  Widget _buildConceptCard(BuildContext context, VedanticConcept concept) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: isDark ? const Color(0xFF1E1511) : Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: () {
          app.go(Destination.concept, id: concept.id);
        },
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Clean square concept illustration from assets/concepts
              VedanticConceptArt(
                conceptId: concept.id,
                width: 58,
                height: 58,
                borderRadius: 14,
              ),
              const SizedBox(width: 14),
              // Text details: Title and 1-line short description based on language setting
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      app.uiLanguage == AppLanguage.english
                          ? concept.standardTitle
                          : concept.sanskritTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                        color: isDark
                            ? const Color(0xFFFAF5EE)
                            : const Color(0xFF1E1008),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      concept.englishMeaning,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AtmaColors.muted(context),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 14,
                color: AtmaColors.muted(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// --------------------------------------------------------------------------
  /// 2. CLEAN & ELEGANT SACRED DETAIL VIEW
  /// --------------------------------------------------------------------------
  Widget _buildDetailView(BuildContext context, VedanticConcept concept) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final headingColor = isDark
        ? const Color(0xFFFAF5EE)
        : const Color(0xFF1E1008);
    final bodyColor = isDark
        ? const Color(0xFFE4DAD0)
        : const Color(0xFF2D241E);
    final mutedColor = isDark
        ? const Color(0xFFAC9C8F)
        : const Color(0xFF6B5E54);

    final canvasColor = isDark ? AtmaColors.canvasDark : AtmaColors.canvasLight;

    return MediaQuery.removePadding(
      context: context,
      removeTop: true,
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 110),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top Immersive Hero Art Header (matching scripture page style)
            LayoutBuilder(
              builder: (context, constraints) {
                final artworkHeight = (constraints.maxWidth * 0.90).clamp(
                  300.0,
                  420.0,
                );
                return Stack(
                  children: [
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      height: artworkHeight,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          VedanticConceptArt(
                            conceptId: concept.id,
                            width: constraints.maxWidth,
                            height: artworkHeight,
                            borderRadius: 0,
                          ),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.black.withValues(alpha: 0.15),
                                  canvasColor.withValues(alpha: 0.0),
                                  canvasColor.withValues(alpha: 0.5),
                                  canvasColor,
                                ],
                                stops: const [0.0, 0.4, 0.75, 1.0],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(height: artworkHeight - 50),
                          Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 4.5,
                              ),
                              decoration: BoxDecoration(
                                color: AtmaColors.accent(context)
                                    .withValues(alpha: isDark ? 0.22 : 0.12),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                concept.category
                                    .labelFor(
                                      app.uiLanguage == AppLanguage.english,
                                    )
                                    .toUpperCase(),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.8,
                                  color: AtmaColors.accent(context),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            app.uiLanguage == AppLanguage.english
                                ? concept.standardTitle
                                : concept.sanskritTitle,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 27,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.4,
                              color: headingColor,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            concept.englishMeaning,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 15,
                              fontStyle: FontStyle.italic,
                              color: mutedColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 20),

            // Content body container without harsh borders
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. The Principle (तत्त्व-सिद्धान्त) - Orange Accent Border Card
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF201611)
                          : const Color(0xFFFFFBF7),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: isDark ? 0.3 : 0.04,
                          ),
                          blurRadius: 14,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: AtmaColors.accent(context)
                                    .withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                Icons.balance_rounded,
                                size: 16,
                                color: AtmaColors.accent(context),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'METAPHYSICAL LAW',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.8,
                                      color: AtmaColors.accent(context)
                                          .withValues(alpha: 0.9),
                                    ),
                                  ),
                                  Text(
                                    'The Principle (तत्त्व-सिद्धान्त)',
                                    style: TextStyle(
                                      fontSize: 16.5,
                                      fontWeight: FontWeight.w800,
                                      color: headingColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          concept.principle,
                          style: TextStyle(
                            fontSize: 15.5,
                            height: 1.6,
                            color: bodyColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 2. Classical Metaphor (दृष्टान्त न्याय) - Warm Parchment Card
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF1E1510)
                          : const Color(0xFFFAF5ED),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: isDark ? 0.3 : 0.04,
                          ),
                          blurRadius: 14,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: const Color(0xFFC77726)
                                    .withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.auto_stories_rounded,
                                size: 16,
                                color: Color(0xFFC77726),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'CLASSICAL ANALOGY',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.8,
                                      color: Color(0xFFC77726),
                                    ),
                                  ),
                                  Text(
                                    'Classical Metaphor (दृष्टान्त न्याय)',
                                    style: TextStyle(
                                      fontSize: 16.5,
                                      fontWeight: FontWeight.w800,
                                      color: headingColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          concept.metaphor,
                          style: TextStyle(
                            fontSize: 15.5,
                            height: 1.6,
                            color: bodyColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 3. Direct Self-Verification (स्वानुभव परीक्षा) - Contemplative Sage Tint Card
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF192019)
                          : const Color(0xFFF4F7F2),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: isDark ? 0.3 : 0.04,
                          ),
                          blurRadius: 14,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: const Color(0xFF2E7D32)
                                    .withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.self_improvement_rounded,
                                size: 17,
                                color: Color(0xFF2E7D32),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'DIRECT EXPERIENCE',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.8,
                                      color: Color(0xFF2E7D32),
                                    ),
                                  ),
                                  Text(
                                    'Test on Yourself (स्वानुभव परीक्षा)',
                                    style: TextStyle(
                                      fontSize: 16.5,
                                      fontWeight: FontWeight.w800,
                                      color: headingColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          concept.selfVerification,
                          style: TextStyle(
                            fontSize: 15.5,
                            height: 1.6,
                            color: bodyColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // 4. Dissect with Acharya AI (Elevated sacred card with upfront Dipa cost)
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E1511) : Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: isDark ? 0.35 : 0.05,
                          ),
                          blurRadius: 16,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: AtmaColors.accent(context)
                                    .withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                Icons.psychology_rounded,
                                size: 20,
                                color: AtmaColors.accent(context),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Dissect with Acharya AI',
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                      color: headingColor,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Philosophical analysis & doubt resolution',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: mutedColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            DipaCostBadge(
                              cost: DiptiAction.conceptDissection.cost,
                              label:
                                  '${DiptiAction.conceptDissection.cost} Dīpas',
                              iconFirst: true,
                              size: 12,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Select a common confusion to intellectually dissect it with Acharya AI:',
                          style: TextStyle(fontSize: 13.5, color: mutedColor),
                        ),
                        const SizedBox(height: 12),

                        // Doubt Question Cards
                        for (final q in concept.confusions) ...[
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Material(
                              color: isDark
                                  ? const Color(0xFF2C1A12)
                                  : const Color(0xFFFFF3E8),
                              borderRadius: BorderRadius.circular(14),
                              child: InkWell(
                                onTap: _isDissecting
                                    ? null
                                    : () => _dissectWithAcharya(concept, q),
                                borderRadius: BorderRadius.circular(14),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.help_outline_rounded,
                                        size: 16,
                                        color: AtmaColors.accent(context),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          q,
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: headingColor,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Icon(
                                        Icons.arrow_forward_ios_rounded,
                                        size: 12,
                                        color: AtmaColors.accent(context),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],

                        // Dissection Thinking / Loading State
                        if (_isDissecting) ...[
                          const SizedBox(height: 14),
                          AcharyaContemplationCard(
                            mode: AcharyaContemplationMode.conceptDissection,
                            language: app.uiLanguage,
                            retryAttempt: _dissectionRetryAttempt,
                            maxRetries: _dissectionMaxRetries,
                            onCancel: _cancelDissection,
                            margin: EdgeInsets.zero,
                          ),
                        ],

                        // Dissection Error View
                        if (_dissectionError != null) ...[
                          const SizedBox(height: 12),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.red.withValues(
                                alpha: isDark ? 0.15 : 0.08,
                              ),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Colors.red.withValues(alpha: 0.3),
                                width: 0.8,
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.error_outline_rounded,
                                  size: 18,
                                  color: Colors.red,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _dissectionError!,
                                    style: TextStyle(
                                      fontSize: 13,
                                      height: 1.4,
                                      color: isDark
                                          ? const Color(0xFFFFB4AB)
                                          : Colors.red.shade900,
                                    ),
                                  ),
                                ),
                                if (_currentDissectionQuestion != null) ...[
                                  TextButton(
                                    onPressed: () => _dissectWithAcharya(
                                      concept,
                                      _currentDissectionQuestion!,
                                    ),
                                    style: TextButton.styleFrom(
                                      visualDensity: VisualDensity.compact,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                      ),
                                    ),
                                    child: const Text(
                                      'Retry',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],

                        // Dissection Result Card
                        if (_dissectionResult != null) ...[
                          const Divider(height: 28),
                          if (_currentDissectionQuestion != null) ...[
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.lightbulb_outline_rounded,
                                  size: 16,
                                  color: AtmaColors.accent(context),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _currentDissectionQuestion!,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: AtmaColors.accent(context),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                          ],
                          Text(
                            _dissectionResult!,
                            style: TextStyle(
                              fontSize: 15,
                              height: 1.6,
                              color: bodyColor,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              IconButton(
                                tooltip: 'Listen',
                                onPressed: () => app.speechService.speakProse(
                                  text: _dissectionResult!,
                                ),
                                icon: Icon(
                                  Icons.volume_up_rounded,
                                  color: AtmaColors.accent(context),
                                ),
                              ),
                              IconButton(
                                tooltip: 'Copy',
                                onPressed: () {
                                  Clipboard.setData(
                                    ClipboardData(text: _dissectionResult!),
                                  );
                                  showMessage(
                                    context,
                                    'Dissection copied to clipboard',
                                    translate: false,
                                  );
                                },
                                icon: const Icon(Icons.copy_rounded, size: 18),
                              ),
                              const Spacer(),
                              TextButton.icon(
                                onPressed: () => app.go(Destination.acharya),
                                icon: const Icon(
                                  Icons.forum_outlined,
                                  size: 16,
                                ),
                                label: const Text('Continue in Satsang'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          // Dedicated Offering Status at the bottom of completed AI response
                          Align(
                            alignment: Alignment.centerLeft,
                            child: DipaOfferingStatusBadge(
                              app: app,
                              dipaOffered: DiptiAction.conceptDissection.cost,
                              isCustomApiKey:
                                  app.aiAccessMode != AiAccessMode.diptiCredits,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // 5. Canonical Scripture Verses
                  _buildRelatedVersesSection(context, concept),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRelatedVersesSection(
    BuildContext context,
    VedanticConcept concept,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final headingColor = isDark
        ? const Color(0xFFFAF5EE)
        : const Color(0xFF1E1008);
    final mutedColor = isDark
        ? const Color(0xFFAC9C8F)
        : const Color(0xFF6B5E54);

    final relatedVerses = <Passage>[];
    for (final id in concept.relatedVerseIds) {
      final p = app.catalog.findPassage(id);
      if (p != null) relatedVerses.add(p);
    }

    if (relatedVerses.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 3.5,
              height: 18,
              decoration: BoxDecoration(
                color: AtmaColors.accent(context),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'Scripture Reference (प्रमाणम्)',
              style: TextStyle(
                fontSize: 17.5,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.2,
                color: headingColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Canonical passages establishing this non-dual principle.',
          style: TextStyle(fontSize: 13, color: mutedColor),
        ),
        const SizedBox(height: 12),
        for (final verse in relatedVerses) ...[
          PassageTile(passage: verse, app: app),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}
