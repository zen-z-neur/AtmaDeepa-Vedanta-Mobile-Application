import 'package:nepali_utils/nepali_utils.dart';

import '../app_localizations.dart';

/// Preference for displaying dates and calendar systems in AtmaDeepa.
enum AppDateScript {
  nepali('nepali', 'नेपाली (वि.सं.)', 'Nepali (Devanagari)'),
  english('english', 'English (A.D.)', 'English (Latin)');

  const AppDateScript(this.id, this.labelNe, this.labelEn);
  final String id;
  final String labelNe;
  final String labelEn;
}

/// Formatted representation of current date and time holding both
/// Gregorian (English / A.D.) and Bikram Sambat (Nepali / वि.सं.) systems.
class FormattedDateTime {
  const FormattedDateTime({
    required this.timeStr,
    required this.weekdayStr,
    required this.bsDateStr,
    required this.adDateStr,
    required this.combinedMinimalStr,
  });

  /// Time string, e.g. "03:45 PM" or "०३:४५ PM"
  final String timeStr;

  /// Weekday, e.g. "Tuesday" or "मङ्गलबार"
  final String weekdayStr;

  /// Bikram Sambat date, e.g. "11 Kartik 2083 BS" or "११ कात्तिक २०८३ वि.सं."
  final String bsDateStr;

  /// Gregorian date, e.g. "27 Oct 2026 AD" or "२७ अक्टोबर २०२६ ई.सं."
  final String adDateStr;

  /// Clean, elegant single-line representation
  final String combinedMinimalStr;
}

/// Service providing date conversion and formatting for Gregorian and Bikram Sambat.
class NepaliDateService {
  NepaliDateService._();

  static const List<String> _enMonths = [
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
  ];

  static const List<String> _neAdMonths = [
    'जनवरी',
    'फेब्रुअरी',
    'मार्च',
    'अप्रिल',
    'मे',
    'जुन',
    'जुलाई',
    'अगस्ट',
    'सेप्टेम्बर',
    'अक्टोबर',
    'नोभेम्बर',
    'डिसेम्बर',
  ];

  static const List<String> _enWeekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  static const List<String> _enWeekdaysShort = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  static const List<String> _neWeekdays = [
    'सोमबार',
    'मङ्गलबार',
    'बुधबार',
    'बिहीबार',
    'शुक्रबार',
    'शनिबार',
    'आइतबार',
  ];

  static const List<String> _neWeekdaysShort = [
    'सोम',
    'मङ्गल',
    'बुध',
    'बिही',
    'शुक्र',
    'शनि',
    'आइत',
  ];

  static const List<String> _hiWeekdays = [
    'सोमवार',
    'मंगलवार',
    'बुधवार',
    'गुरुवार',
    'शुक्रवार',
    'शनिवार',
    'रविवार',
  ];

  static const List<String> _hiWeekdaysShort = [
    'सोम',
    'मंगल',
    'बुध',
    'गुरु',
    'शुक्र',
    'शनि',
    'रवि',
  ];

  static const List<String> _hiAdMonths = [
    'जनवरी',
    'फ़रवरी',
    'मार्च',
    'अप्रैल',
    'मई',
    'जून',
    'जुलाई',
    'अगस्त',
    'सितंबर',
    'अक्टूबर',
    'नवंबर',
    'दिसंबर',
  ];

  /// Converts English digits into Nepali Devanagari numerals.
  static String toDevanagariDigits(String input) {
    const enDigits = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
    const neDigits = ['०', '१', '२', '३', '४', '५', '६', '७', '८', '९'];
    var output = input;
    for (var i = 0; i < 10; i++) {
      output = output.replaceAll(enDigits[i], neDigits[i]);
    }
    return output;
  }

  /// Formats time in 12-hour format (e.g. "3:45 PM" or "३:४५ अपराह्न").
  static String formatTime(
    DateTime dt,
    AppDateScript script, {
    AppLanguage? language,
  }) {
    final hour24 = dt.hour;
    final period = hour24 >= 12 ? 'PM' : 'AM';
    final hour12 = hour24 == 0 ? 12 : (hour24 > 12 ? hour24 - 12 : hour24);
    final minuteStr = dt.minute.toString().padLeft(2, '0');
    final raw = '$hour12:$minuteStr $period';
    final effectiveLanguage =
        language ??
        (script == AppDateScript.nepali
            ? AppLanguage.nepali
            : AppLanguage.english);
    if (script == AppDateScript.nepali ||
        effectiveLanguage != AppLanguage.english) {
      return toDevanagariDigits(raw);
    }
    return raw;
  }

