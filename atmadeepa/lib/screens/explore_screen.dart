import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../ui_components.dart';
import '../services/sadhana_practices_data.dart';
import '../widgets/access_notice.dart';
import 'inner_state_guidance_screen.dart';

typedef _Copy = (String, String, String);
String _text(BuildContext context, _Copy text) => switch (context.appLanguage) {
  AppLanguage.english => text.$1,
  AppLanguage.hindi => text.$2,
  AppLanguage.nepali => text.$3,
};

class _Feature {
  const _Feature(
    this.id,
    this.title,
    this.detail,
    this.icon,
    this.destination, {
    this.gate,
    this.section,
  });
  final String id;
  final _Copy title, detail;
  final IconData icon;
  final Destination? destination;
  final RestrictedFeature? gate;
  final String? section;
}

const _groups = <(_Copy, AtmaTone, List<_Feature>)>[
  (
    ('Read & understand', 'पठन और अध्ययन', 'पठन र अध्ययन'),
    AtmaTone.scripture,
    [
      _Feature(
        'library',
        ('Scripture library', 'शास्त्र संग्रह', 'शास्त्र सङ्ग्रह'),
        (
          'Explore Vedānta texts',
          'वेदान्त के ग्रन्थ खोजें',
          'वेदान्तका ग्रन्थहरू खोज्नुहोस्',
        ),
        Icons.auto_stories_outlined,
        Destination.darshanam,
      ),
      _Feature(
        'reader',
        ('Reader', 'ग्रन्थ-पठनम्', 'ग्रन्थ-पठनम्'),
        (
          'Return to your reading',
          'अपना पठन जारी रखें',
          'आफ्नो पठन जारी राख्नुहोस्',
        ),
        Icons.menu_book_outlined,
        Destination.reader,
      ),
      _Feature(
        'grantha-vaani',
        ('Grantha Vaani', 'ग्रन्थ-वाणी', 'ग्रन्थ-वाणी'),
        (
          'Continuously listen to scripture chants',
          'शास्त्रों के श्लोकों का निरन्तर श्रवण करें',
          'शास्त्रका श्लोकहरूको निरन्तर श्रवण गर्नुहोस्',
        ),
        Icons.headphones_rounded,
        Destination.granthaVaani,
      ),
      _Feature(
        'search',
        ('Search scriptures', 'शास्त्र खोजें', 'शास्त्र खोज्नुहोस्'),
        (
          'Find a verse or passage',
          'श्लोक या अंश खोजें',
          'श्लोक वा अंश खोज्नुहोस्',
        ),
        Icons.search_rounded,
        Destination.search,
      ),
      _Feature(
        'vocabulary',
        ('Vocabulary', 'शब्दावली', 'शब्दावली'),
        (
          'Understand Sanskrit terms',
          'संस्कृत शब्दों के अर्थ जानें',
          'संस्कृत शब्दका अर्थ बुझ्नुहोस्',
        ),
        Icons.translate_rounded,
        Destination.dictionary,
      ),
      _Feature(
        'concepts',
        (
          'Concepts & analogies',
          'सिद्धान्त और दृष्टान्त',
          'सिद्धान्त र दृष्टान्त',
        ),
        (
          'Bring Vedānta into focus',
          'वेदान्त की समझ गहरी करें',
          'वेदान्तको बुझाइ गहिरो बनाउनुहोस्',
        ),
        Icons.lightbulb_outline_rounded,
        Destination.concepts,
        gate: RestrictedFeature.concepts,
      ),
    ],
  ),
  (
    ('Practise & reflect', 'साधना और मनन', 'साधना र मनन'),
    AtmaTone.contemplation,
    [
      _Feature(
        'sadhana',
        ('Daily Sadhana', 'दैनिक साधना', 'दैनिक साधना'),
        (
          'Guided practice and meditation',
          'मार्गदर्शित अभ्यास और ध्यान',
          'निर्देशित अभ्यास र ध्यान',
        ),
        Icons.self_improvement_outlined,
        Destination.sadhana,
        gate: RestrictedFeature.sadhana,
      ),
      _Feature(
        'inner-state',
        ('Inner-state guidance', 'मनःस्थिति मार्गदर्शन', 'मनस्थिति मार्गदर्शन'),
        (
          'Make space for what you feel',
          'अपने भावों को समझें',
          'आफ्ना भावनाहरू बुझ्नुहोस्',
        ),
        Icons.spa_outlined,
        null,
        gate: RestrictedFeature.innerState,
      ),
      _Feature(
        'quiz',
        ('Daily quiz', 'दैनिक प्रश्नोत्तरी', 'दैनिक प्रश्नोत्तरी'),
        (
          'Test and deepen your understanding',
          'अपनी समझ परखें और बढ़ाएँ',
          'आफ्नो बुझाइ जाँच्नुहोस् र बढाउनुहोस्',
        ),
        Icons.quiz_outlined,
        Destination.dailyQuiz,
        gate: RestrictedFeature.dailyQuiz,
      ),
      _Feature(
        'sankalpa',
        ('Sankalpa', 'सङ्कल्प', 'सङ्कल्प'),
        (
          'Build a steady practice',
          'नियमित अभ्यास का संकल्प लें',
          'नियमित अभ्यासको सङ्कल्प लिनुहोस्',
        ),
        Icons.flag_outlined,
        Destination.sankalpa,
        gate: RestrictedFeature.sankalpa,
      ),
      _Feature(
        'calendar',
        (
          'Atmadeepa Calendar',
          'आत्मदीप पंचांग',
          'आत्मदीप पात्रो',
        ),
        (
          'BS, AD, Nepal Sambat, tithi & scripture occasions',
          'वि.सं., ई.सं., नेपाल संवत्, तिथि व शास्त्र अवसर',
          'वि.सं., ई.सं., नेपाल संवत्, तिथि र शास्त्र पर्वहरू',
        ),
        Icons.calendar_month_outlined,
        Destination.calendar,
      ),
    ],
  ),
  (
    ('Ask & connect', 'संवाद और सत्संग', 'संवाद र सत्सङ्ग'),
    AtmaTone.meaning,
    [
      _Feature(
        'acharya',
        ('AI Acharya', 'AI आचार्य', 'AI आचार्य'),
        (
          'Explore your questions',
          'अपने प्रश्नों पर संवाद करें',
          'आफ्ना प्रश्नमा संवाद गर्नुहोस्',
        ),
        Icons.forum_outlined,
        Destination.acharya,
        gate: RestrictedFeature.acharya,
      ),
      _Feature(
        'sangha',
        ('Sangha', 'Sangha', 'Sangha'),
        (
          'Circles, conversations and shared study',
          'समूह, संवाद और सामूहिक अध्ययन',
          'समूह, संवाद र सामूहिक अध्ययन',
        ),
        Icons.groups_outlined,
        Destination.sangha,
        gate: RestrictedFeature.sangha,
      ),
      _Feature(
        'experiences',
        ('Practice experiences', 'साधना के अनुभव', 'साधनाका अनुभव'),
        (
          'Reflections on today’s practice',
          'आज की साधना के अनुभव',
          'आजको साधनाका अनुभव',
        ),
        Icons.chat_bubble_outline_rounded,
        Destination.sadhanaExperiences,
        gate: RestrictedFeature.sadhana,
      ),
    ],
  ),
  (
    ('Your journey', 'आपकी यात्रा', 'तपाईंको यात्रा'),
    AtmaTone.contemplation,
    [
      _Feature(
        'saved',
        (
          'Saved verses & notes',
          'संग्रहीत श्लोक और टिप्पणियाँ',
          'सङ्ग्रहित श्लोक र टिप्पणीहरू',
        ),
        (
          'Keep meaningful passages close',
          'प्रिय श्लोक फिर से पढ़ें',
          'मनपर्ने श्लोक फेरि पढ्नुहोस्',
        ),
        Icons.bookmark_border_rounded,
        Destination.saved,
        gate: RestrictedFeature.saved,
      ),
      _Feature(
        'milestones',
        (
          'Streaks & milestones',
          'निरन्तरता और उपलब्धियाँ',
          'निरन्तरता र उपलब्धिहरू',
        ),
        (
          'See your progress over time',
          'अपनी प्रगति देखें',
          'आफ्नो प्रगति हेर्नुहोस्',
        ),
        Icons.local_fire_department_outlined,
        Destination.streak,
        gate: RestrictedFeature.milestones,
      ),
      _Feature(
        'dipa',
        (
          'Dipa offerings & rewards',
          'दीप अर्पण और पुरस्कार',
          'दीप अर्पण र पुरस्कार',
        ),
        (
          'Your balance, offerings and rewards',
          'आपके दीप, अर्पण और पुरस्कार',
          'तपाईंका दीप, अर्पण र पुरस्कार',
        ),
        Icons.wb_twilight_outlined,
        Destination.dipaHub,
        gate: RestrictedFeature.dipa,
      ),
      _Feature(
        'profile',
        ('Profile', 'परिचय', 'परिचय'),
        (
          'Your account and personal journey',
          'आपका खाता और व्यक्तिगत यात्रा',
          'तपाईंको खाता र व्यक्तिगत यात्रा',
        ),
        Icons.person_outline_rounded,
        Destination.profile,
      ),
      _Feature(
        'notifications',
        (
          'Notifications & reminders',
          'सूचनाएँ और अनुस्मारक',
          'सूचना र सम्झनाहरू',
        ),
        (
          'Choose when to pause and practise',
          'अभ्यास के लिए समय चुनें',
          'अभ्यास गर्ने समय छान्नुहोस्',
        ),
        Icons.notifications_none_rounded,
        Destination.profile,
        section: 'notifications',
      ),
      _Feature(
        'settings',
        ('Settings', 'सेटिंग्स', 'सेटिङ्स'),
        (
          'Language, appearance and reading',
          'भाषा, रूप और पठन',
          'भाषा, रूप र पठन',
        ),
        Icons.tune_rounded,
        Destination.profile,
        section: 'all_settings',
      ),
    ],
  ),
];

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key, required this.app});
  final AppController app;
  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final _search = TextEditingController();
  int? _selectedGroup;

  static const _chipLabels = <_Copy>[
    ('Read', 'पठन', 'पठन'),
    ('Practise', 'साधना', 'साधना'),
    ('Connect', 'संवाद', 'संवाद'),
    ('Journey', 'यात्रा', 'यात्रा'),
  ];

  bool _isTealTone(AtmaTone tone) => tone == AtmaTone.contemplation;

  Color _toneColor(BuildContext context, AtmaTone tone) =>
      _isTealTone(tone) ? AtmaColors.touchUp(context) : AtmaColors.accent(context);

  Color _toneTint(BuildContext context, AtmaTone tone) {
    if (_isTealTone(tone)) return AtmaColors.touchUpTint(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return dark ? AtmaColors.accentTintDark : AtmaColors.accentTintLight;
  }

  Color _toneTintText(BuildContext context, AtmaTone tone) =>
      _isTealTone(tone)
      ? AtmaColors.touchUpTintText(context)
      : AtmaColors.accent(context);

  Color _tonePillBg(AtmaTone tone) =>
      _isTealTone(tone) ? AtmaColors.tealLight : AtmaColors.primaryCta;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matches(BuildContext context, _Feature feature) {
    final query = _search.text.trim().toLowerCase();
    return '${_text(context, feature.title)} ${_text(context, feature.detail)}'
        .toLowerCase()
        .contains(query);
  }

  void _open(_Feature feature) {
    final gate = feature.gate;
    if (gate != null &&
        (widget.app.isGuest || (gate.requiresOnline && widget.app.isOffline))) {
      showFeatureUnavailableSheet(
        context: context,
        app: widget.app,
        feature: gate,
      );
    } else if (feature.id == 'inner-state') {
      Navigator.of(context).push(
        AtmaPageRoute<void>(
          builder: (_) => InnerStateGuidanceScreen(app: widget.app),
        ),
      );
    } else if (feature.id == 'reader') {
      widget.app.resumeReading();
    } else if (feature.id == 'grantha-vaani') {
      widget.app.openGranthaVaani();
    } else if (feature.id == 'experiences') {
      widget.app.go(
        Destination.sadhanaExperiences,
        id: SadhanaPracticesData.dailyPracticeFor().id,
      );
    } else {
      widget.app.go(feature.destination!, id: feature.section);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([
      widget.app,
      widget.app.auth,
      widget.app.connectivity,
    ]),
    builder: (context, _) {
      final dark = Theme.of(context).brightness == Brightness.dark;
      final accent = AtmaColors.accent(context);
      final hasQuery = _search.text.trim().isNotEmpty;
      final groups = [
        for (var i = 0; i < _groups.length; i++)
          if (hasQuery || _selectedGroup == null || _selectedGroup == i)
            (
              _groups[i].$1,
              _groups[i].$2,
              _groups[i].$3.where((f) => _matches(context, f)).toList(),
            ),
      ];
      return Scaffold(
        appBar: PageHeader(
          title: _text(context, ('Explore', 'अन्वेषणम्', 'अन्वेषणम्')),
          logo: false,
          onBack: widget.app.back,
        ),
        body: ContentList(
          pageStorageKey: const PageStorageKey('explore-directory'),
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 40),
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AtmaTokens.radiusLg),
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                decoration: BoxDecoration(
                  color: dark
                      ? AtmaColors.accentTintDark
                      : AtmaColors.accentTintLight,
                  border: Border(left: BorderSide(color: accent, width: 3.5)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.explore_outlined,
                          size: 15,
                          color: accent,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: AtmaText(
                            _text(context, ('EXPLORE', 'अन्वेषण', 'अन्वेषण')),
                            translate: false,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.9,
                              color: accent,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    AtmaText(
                      _text(context, (
                        'A path for every day',
                        'हर दिन के लिए एक मार्ग',
                        'हरेक दिनका लागि एउटा मार्ग',
                      )),
                      translate: false,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    AtmaText(
                      _text(context, (
                        'Read, reflect and grow at your own pace.',
                        'अपनी गति से पढ़ें, मनन करें और आगे बढ़ें।',
                        'आफ्नै गतिमा पढ्नुहोस्, मनन गर्नुहोस् र अघि बढ्नुहोस्।',
                      )),
                      translate: false,
                      style: TextStyle(
                        color: AtmaColors.muted(context),
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              key: const ValueKey('explore-feature-search'),
              controller: _search,
              onChanged: (value) => setState(() {
                if (value.trim().isNotEmpty) {
                  _selectedGroup = null;
                }
              }),
              decoration: InputDecoration(
                filled: true,
                fillColor: dark
                    ? AtmaColors.surfaceDark
                    : AtmaColors.surfaceLight,
                hintText: _text(context, (
                  'Find a feature',
                  'सुविधा खोजें',
                  'सुविधा खोज्नुहोस्',
                )),
                prefixIcon: Icon(Icons.search_rounded, color: accent),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: _text(context, (
                          'Clear search',
                          'खोज हटाएँ',
                          'खोज हटाउनुहोस्',
                        )),
                        onPressed: () {
                          _search.clear();
                          setState(() {});
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
              ),
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFilterChip(
                    context,
                    label: _text(context, ('All', 'सभी', 'सबै')),
                    tone: AtmaTone.scripture,
                    showDot: false,
                    selected: _selectedGroup == null && !hasQuery,
                    onTap: () => setState(() {
                      _selectedGroup = null;
                    }),
                  ),
                  for (var i = 0; i < _groups.length; i++) ...[
                    const SizedBox(width: 8),
                    _buildFilterChip(
                      context,
                      label: _text(context, _chipLabels[i]),
                      tone: _groups[i].$2,
                      showDot: true,
                      selected: _selectedGroup == i && !hasQuery,
                      onTap: () => setState(() {
                        _selectedGroup = _selectedGroup == i ? null : i;
                      }),
                    ),
                  ],
                ],
              ),
            ),
            for (final group in groups)
              if (group.$3.isNotEmpty) ...[
                _buildSectionHeader(
                  context,
                  _text(context, group.$1),
                  group.$2,
                  group.$3.length,
                ),
                GlassCard(
                  dense: true,
                  child: Column(
                    children: [
                      for (var i = 0; i < group.$3.length; i++) ...[
                        _row(context, group.$3[i], group.$2),
                        if (i < group.$3.length - 1)
                          Padding(
                            padding: const EdgeInsets.only(left: 56, right: 16),
                            child: Divider(
                              height: 1,
                              color: Theme.of(context).colorScheme.outlineVariant,
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ],
            if (groups.every((g) => g.$3.isEmpty))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Column(
                  children: [
                    Icon(
                      Icons.search_off_rounded,
                      size: 36,
                      color: accent,
                    ),
                    const SizedBox(height: 12),
                    AtmaText(
                      _text(context, (
                        'No features found',
                        'कोई सुविधा नहीं मिली',
                        'कुनै सुविधा भेटिएन',
                      )),
                      translate: false,
                    ),
                    TextButton(
                      onPressed: () {
                        _search.clear();
                        _selectedGroup = null;
                        setState(() {});
                      },
                      child: AtmaText(
                        _text(context, (
                          'Show all features',
                          'सभी सुविधाएँ देखें',
                          'सबै सुविधा हेर्नुहोस्',
                        )),
                        translate: false,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      );
    },
  );
  Widget _buildFilterChip(
    BuildContext context, {
    required String label,
    required AtmaTone tone,
    required bool showDot,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final bg = selected
        ? _tonePillBg(tone)
        : (dark ? AtmaColors.surfaceDark : AtmaColors.surfaceLight);
    final ink = selected
        ? Colors.white
        : Theme.of(context).colorScheme.onSurfaceVariant;
    final dotColor = selected ? Colors.white : _toneColor(context, tone);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showDot) ...[
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 7),
              ],
              AtmaText(
                label,
                translate: false,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(
    BuildContext context,
    String title,
    AtmaTone tone,
    int count,
  ) {
    final sectionColor = _toneColor(context, tone);
    return Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 10),
      child: Row(
        children: [
          Container(
            width: 3.5,
            height: 14,
            decoration: BoxDecoration(
              color: sectionColor,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: AtmaText(
              title,
              translate: false,
              uppercase: true,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
                color: sectionColor,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: _toneTint(context, tone),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '$count',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: _toneTintText(context, tone),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(BuildContext context, _Feature feature, AtmaTone tone) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final sectionColor = _toneColor(context, tone);
    final gated =
        feature.gate != null &&
        (widget.app.isGuest ||
            (feature.gate!.requiresOnline && widget.app.isOffline));
    return Semantics(
      button: true,
      child: InkWell(
        key: ValueKey('explore-${feature.id}'),
        onTap: () => _open(feature),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              SizedBox(
                width: 24,
                child: Center(
                  child: Icon(
                    feature.icon,
                    color: sectionColor,
                    size: AtmaTokens.iconLg,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AtmaText(
                      _text(context, feature.title),
                      translate: false,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 2),
                    AtmaText(
                      _text(context, feature.detail),
                      translate: false,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AtmaColors.muted(context),
                        height: 1.4,
                      ),
                    ),
                    if (gated)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: RestrictedBadge(
                          app: widget.app,
                          requireOnline: feature.gate!.requiresOnline,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: sectionColor.withValues(alpha: dark ? 0.65 : 0.55),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
