import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../content_catalog.dart';
import '../services/atma_calendar_repository.dart';
import '../services/atma_calendar_service.dart';
import '../ui_components.dart';

Color _calSurface(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? AtmaColors.surfaceDark
    : AtmaColors.surfaceLight;

String _calCopy(
  BuildContext context, {
  required String en,
  required String hi,
  required String ne,
}) => switch (context.appLanguage) {
  AppLanguage.english => en,
  AppLanguage.hindi => hi,
  AppLanguage.nepali => ne,
};

/// Minimal, serene AtmaDeepa Calendar supporting:
/// - Bikram Sambat (BS)
/// - Gregorian (AD)
/// - Nepal Sambat (NS — both English & Devanagari)
/// - Lunar Panchang (Tithi, Paksha, Moon Phase)
/// - Cultural & Scriptural Occasions (India & Nepal) with early reminders
///   and 1-tap recommended scripture links.
class AtmaCalendarScreen extends StatefulWidget {
  const AtmaCalendarScreen({super.key, required this.app});
  final AppController app;

  @override
  State<AtmaCalendarScreen> createState() => _AtmaCalendarScreenState();
}

class _AtmaCalendarScreenState extends State<AtmaCalendarScreen> {
  CalendarSystemView _system = CalendarSystemView.bs;
  late DateTime _selectedDate;
  late int _bsYear;
  late int _bsMonth;
  late int _adYear;
  late int _adMonth;
  late DateTime _nsAnchor;
  bool _syncing = false;

  @override
  void initState() {
    super.initState();
    final now = AtmaCalendarService.dateOnly(DateTime.now());
    _selectedDate = now;
    final snap = AtmaCalendarService.snapshotFor(now);
    _bsYear = snap.bs.year;
    _bsMonth = snap.bs.month;
    _adYear = now.year;
    _adMonth = now.month;
    _nsAnchor = now;
    _refreshFromCloud();
  }

  Future<void> _refreshFromCloud() async {
    if (_syncing) return;
    _syncing = true;
    final updated = await AtmaCalendarRepository.instance.syncFromFirestore(
      widget.app.database,
    );
    _syncing = false;
    if (updated && mounted) setState(() {});
  }

  void _jumpToToday() {
    HapticFeedback.selectionClick();
    final now = AtmaCalendarService.dateOnly(DateTime.now());
    final snap = AtmaCalendarService.snapshotFor(now);
    setState(() {
      _selectedDate = now;
      _bsYear = snap.bs.year;
      _bsMonth = snap.bs.month;
      _adYear = now.year;
      _adMonth = now.month;
      _nsAnchor = now;
    });
  }

  void _shiftMonth(int delta) {
    HapticFeedback.selectionClick();
    setState(() {
      switch (_system) {
        case CalendarSystemView.bs:
          var m = _bsMonth + delta;
          var y = _bsYear;
          if (m > 12) {
            m = 1;
            y++;
          } else if (m < 1) {
            m = 12;
            y--;
          }
          _bsYear = y.clamp(2000, 2099);
          _bsMonth = m;
          break;
        case CalendarSystemView.ad:
          final next = DateTime(_adYear, _adMonth + delta, 1);
          _adYear = next.year;
          _adMonth = next.month;
          break;
        case CalendarSystemView.ns:
          _nsAnchor = AtmaCalendarService.shiftNsMonth(_nsAnchor, delta);
          break;
      }
    });
  }

  void _selectDate(AtmaDateSnapshot snap) {
    HapticFeedback.selectionClick();
    setState(() {
      _selectedDate = snap.ad;
      _bsYear = snap.bs.year;
      _bsMonth = snap.bs.month;
      _adYear = snap.ad.year;
      _adMonth = snap.ad.month;
      _nsAnchor = snap.ad;
    });
  }

  Future<void> _openUserEventSheet({AtmaUserCalendarEvent? existing}) async {
    final saved = await showModalBottomSheet<AtmaUserCalendarEvent>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _UserEventEditorSheet(
        app: widget.app,
        initialDate: _selectedDate,
        existing: existing,
      ),
    );
    if (saved == null) return;
    await AtmaCalendarRepository.instance.saveUserEvent(
      saved,
      widget.app.database,
    );
    await widget.app.onUserCalendarEventsChanged();
    if (mounted) setState(() {});
  }

  List<AtmaDateSnapshot> _currentMonthDays() {
    return switch (_system) {
      CalendarSystemView.bs => AtmaCalendarService.daysInBsMonth(
        _bsYear,
        _bsMonth,
      ),
      CalendarSystemView.ad => AtmaCalendarService.daysInAdMonth(
        _adYear,
        _adMonth,
      ),
      CalendarSystemView.ns => AtmaCalendarService.daysInNsMonthAround(
        _nsAnchor,
      ),
    };
  }

  String _monthTitle(AppLanguage lang, List<AtmaDateSnapshot> days) {
    final isDeva = lang != AppLanguage.english;
    switch (_system) {
      case CalendarSystemView.bs:
        final m = AtmaCalendarService.bsMonthName(_bsMonth, lang);
        final y = isDeva
            ? NepaliDateService.toDevanagariDigits('$_bsYear')
            : '$_bsYear';
        return isDeva ? '$m $y वि.सं.' : '$m $y BS';
      case CalendarSystemView.ad:
        final m = AtmaCalendarService.adMonthName(_adMonth, lang);
        final y = isDeva
            ? NepaliDateService.toDevanagariDigits('$_adYear')
            : '$_adYear';
        return '$m $y';
      case CalendarSystemView.ns:
        final mid = days.isNotEmpty
            ? days[days.length ~/ 2]
            : AtmaCalendarService.snapshotFor(_nsAnchor);
        return isDeva ? mid.ns.shortDeva : mid.ns.shortEn;
    }
  }

  String _monthSubtitle(AppLanguage lang, List<AtmaDateSnapshot> days) {
    if (days.isEmpty) return '';
    final first = days.first;
    final last = days.last;
    final isDeva = lang != AppLanguage.english;
    String fmtYr(int y) =>
        isDeva ? NepaliDateService.toDevanagariDigits('$y') : '$y';

    switch (_system) {
      case CalendarSystemView.bs:
        final adStart = AtmaCalendarService.adMonthName(first.ad.month, lang);
        final adEnd = AtmaCalendarService.adMonthName(last.ad.month, lang);
        final adSpan = adStart == adEnd
            ? '$adStart ${fmtYr(first.ad.year)}'
            : '$adStart – $adEnd ${fmtYr(last.ad.year)}';
        final nsPart = isDeva ? first.ns.shortDeva : first.ns.shortEn;
        return '$adSpan  ·  $nsPart';
      case CalendarSystemView.ad:
        final bsStart = AtmaCalendarService.bsMonthName(first.bs.month, lang);
        final bsEnd = AtmaCalendarService.bsMonthName(last.bs.month, lang);
        final bsSpan = bsStart == bsEnd
            ? '$bsStart ${fmtYr(first.bs.year)}'
            : '$bsStart – $bsEnd ${fmtYr(last.bs.year)}';
        final nsPart = isDeva ? first.ns.shortDeva : first.ns.shortEn;
        return '$bsSpan  ·  $nsPart';
      case CalendarSystemView.ns:
        final mid = days[days.length ~/ 2];
        final otherNs = isDeva ? mid.ns.shortEn : mid.ns.shortDeva;
        final bsStart = AtmaCalendarService.bsMonthName(first.bs.month, lang);
        final bsEnd = AtmaCalendarService.bsMonthName(last.bs.month, lang);
        final bsSpan = bsStart == bsEnd ? bsStart : '$bsStart – $bsEnd';
        return '$otherNs  ·  $bsSpan';
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.app,
      builder: (context, _) {
        final lang = widget.app.uiLanguage;
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final today = AtmaCalendarService.dateOnly(DateTime.now());
        final selectedSnap = AtmaCalendarService.snapshotFor(_selectedDate);
        final monthDays = _currentMonthDays();
        final repo = AtmaCalendarRepository.instance;
        final region = widget.app.culturalRegion;
        final selectedEvents = repo.eventsOn(selectedSnap, region: region);
        final selectedUserEvents = repo.userEventsOn(_selectedDate);
        final earlyReminders = repo.activeEarlyReminders(
          fromDate: today,
          region: region,
        );
        final upcoming = repo.upcomingOccurrences(
          fromDate: today,
          horizonDays: 45,
          region: region,
        );
        final isViewingToday = _selectedDate == today;

        return Scaffold(
          appBar: PageHeader(
            title: _calCopy(
              context,
              en: 'Atmadeepa Calendar',
              hi: 'आत्मदीप पंचांग',
              ne: 'आत्मदीप पात्रो',
            ),
            onBack: widget.app.back,
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: IconButton(
                  key: const ValueKey('calendar-add-event-btn'),
                  tooltip: _calCopy(
                    context,
                    en: 'Add personal event',
                    hi: 'व्यक्तिगत पर्व जोड़ें',
                    ne: 'व्यक्तिगत कार्यक्रम थप्नुहोस्',
                  ),
                  onPressed: () => _openUserEventSheet(),
                  icon: Icon(
                    Icons.add_rounded,
                    size: 24,
                    color: AtmaColors.headingContrast(context),
                  ),
                ),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(18, 6, 18, 100),
            children: [
              // 1. Minimal Calendar System Switcher (BS | AD | NS)
              _CalendarSystemPillBar(
                selected: _system,
                onChanged: (next) {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _system = next;
                    final snap = AtmaCalendarService.snapshotFor(_selectedDate);
                    _bsYear = snap.bs.year;
                    _bsMonth = snap.bs.month;
                    _adYear = snap.ad.year;
                    _adMonth = snap.ad.month;
                    _nsAnchor = snap.ad;
                  });
                },
              ),
              // 1b. Minimal Cultural Region Selector (India | Nepal | Universal)
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    Icons.public_rounded,
                    size: 14,
                    color: AtmaColors.muted(context),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _calCopy(
                      context,
                      en: 'Region',
                      hi: 'क्षेत्र',
                      ne: 'क्षेत्र',
                    ),
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AtmaColors.muted(context),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final r in CulturalRegion.values) ...[
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: InkWell(
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  widget.app.setCulturalRegion(r);
                                },
                                borderRadius: BorderRadius.circular(14),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: region == r
                                        ? AtmaColors.accent(context).withValues(
                                            alpha: isDark ? 0.24 : 0.13,
                                          )
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: region == r
                                          ? AtmaColors.accent(context)
                                                .withValues(alpha: 0.45)
                                          : AtmaColors.line(context)
                                                .withValues(alpha: 0.7),
                                    ),
                                  ),
                                  child: Text(
                                    r.labelFor(lang),
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: region == r
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: region == r
                                          ? AtmaColors.headingContrast(context)
                                          : AtmaColors.muted(context),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // 2. Minimal Month Card (Header + 7-Column Grid)
              GestureDetector(
                onHorizontalDragEnd: (details) {
                  final v = details.primaryVelocity ?? 0;
                  if (v < -250) _shiftMonth(1);
                  if (v > 250) _shiftMonth(-1);
                },
                child: Container(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                  decoration: BoxDecoration(
                    color: _calSurface(context),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: AtmaColors.line(context).withValues(alpha: 0.8),
                    ),
                  ),
                  child: Column(
                    children: [
                      // Month Navigation Row
                      Row(
                        children: [
                          _MonthArrowButton(
                            icon: Icons.chevron_left_rounded,
                            onTap: () => _shiftMonth(-1),
                          ),
                          Expanded(
                            child: Column(
                              children: [
                                Text(
                                  _monthTitle(lang, monthDays),
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.2,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurface,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _monthSubtitle(lang, monthDays),
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w500,
                                    color: AtmaColors.muted(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          _MonthArrowButton(
                            icon: Icons.chevron_right_rounded,
                            onTap: () => _shiftMonth(1),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Weekday Header Row (Sun - Sat)
                      _WeekdayHeaderRow(lang: lang),
                      const SizedBox(height: 6),

                      // Clean Month Grid
                      _MonthGrid(
                        days: monthDays,
                        system: _system,
                        lang: lang,
                        region: region,
                        today: today,
                        selectedDate: _selectedDate,
                        onSelect: _selectDate,
                      ),
                      if (!isViewingToday) ...[
                        const SizedBox(height: 10),
                        Align(
                          alignment: Alignment.centerRight,
                          child: InkWell(
                            onTap: _jumpToToday,
                            borderRadius: BorderRadius.circular(18),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: AtmaColors.accent(context)
                                    .withValues(alpha: isDark ? 0.16 : 0.09),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: AtmaColors.accent(context)
                                      .withValues(alpha: 0.35),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.today_rounded,
                                    size: 14,
                                    color: AtmaColors.headingContrast(context),
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    _calCopy(
                                      context,
                                      en: 'Today',
                                      hi: 'आज',
                                      ne: 'आज',
                                    ),
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: AtmaColors.headingContrast(
                                        context,
                                      ),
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
                ),
              ),
              const SizedBox(height: 14),

              // 3. Selected Day Multi-Calendar Card (BS · AD · Nepal Sambat EN & Deva · Lunar Tithi · Sunrise)
              _SelectedDayCard(snap: selectedSnap, lang: lang, isDark: isDark),

              // 3b. User Personal Events on Selected Day (1-day or range) + Add CTA
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: SectionLabel(
                      _calCopy(
                        context,
                        en: 'YOUR EVENTS & SANKALPA',
                        hi: 'आपके कार्यक्रम व संकल्प',
                        ne: 'तपाईंका कार्यक्रम र सङ्कल्प',
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => _openUserEventSheet(),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    icon: Icon(
                      Icons.add_circle_outline_rounded,
                      size: 15,
                      color: AtmaColors.headingContrast(context),
                    ),
                    label: Text(
                      _calCopy(
                        context,
                        en: 'Add',
                        hi: 'जोड़ें',
                        ne: 'थप्नुहोस्',
                      ),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AtmaColors.headingContrast(context),
                      ),
                    ),
                  ),
                ],
              ),
              if (selectedUserEvents.isNotEmpty) ...[
                const SizedBox(height: 6),
                for (final u in selectedUserEvents) ...[
                  _UserEventCard(
                    event: u,
                    selectedDate: _selectedDate,
                    app: widget.app,
                    lang: lang,
                    onEdit: () => _openUserEventSheet(existing: u),
                    onDelete: () async {
                      await AtmaCalendarRepository.instance.deleteUserEvent(
                        u.id,
                        widget.app.database,
                      );
                      await widget.app.onUserCalendarEventsChanged();
                      if (mounted) setState(() {});
                    },
                  ),
                  const SizedBox(height: 8),
                ],
              ],

              // 4. Occasions & Scripture Suggestions on Selected Day
              if (selectedEvents.isNotEmpty) ...[
                const SizedBox(height: 16),
                SectionLabel(
                  _calCopy(
                    context,
                    en: 'ON THIS DAY',
                    hi: 'इस दिन का पर्व व स्वाध्याय',
                    ne: 'यस दिनको पर्व र स्वाध्याय',
                  ),
                ),
                const SizedBox(height: 8),
                for (final ev in selectedEvents) ...[
                  _OccasionCard(event: ev, app: widget.app, lang: lang),
                  const SizedBox(height: 10),
                ],
              ],

              // 5. Active Early Reminders (Before upcoming occasions)
              if (earlyReminders.isNotEmpty) ...[
                const SizedBox(height: 16),
                SectionLabel(
                  _calCopy(
                    context,
                    en: 'EARLY REMINDERS · PREPARE',
                    hi: 'पूर्व सूचना · तैयारी करें',
                    ne: 'पूर्व सूचना · तयारी गर्नुहोस्',
                  ),
                ),
                const SizedBox(height: 8),
                for (final occ in earlyReminders) ...[
                  _EarlyReminderCard(
                    occurrence: occ,
                    app: widget.app,
                    lang: lang,
                  ),
                  const SizedBox(height: 10),
                ],
              ],

              // 6. Upcoming Sacred Occasions (Next 45 Days)
              if (upcoming.isNotEmpty) ...[
                const SizedBox(height: 16),
                SectionLabel(
                  _calCopy(
                    context,
                    en: 'UPCOMING OCCASIONS',
                    hi: 'आगामी पावन अवसर',
                    ne: 'आगामी पावन पर्वहरू',
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    color: _calSurface(context),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AtmaColors.line(context).withValues(alpha: 0.8),
                    ),
                  ),
                  child: Column(
                    children: [
                      for (var i = 0; i < upcoming.take(10).length; i++) ...[
                        if (i > 0)
                          Divider(
                            height: 1,
                            indent: 16,
                            endIndent: 16,
                            color: AtmaColors.line(context)
                                .withValues(alpha: 0.65),
                          ),
                        _UpcomingOccasionTile(
                          occurrence: upcoming[i],
                          app: widget.app,
                          lang: lang,
                          onTapDate: () => _selectDate(upcoming[i].date),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _CalendarSystemPillBar extends StatelessWidget {
  const _CalendarSystemPillBar({
    required this.selected,
    required this.onChanged,
  });

  final CalendarSystemView selected;
  final ValueChanged<CalendarSystemView> onChanged;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final items = [
      (
        CalendarSystemView.bs,
        _calCopy(context, en: 'Bikram Sambat', hi: 'वि.सं. (BS)', ne: 'वि.सं.'),
      ),
      (
        CalendarSystemView.ad,
        _calCopy(context, en: 'Gregorian AD', hi: 'ई.सं. (AD)', ne: 'ई.सं.'),
      ),
      (
        CalendarSystemView.ns,
        _calCopy(
          context,
          en: 'Nepal Sambat',
          hi: 'नेपाल संवत्',
          ne: 'नेपाल संवत्',
        ),
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.05)
            : Colors.black.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          for (final item in items)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(item.$1),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: selected == item.$1
                        ? _calSurface(context)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: selected == item.$1
                        ? [
                            BoxShadow(
                              color: Colors.black.withValues(
                                alpha: isDark ? 0.25 : 0.06,
                              ),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  child: Text(
                    item.$2,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: selected == item.$1
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: selected == item.$1
                          ? AtmaColors.headingContrast(context)
                          : AtmaColors.muted(context),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MonthArrowButton extends StatelessWidget {
  const _MonthArrowButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Icon(icon, size: 22, color: AtmaColors.muted(context)),
      ),
    );
  }
}

class _WeekdayHeaderRow extends StatelessWidget {
  const _WeekdayHeaderRow({required this.lang});
  final AppLanguage lang;

  @override
  Widget build(BuildContext context) {
    final labels = switch (lang) {
      AppLanguage.english => const [
        'Sun',
        'Mon',
        'Tue',
        'Wed',
        'Thu',
        'Fri',
        'Sat',
      ],
      AppLanguage.nepali => const [
        'आइत',
        'सोम',
        'मङ्गल',
        'बुध',
        'बिही',
        'शुक्र',
        'शनि',
      ],
      AppLanguage.hindi => const [
        'रवि',
        'सोम',
        'मंगल',
        'बुध',
        'गुरु',
        'शुक्र',
        'शनि',
      ],
    };

    return Row(
      children: [
        for (var i = 0; i < 7; i++)
          Expanded(
            child: Text(
              labels[i],
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
                color: i == 6
                    ? const Color(0xFFC94A4A)
                    : AtmaColors.muted(context),
              ),
            ),
          ),
      ],
    );
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.days,
    required this.system,
    required this.lang,
    required this.region,
    required this.today,
    required this.selectedDate,
    required this.onSelect,
  });

  final List<AtmaDateSnapshot> days;
  final CalendarSystemView system;
  final AppLanguage lang;
  final CulturalRegion region;
  final DateTime today;
  final DateTime selectedDate;
  final ValueChanged<AtmaDateSnapshot> onSelect;

  @override
  Widget build(BuildContext context) {
    if (days.isEmpty) return const SizedBox.shrink();
    // Dart DateTime.weekday: 1=Mon..6=Sat, 7=Sun -> Sun-first column offset: weekday % 7
    final leadingBlanks = days.first.ad.weekday % 7;
    final totalCells = leadingBlanks + days.length;
    final rows = (totalCells / 7).ceil();
    final isDeva = lang != AppLanguage.english;
    final repo = AtmaCalendarRepository.instance;
    final accent = AtmaColors.accent(context);

    return Column(
      children: [
        for (var r = 0; r < rows; r++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              children: [
                for (var c = 0; c < 7; c++)
                  Expanded(
                    child: Builder(
                      builder: (context) {
                        final idx = r * 7 + c - leadingBlanks;
                        if (idx < 0 || idx >= days.length) {
                          return const SizedBox(height: 48);
                        }
                        final snap = days[idx];
                        final isToday = snap.ad == today;
                        final isSelected = snap.ad == selectedDate;
                        final isSaturday = snap.ad.weekday == DateTime.saturday;
                        final evs = repo.eventsOn(snap, region: region);
                        final hasMajor = evs.any((e) => e.isMajor);
                        final hasAny = evs.isNotEmpty;
                        final hasUser = repo.userEventsOn(snap.ad).isNotEmpty;

                        final primaryNum = switch (system) {
                          CalendarSystemView.bs =>
                            isDeva
                                ? NepaliDateService.toDevanagariDigits(
                                    '${snap.bs.day}',
                                  )
                                : '${snap.bs.day}',
                          CalendarSystemView.ad =>
                            isDeva
                                ? NepaliDateService.toDevanagariDigits(
                                    '${snap.ad.day}',
                                  )
                                : '${snap.ad.day}',
                          CalendarSystemView.ns =>
                            isDeva
                                ? NepaliDateService.toDevanagariDigits(
                                    '${snap.ns.tithi}',
                                  )
                                : '${snap.ns.tithi}',
                        };

                        final secondaryNum = switch (system) {
                          CalendarSystemView.bs =>
                            isDeva
                                ? NepaliDateService.toDevanagariDigits(
                                    '${snap.ad.day}',
                                  )
                                : '${snap.ad.day}',
                          CalendarSystemView.ad =>
                            isDeva
                                ? NepaliDateService.toDevanagariDigits(
                                    '${snap.bs.day}',
                                  )
                                : '${snap.bs.day}',
                          CalendarSystemView.ns =>
                            isDeva
                                ? NepaliDateService.toDevanagariDigits(
                                    '${snap.ad.day}',
                                  )
                                : '${snap.ad.day}',
                        };

                        final primaryColor = isSelected
                            ? Colors.white
                            : isSaturday
                            ? const Color(0xFFC94A4A)
                            : Theme.of(context).colorScheme.onSurface;

                        return GestureDetector(
                          onTap: () => onSelect(snap),
                          behavior: HitTestBehavior.opaque,
                          child: Container(
                            height: 48,
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? accent
                                  : isToday
                                  ? accent.withValues(alpha: 0.12)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(14),
                              border: isToday && !isSelected
                                  ? Border.all(
                                      color: accent.withValues(alpha: 0.55),
                                      width: 1.2,
                                    )
                                  : null,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  primaryNum,
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: isSelected || isToday
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                    height: 1.1,
                                    color: primaryColor,
                                  ),
                                ),
                                const SizedBox(height: 1),
                                Text(
                                  secondaryNum,
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w500,
                                    height: 1.0,
                                    color: isSelected
                                        ? Colors.white.withValues(alpha: 0.8)
                                        : AtmaColors.muted(context),
                                  ),
                                ),
                                const SizedBox(height: 3),
                                SizedBox(
                                  height: 5,
                                  child: (hasAny || hasUser)
                                      ? Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            if (hasAny)
                                              Container(
                                                width: hasMajor ? 5 : 4,
                                                height: hasMajor ? 5 : 4,
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  color: isSelected
                                                      ? Colors.white
                                                      : hasMajor
                                                      ? const Color(0xFFD49B35)
                                                      : accent.withValues(
                                                          alpha: 0.65,
                                                        ),
                                                ),
                                              ),
                                            if (hasAny && hasUser)
                                              const SizedBox(width: 3),
                                            if (hasUser)
                                              Container(
                                                width: 4.5,
                                                height: 4.5,
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  color: isSelected
                                                      ? Colors.white.withValues(
                                                          alpha: 0.9,
                                                        )
                                                      : const Color(0xFF4F8A7B),
                                                ),
                                              ),
                                          ],
                                        )
                                      : null,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _SelectedDayCard extends StatelessWidget {
  const _SelectedDayCard({
    required this.snap,
    required this.lang,
    required this.isDark,
  });

  final AtmaDateSnapshot snap;
  final AppLanguage lang;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final isDeva = lang != AppLanguage.english;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _calSurface(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AtmaColors.line(context).withValues(alpha: 0.8),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top line: Weekday + BS date, with Moon phase & Tithi tag on a new line
          Text(
            '${snap.weekday(lang)} · ${snap.formatBs(lang)}',
            style: TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w800,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AtmaColors.accent(context)
                  .withValues(alpha: isDark ? 0.16 : 0.09),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  snap.lunar.moonPhaseEmoji,
                  style: const TextStyle(fontSize: 13),
                ),
                const SizedBox(width: 5),
                Text(
                  isDeva ? snap.lunar.tithiShortDeva : snap.lunar.tithiNameEn,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AtmaColors.headingContrast(context),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Divider(
            height: 1,
            color: AtmaColors.line(context).withValues(alpha: 0.6),
          ),
          const SizedBox(height: 12),

          // Clean 4-system alignment rows
          _CalendarMetaRow(
            label: _calCopy(context, en: 'Gregorian', hi: 'ई.सं.', ne: 'ई.सं.'),
            value: snap.formatAd(lang),
          ),
          const SizedBox(height: 8),
          _CalendarMetaRow(
            label: _calCopy(
              context,
              en: 'Nepal Sambat',
              hi: 'नेपाल संवत्',
              ne: 'नेपाल संवत्',
            ),
            value: isDeva ? snap.ns.formattedDeva : snap.ns.formattedEn,
          ),
          const SizedBox(height: 8),
          _CalendarMetaRow(
            label: _calCopy(
              context,
              en: 'Lunar Tithi',
              hi: 'चन्द्र तिथि',
              ne: 'चन्द्र तिथि',
            ),
            value: () {
              final base = isDeva
                  ? snap.lunar.fullLabelDeva
                  : snap.lunar.fullLabelEn;
              final sunriseStr = LunarDayInfo.formatMinutesNpt(
                snap.lunar.sunriseNptMinutes,
                devanagari: isDeva,
              );
              final endMin = snap.lunar.tithiEndNptMinutes;
              final endStr = endMin != null
                  ? ' · ${isDeva ? 'समाप्ति' : 'ends'} ${endMin >= 1440 ? (isDeva ? 'भोलि ' : 'tomorrow ') : ''}${LunarDayInfo.formatMinutesNpt(endMin % 1440, devanagari: isDeva)}'
                  : '';
              return '$base\n${isDeva ? 'सूर्योदय' : 'Sunrise'} $sunriseStr ${isDeva ? 'ने.स.' : 'NPT'}$endStr';
            }(),
          ),
        ],
      ),
    );
  }
}

class _CalendarMetaRow extends StatelessWidget {
  const _CalendarMetaRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 102,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AtmaColors.muted(context),
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              height: 1.35,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}

class _OccasionCard extends StatelessWidget {
  const _OccasionCard({
    required this.event,
    required this.app,
    required this.lang,
  });

  final AtmaCalendarEvent event;
  final AppController app;
  final AppLanguage lang;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scriptures = _resolveScriptures(
      app.catalog,
      event.recommendedScriptureIds,
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _calSurface(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: event.isMajor
              ? const Color(0xFFD49B35).withValues(alpha: isDark ? 0.45 : 0.35)
              : AtmaColors.line(context).withValues(alpha: 0.8),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _TinyTag(
                label: event.calendarGovernanceLabel(lang),
                color: event.isLunar
                    ? const Color(0xFF7C5CBF)
                    : const Color(0xFFC27B1A),
              ),
              _TinyTag(
                label: event.regionBadge(lang),
                color: AtmaColors.accent(context),
              ),
              _TinyTag(
                label: _localizedCategory(event.category, lang),
                color: event.isMajor
                    ? const Color(0xFFD49B35)
                    : AtmaColors.muted(context),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            event.titleFor(lang),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          if (event.subtitleFor(lang).isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              event.subtitleFor(lang),
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AtmaColors.headingContrast(context),
              ),
            ),
          ],
          if (event.descriptionFor(lang).isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              event.descriptionFor(lang),
              style: TextStyle(
                fontSize: 13,
                height: 1.45,
                color: AtmaColors.muted(context),
              ),
            ),
          ],
          if (event.culturalNoteFor(lang).isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              event.culturalNoteFor(lang),
              style: TextStyle(
                fontSize: 12,
                fontStyle: FontStyle.italic,
                height: 1.4,
                color: AtmaColors.muted(context),
              ),
            ),
          ],
          if (scriptures.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              _calCopy(
                context,
                en: 'Suggested Scripture',
                hi: 'सुझावित शास्त्र',
                ne: 'सुझावित शास्त्र',
              ),
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
                color: AtmaColors.muted(context),
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final sc in scriptures)
                  _ScriptureChip(
                    scripture: sc,
                    lang: lang,
                    onTap: () => app.openScripture(sc.id),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _EarlyReminderCard extends StatelessWidget {
  const _EarlyReminderCard({
    required this.occurrence,
    required this.app,
    required this.lang,
  });

  final CalendarOccurrence occurrence;
  final AppController app;
  final AppLanguage lang;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ev = occurrence.event;
    final scriptures = _resolveScriptures(
      app.catalog,
      ev.recommendedScriptureIds,
    );
    final daysStr = occurrence.daysUntil == 1
        ? _calCopy(context, en: 'Tomorrow', hi: 'कल', ne: 'भोलि')
        : _calCopy(
            context,
            en: 'In ${occurrence.daysUntil} days',
            hi: '${NepaliDateService.toDevanagariDigits('${occurrence.daysUntil}')} दिन में',
            ne: '${NepaliDateService.toDevanagariDigits('${occurrence.daysUntil}')} दिनमा',
          );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFD49B35).withValues(alpha: isDark ? 0.12 : 0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFD49B35)
              .withValues(alpha: isDark ? 0.35 : 0.28),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.notifications_active_outlined,
                size: 15,
                color: Color(0xFFD49B35),
              ),
              const SizedBox(width: 6),
              Text(
                '$daysStr · ${occurrence.date.formatBs(lang)}',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFFB57F1E),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            ev.titleFor(lang),
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            ev.earlyReminderFor(lang),
            style: TextStyle(
              fontSize: 12.5,
              height: 1.4,
              color: AtmaColors.muted(context),
            ),
          ),
          if (scriptures.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final sc in scriptures)
                  _ScriptureChip(
                    scripture: sc,
                    lang: lang,
                    onTap: () => app.openScripture(sc.id),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _UpcomingOccasionTile extends StatelessWidget {
  const _UpcomingOccasionTile({
    required this.occurrence,
    required this.app,
    required this.lang,
    required this.onTapDate,
  });

  final CalendarOccurrence occurrence;
  final AppController app;
  final AppLanguage lang;
  final VoidCallback onTapDate;

  @override
  Widget build(BuildContext context) {
    final ev = occurrence.event;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isDeva = lang != AppLanguage.english;
    final isSoon = occurrence.isInEarlyReminderWindow || occurrence.isOngoing;
    const goldAccent = Color(0xFFD49B35);
    final dayLabel = occurrence.isOngoing
        ? _calCopy(context, en: 'Today', hi: 'आज', ne: 'आज')
        : occurrence.daysUntil == 1
        ? _calCopy(context, en: 'Tomorrow', hi: 'कल', ne: 'भोलि')
        : _calCopy(
            context,
            en: '${occurrence.daysUntil}d',
            hi: '${NepaliDateService.toDevanagariDigits('${occurrence.daysUntil}')} दिन',
            ne: '${NepaliDateService.toDevanagariDigits('${occurrence.daysUntil}')} दिन',
          );

    return InkWell(
      onTap: onTapDate,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Compact date column
            Container(
              width: 50,
              padding: const EdgeInsets.symmetric(vertical: 6),
              decoration: BoxDecoration(
                color: goldAccent.withValues(alpha: isDark ? 0.16 : 0.10),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: goldAccent.withValues(alpha: isDark ? 0.30 : 0.22),
                ),
              ),
              child: Column(
                children: [
                  Text(
                    () {
                      final dayNum = app.dateScript == AppDateScript.nepali
                          ? occurrence.date.bs.day
                          : occurrence.date.ad.day;
                      return isDeva
                          ? NepaliDateService.toDevanagariDigits('$dayNum')
                          : '$dayNum';
                    }(),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: isDark
                          ? const Color(0xFFF5D08A)
                          : const Color(0xFF7A4E0B),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Text(
                      app.dateScript == AppDateScript.nepali
                          ? AtmaCalendarService.bsMonthName(
                              occurrence.date.bs.month,
                              lang,
                            )
                          : const [
                              'Jan',
                              'Feb',
                              'Mar',
                              'Apr',
                              'May',
                              'Jun',
                              'Jul',
                              'Aug',
                              'Sep',
                              'Oct',
                              'Nov',
                              'Dec',
                            ][occurrence.date.ad.month - 1],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                        color: AtmaColors.muted(context),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                ev.titleFor(lang),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: isSoon
                  ? const EdgeInsets.symmetric(horizontal: 8, vertical: 3)
                  : EdgeInsets.zero,
              decoration: isSoon
                  ? BoxDecoration(
                      color: goldAccent.withValues(alpha: isDark ? 0.18 : 0.12),
                      borderRadius: BorderRadius.circular(10),
                    )
                  : null,
              child: Text(
                dayLabel,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: isSoon ? goldAccent : AtmaColors.muted(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TinyTag extends StatelessWidget {
  const _TinyTag({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
          color: color,
        ),
      ),
    );
  }
}

class _ScriptureChip extends StatelessWidget {
  const _ScriptureChip({
    required this.scripture,
    required this.lang,
    required this.onTap,
  });

  final Scripture scripture;
  final AppLanguage lang;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final title = scripture.localizedTitle(lang);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: AtmaColors.accent(context).withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: AtmaColors.accent(context).withValues(alpha: 0.28),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.menu_book_rounded,
              size: 14,
              color: AtmaColors.headingContrast(context),
            ),
            const SizedBox(width: 5),
            Text(
              title,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AtmaColors.headingContrast(context),
              ),
            ),
            const SizedBox(width: 3),
            Icon(
              Icons.arrow_forward_ios_rounded,
              size: 10.5,
              color: AtmaColors.headingContrast(context).withValues(alpha: 0.7),
            ),
          ],
        ),
      ),
    );
  }
}

String _localizedCategory(String category, AppLanguage lang) {
  if (lang == AppLanguage.english) {
    return switch (category) {
      'FESTIVAL' => 'Festival',
      'VRATA' => 'Vrata',
      'JAYANTI' => 'Jayanti',
      'EKADASHI' => 'Ekadashi',
      'PURNIMA' => 'Purnima',
      'SANKRANTI' => 'Sankranti',
      'SEASONAL' => 'Seasonal',
      'CULTURAL' => 'Cultural',
      _ => category,
    };
  }
  return switch (category) {
    'FESTIVAL' => 'पर्व',
    'VRATA' => 'व्रत',
    'JAYANTI' => 'जयन्ती',
    'EKADASHI' => 'एकादशी',
    'PURNIMA' => 'पूर्णिमा',
    'SANKRANTI' => 'सङ्क्रान्ति',
    'SEASONAL' => 'ऋतु पर्व',
    'CULTURAL' => 'सांस्कृतिक',
    _ => category,
  };
}

List<Scripture> _resolveScriptures(ContentCatalog catalog, List<String> ids) {
  final result = <Scripture>[];
  for (final id in ids) {
    for (final s in catalog.scriptures) {
      if (s.id == id) {
        result.add(s);
        break;
      }
    }
  }
  return result;
}

class _UserEventCard extends StatelessWidget {
  const _UserEventCard({
    required this.event,
    required this.selectedDate,
    required this.app,
    required this.lang,
    required this.onEdit,
    required this.onDelete,
  });

  final AtmaUserCalendarEvent event;
  final DateTime selectedDate;
  final AppController app;
  final AppLanguage lang;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const sage = Color(0xFF4F8A7B);
    final dayIdx = event.activeDayIndexOn(selectedDate);
    final linked = event.linkedScriptureId != null
        ? _resolveScriptures(app.catalog, [event.linkedScriptureId!])
        : const <Scripture>[];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: sage.withValues(alpha: isDark ? 0.14 : 0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: sage.withValues(alpha: isDark ? 0.35 : 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _TinyTag(
                label: event.isRange && dayIdx != null
                    ? (lang == AppLanguage.english
                          ? '${event.typeLabel(lang)} · Day $dayIdx/${event.totalDays}'
                          : '${event.typeLabel(lang)} · दिन ${NepaliDateService.toDevanagariDigits('$dayIdx')}/${NepaliDateService.toDevanagariDigits('${event.totalDays}')}')
                    : event.typeLabel(lang),
                color: sage,
              ),
              const Spacer(),
              InkWell(
                onTap: onEdit,
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    Icons.edit_outlined,
                    size: 16,
                    color: AtmaColors.muted(context),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              InkWell(
                onTap: onDelete,
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    Icons.delete_outline_rounded,
                    size: 16,
                    color: AtmaColors.muted(context),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            event.title,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          if (event.isRange) ...[
            const SizedBox(height: 2),
            Text(
              '${AtmaCalendarService.snapshotFor(event.startDateTime).formatBs(lang)} → ${AtmaCalendarService.snapshotFor(event.endDateTime).formatBs(lang)}',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AtmaColors.muted(context),
              ),
            ),
          ],
          if (event.notes.isNotEmpty) ...[
            const SizedBox(height: 5),
            Text(
              event.notes,
              style: TextStyle(
                fontSize: 12.5,
                height: 1.4,
                color: AtmaColors.muted(context),
              ),
            ),
          ],
          if (linked.isNotEmpty) ...[
            const SizedBox(height: 9),
            _ScriptureChip(
              scripture: linked.first,
              lang: lang,
              onTap: () => app.openScripture(linked.first.id),
            ),
          ],
        ],
      ),
    );
  }
}

class _UserEventEditorSheet extends StatefulWidget {
  const _UserEventEditorSheet({
    required this.app,
    required this.initialDate,
    this.existing,
  });

  final AppController app;
  final DateTime initialDate;
  final AtmaUserCalendarEvent? existing;

  @override
  State<_UserEventEditorSheet> createState() => _UserEventEditorSheetState();
}

class _UserEventEditorSheetState extends State<_UserEventEditorSheet> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _notesCtrl;
  late bool _isRange;
  late DateTime _startDate;
  late DateTime _endDate;
  late String _eventType;
  String? _linkedScriptureId;
  late bool _reminderEnabled;
  late int _earlyReminderDays;

  @override
  void initState() {
    super.initState();
    final ex = widget.existing;
    _titleCtrl = TextEditingController(text: ex?.title ?? '');
    _notesCtrl = TextEditingController(text: ex?.notes ?? '');
    _startDate = ex?.startDateTime ?? widget.initialDate;
    _endDate = ex?.endDateTime ?? widget.initialDate;
    _isRange = ex?.isRange ?? false;
    _eventType = ex?.eventType ?? 'PARAYANA';
    _linkedScriptureId = ex?.linkedScriptureId;
    _reminderEnabled = ex?.reminderEnabled ?? true;
    _earlyReminderDays = ex?.earlyReminderDays ?? 1;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool isStart}) async {
    final initial = isStart ? _startDate : _endDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020, 1, 1),
      lastDate: DateTime(2040, 12, 31),
    );
    if (picked == null) return;
    final clean = AtmaCalendarService.dateOnly(picked);
    setState(() {
      if (isStart) {
        _startDate = clean;
        if (_endDate.isBefore(_startDate)) _endDate = _startDate;
      } else {
        _endDate = clean.isBefore(_startDate) ? _startDate : clean;
      }
    });
  }

  void _save() {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) return;
    final startIso = AtmaCalendarService.snapshotFor(_startDate).isoDate;
    final endIso = _isRange
        ? AtmaCalendarService.snapshotFor(
            _endDate.isBefore(_startDate) ? _startDate : _endDate,
          ).isoDate
        : startIso;

    final result = AtmaUserCalendarEvent(
      id: widget.existing?.id ?? 'uev_${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      notes: _notesCtrl.text.trim(),
      eventType: _eventType,
      startDate: startIso,
      endDate: endIso,
      linkedScriptureId: _linkedScriptureId,
      reminderEnabled: _reminderEnabled,
      earlyReminderDays: _earlyReminderDays,
    );
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.appLanguage;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final startSnap = AtmaCalendarService.snapshotFor(_startDate);
    final endSnap = AtmaCalendarService.snapshotFor(_endDate);

    const types = [
      ('PARAYANA', 'Parayana', 'पारायण'),
      ('VRATA', 'Vrata', 'व्रत'),
      ('PUJA', 'Puja', 'पूजा'),
      ('SANKALPA', 'Sankalpa', 'सङ्कल्प'),
      ('PERSONAL', 'Personal', 'व्यक्तिगत'),
    ];

    return Container(
      margin: EdgeInsets.only(bottom: bottomInset),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 22),
      decoration: BoxDecoration(
        color: _calSurface(context),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.existing != null
                        ? _calCopy(
                            context,
                            en: 'Edit Event',
                            hi: 'कार्यक्रम संपादित करें',
                            ne: 'कार्यक्रम सम्पादन गर्नुहोस्',
                          )
                        : _calCopy(
                            context,
                            en: 'Add Calendar Event',
                            hi: 'कैलेंडर कार्यक्रम जोड़ें',
                            ne: 'पात्रोमा कार्यक्रम थप्नुहोस्',
                          ),
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded, size: 20),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // 1-Day vs Date Range Toggle
            Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    label: Center(
                      child: Text(
                        _calCopy(
                          context,
                          en: 'Single Day',
                          hi: 'एक दिन',
                          ne: 'एक दिन',
                        ),
                      ),
                    ),
                    selected: !_isRange,
                    onSelected: (_) => setState(() {
                      _isRange = false;
                      _endDate = _startDate;
                    }),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ChoiceChip(
                    label: Center(
                      child: Text(
                        _calCopy(
                          context,
                          en: 'Date Range',
                          hi: 'तिथि अवधि',
                          ne: 'अवधि (धेरै दिन)',
                        ),
                      ),
                    ),
                    selected: _isRange,
                    onSelected: (_) => setState(() {
                      _isRange = true;
                      if (_endDate == _startDate) {
                        _endDate = _startDate.add(const Duration(days: 6));
                      }
                    }),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Start & End Date Buttons (BS + AD)
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _pickDate(isStart: true),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isRange
                              ? _calCopy(
                                  context,
                                  en: 'Start Date',
                                  hi: 'आरम्भ तिथि',
                                  ne: 'सुरु मिति',
                                )
                              : _calCopy(
                                  context,
                                  en: 'Date',
                                  hi: 'तिथि',
                                  ne: 'मिति',
                                ),
                          style: TextStyle(
                            fontSize: 10.5,
                            color: AtmaColors.muted(context),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          startSnap.formatBs(lang),
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          startSnap.formatAd(lang),
                          style: TextStyle(
                            fontSize: 10.5,
                            color: AtmaColors.muted(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_isRange) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _pickDate(isStart: false),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _calCopy(
                              context,
                              en: 'End Date',
                              hi: 'समाप्ति तिथि',
                              ne: 'अन्तिम मिति',
                            ),
                            style: TextStyle(
                              fontSize: 10.5,
                              color: AtmaColors.muted(context),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            endSnap.formatBs(lang),
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            endSnap.formatAd(lang),
                            style: TextStyle(
                              fontSize: 10.5,
                              color: AtmaColors.muted(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),

            // Event Type Chips
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final t in types)
                  ChoiceChip(
                    label: Text(lang == AppLanguage.english ? t.$2 : t.$3),
                    selected: _eventType == t.$1,
                    onSelected: (_) => setState(() => _eventType = t.$1),
                  ),
              ],
            ),
            const SizedBox(height: 12),

            // Title & Notes
            TextField(
              controller: _titleCtrl,
              decoration: InputDecoration(
                labelText: _calCopy(
                  context,
                  en: 'Title (e.g. 9-Day Devi Mahatmya Parayana)',
                  hi: 'शीर्षक (जैसे: नवरात्रि दुर्गा सप्तशती पाठ)',
                  ne: 'शीर्षक (जस्तै: ९ दिने दुर्गा सप्तशती पाठ)',
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _notesCtrl,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: _calCopy(
                  context,
                  en: 'Notes / Sankalpa Intention (optional)',
                  hi: 'टिप्पणी / संकल्प (वैकल्पिक)',
                  ne: 'टिप्पणी / सङ्कल्प (ऐच्छिक)',
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 10),

            // Optional Linked Scripture Picker
            DropdownButtonFormField<String?>(
              initialValue: _linkedScriptureId,
              decoration: InputDecoration(
                labelText: _calCopy(
                  context,
                  en: 'Link a Scripture (optional)',
                  hi: 'शास्त्र जोड़ें (वैकल्पिक)',
                  ne: 'शास्त्र जोड्नुहोस् (ऐच्छिक)',
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              items: [
                DropdownMenuItem<String?>(
                  value: null,
                  child: Text(
                    _calCopy(
                      context,
                      en: 'None',
                      hi: 'कोई नहीं',
                      ne: 'कुनै होइन',
                    ),
                  ),
                ),
                for (final sc in widget.app.catalog.scriptures)
                  DropdownMenuItem<String?>(
                    value: sc.id,
                    child: Text(
                      sc.localizedTitle(lang),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (v) => setState(() => _linkedScriptureId = v),
            ),
            const SizedBox(height: 10),

            // Reminder Switch + Early Reminder Days
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              value: _reminderEnabled,
              onChanged: (v) => setState(() => _reminderEnabled = v),
              title: Text(
                _calCopy(
                  context,
                  en: 'Notify me (in-app & phone)',
                  hi: 'सूचना भेजें (ऐप और फ़ोन)',
                  ne: 'सूचना पठाउनुहोस् (एप र फोन)',
                ),
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (_reminderEnabled)
              Row(
                children: [
                  Text(
                    _calCopy(
                      context,
                      en: 'Early reminder:',
                      hi: 'पूर्व सूचना:',
                      ne: 'पूर्व सूचना:',
                    ),
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AtmaColors.muted(context),
                    ),
                  ),
                  const SizedBox(width: 8),
                  for (final d in const [0, 1, 2, 3])
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(
                          d == 0
                              ? _calCopy(
                                  context,
                                  en: 'Day of',
                                  hi: 'उसी दिन',
                                  ne: 'त्यही दिन',
                                )
                              : _calCopy(
                                  context,
                                  en: '${d}d',
                                  hi: '${NepaliDateService.toDevanagariDigits('$d')} दिन',
                                  ne: '${NepaliDateService.toDevanagariDigits('$d')} दिन',
                                ),
                        ),
                        selected: _earlyReminderDays == d,
                        onSelected: (_) =>
                            setState(() => _earlyReminderDays = d),
                      ),
                    ),
                ],
              ),
            const SizedBox(height: 14),

            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _save,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  _calCopy(
                    context,
                    en: 'Save Event',
                    hi: 'कार्यक्रम सहेजें',
                    ne: 'कार्यक्रम सुरक्षित गर्नुहोस्',
                  ),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