  /// Formats a complete [FormattedDateTime] containing both BS and AD details.
  /// When [language] is supplied (or deduced from context), weekday and month names
  /// align precisely with the seeker's chosen language (English, Nepali, Hindi).
  static FormattedDateTime formatNow({
    DateTime? dateTime,
    required AppDateScript script,
    AppLanguage? language,
  }) {
    final effectiveLanguage =
        language ??
        (script == AppDateScript.nepali
            ? AppLanguage.nepali
            : AppLanguage.english);
    final dt = dateTime ?? DateTime.now();
    final nepaliDt = dt.toNepaliDateTime();

    final timeStr = formatTime(dt, script, language: effectiveLanguage);

    // Weekday
    final weekdayIdx = dt.weekday - 1; // 1 = Monday (index 0)
    final weekdayStr = switch (effectiveLanguage) {
      AppLanguage.english => _enWeekdays[weekdayIdx],
      AppLanguage.hindi => _hiWeekdays[weekdayIdx],
      AppLanguage.nepali => _neWeekdays[weekdayIdx],
    };

    // Bikram Sambat (BS) date
    String bsDateStr;
    try {
      final bsLang =
          script == AppDateScript.nepali ||
              effectiveLanguage != AppLanguage.english
          ? Language.nepali
          : Language.english;
      final bsFormatted = NepaliDateFormat('d MMMM y', bsLang).format(nepaliDt);
      bsDateStr =
          script == AppDateScript.nepali ||
              effectiveLanguage != AppLanguage.english
          ? '$bsFormatted वि.सं.'
          : '$bsFormatted BS';
    } catch (_) {
      bsDateStr =
          script == AppDateScript.nepali ||
              effectiveLanguage != AppLanguage.english
          ? '${toDevanagariDigits("${nepaliDt.day}")} ${toDevanagariDigits("${nepaliDt.year}")} वि.सं.'
          : '${nepaliDt.day} BS';
    }

    // Gregorian (AD) date
    String adDateStr;
    if (script == AppDateScript.nepali ||
        effectiveLanguage != AppLanguage.english) {
      final dayNe = toDevanagariDigits(dt.day.toString());
      final monthNe = effectiveLanguage == AppLanguage.hindi
          ? _hiAdMonths[dt.month - 1]
          : _neAdMonths[dt.month - 1];
      final yearNe = toDevanagariDigits(dt.year.toString());
      adDateStr = '$dayNe $monthNe $yearNe ई.सं.';
    } else {
      final monthEn = _enMonths[dt.month - 1];
      adDateStr = '${dt.day} $monthEn ${dt.year} AD';
    }

    // Minimal combined string:
    // e.g. "3:45 PM · Tue, 11 Kartik 2083 BS / 27 Oct 2026 AD"
    final shortWeekday = switch (effectiveLanguage) {
      AppLanguage.english => _enWeekdaysShort[weekdayIdx],
      AppLanguage.hindi => _hiWeekdaysShort[weekdayIdx],
      AppLanguage.nepali => _neWeekdaysShort[weekdayIdx],
    };
    final combinedMinimalStr =
        '$timeStr · $shortWeekday, $bsDateStr / $adDateStr';

    return FormattedDateTime(
      timeStr: timeStr,
      weekdayStr: weekdayStr,
      bsDateStr: bsDateStr,
      adDateStr: adDateStr,
      combinedMinimalStr: combinedMinimalStr,
    );
  }

  /// Formats short date for the 7-day daily check-in card
  /// e.g. "Oct 27" / "Kartik 11" (English) or "११ कात्तिक" (Nepali).
  static String formatShortDayDate(
    DateTime dt,
    AppDateScript script, {
    AppLanguage? language,
  }) {
    try {
      final nepaliDt = dt.toNepaliDateTime();
      if (script == AppDateScript.nepali) {
        final bsLang = Language.nepali;
        return NepaliDateFormat('d MMMM', bsLang).format(nepaliDt);
      } else {
        final month = _enMonths[dt.month - 1];
        return '$month ${dt.day}';
      }
    } catch (_) {
      return '${dt.month}/${dt.day}';
    }
  }

  /// Formats day label for the 7-day check-in, e.g. "Day 1", "Today" or "दिन १", "आज".
  static String formatDayLabel({
    required int dayNumber,
    required bool isToday,
    required AppDateScript script,
    AppLanguage? language,
  }) {
    final effectiveLanguage =
        language ??
        (script == AppDateScript.nepali
            ? AppLanguage.nepali
            : AppLanguage.english);
    if (script == AppDateScript.nepali) {
      if (isToday) return 'आज';
      return 'दिन ${toDevanagariDigits("$dayNumber")}';
    } else {
      if (isToday) {
        return effectiveLanguage == AppLanguage.english ? 'Today' : 'आज';
      }
      return 'Day $dayNumber';
    }
  }
}
