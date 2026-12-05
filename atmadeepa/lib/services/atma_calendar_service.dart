import 'dart:math' as math;

import 'package:nepali_utils/nepali_utils.dart';

import '../app_localizations.dart';
import 'nepali_date_service.dart';

/// Supported primary grid systems in AtmaDeepa Calendar.
enum CalendarSystemView { bs, ad, ns }

/// Cultural region preference for calendar occasions, Home highlights & reminders.
enum CulturalRegion {
  india('INDIA', 'India', 'भारत', 'भारत'),
  nepal('NEPAL', 'Nepal', 'नेपाल', 'नेपाल'),
  universal('UNIVERSAL', 'Universal', 'विश्वव्यापी', 'सार्वभौमिक');

  const CulturalRegion(this.code, this.labelEn, this.labelNe, this.labelHi);

  final String code;
  final String labelEn;
  final String labelNe;
  final String labelHi;

  String labelFor(AppLanguage lang) => switch (lang) {
    AppLanguage.english => labelEn,
    AppLanguage.nepali => labelNe,
    AppLanguage.hindi => labelHi,
  };

  /// Whether an event tagged with [eventRegion] (`NEPAL`, `INDIA`, `BOTH`, `UNIVERSAL`)
  /// should be shown to a seeker in this cultural region.
  bool matchesEventRegion(String eventRegion) {
    final normalized = eventRegion.trim().toUpperCase();
    if (normalized == 'UNIVERSAL') return true;
    return switch (this) {
      CulturalRegion.nepal => normalized == 'NEPAL' || normalized == 'BOTH',
      CulturalRegion.india => normalized == 'INDIA' || normalized == 'BOTH',
      CulturalRegion.universal => false,
    };
  }

  static CulturalRegion fromCode(String? raw) {
    final upper = (raw ?? '').trim().toUpperCase();
    return CulturalRegion.values.firstWhere(
      (r) => r.code == upper,
      orElse: () => CulturalRegion.nepal,
    );
  }
}

/// Lunar fortnight (Paksha).
enum LunarPaksha {
  shukla('SHUKLA', 'Shukla', 'शुक्ल', 'Thwa', 'थ्व'),
  krishna('KRISHNA', 'Krishna', 'कृष्ण', 'Ga', 'गा');

  const LunarPaksha(
    this.code,
    this.labelEn,
    this.labelDeva,
    this.nsEn,
    this.nsDeva,
  );

  final String code;
  final String labelEn;
  final String labelDeva;
  final String nsEn;
  final String nsDeva;
}

/// Complete Nepal Sambat date representation (both English & Devanagari).
class NepalSambatDate {
  const NepalSambatDate({
    required this.year,
    required this.monthIndex,
    required this.paksha,
    required this.tithi,
    required this.isAdhika,
  });

  /// Nepal Sambat year (e.g. 1147)
  final int year;

  /// 1..12 (1 = Kachhala, 2 = Thinla, ..., 12 = Kaula)
  final int monthIndex;

  /// Thwa (Shukla) or Ga (Krishna)
  final LunarPaksha paksha;

  /// Lunar day 1..15 (15 Thwa = Punhi, 15 Ga = Aamai)
  final int tithi;

  /// True when an intercalary month (Anala / Adhika Maas) occurs
  final bool isAdhika;

  static const List<String> monthsEn = [
    'Kachhala',
    'Thinla',
    'Pohela',
    'Silla',
    'Chilla',
    'Chaula',
    'Bachhala',
    'Tachhala',
    'Dilla',
    'Gunla',
    'Yanla',
    'Kaula',
  ];

  static const List<String> monthsDeva = [
    'कछला',
    'थिंला',
    'पोहेला',
    'सिल्ला',
    'चिल्ला',
    'चौला',
    'बछला',
    'तछला',
    'दिल्ला',
    'गुंला',
    'ञंला',
    'कौला',
  ];

  String get monthEn => isAdhika
      ? 'Anala (${monthsEn[monthIndex - 1]})'
      : monthsEn[monthIndex - 1];

  String get monthDeva => isAdhika
      ? 'अनाला (${monthsDeva[monthIndex - 1]})'
      : monthsDeva[monthIndex - 1];

  String get dayLabelEn {
    if (tithi == 15) {
      return paksha == LunarPaksha.shukla ? 'Punhi' : 'Aamai';
    }
    return '$tithi';
  }

  String get dayLabelDeva {
    if (tithi == 15) {
      return paksha == LunarPaksha.shukla ? 'पुन्हि' : 'आमै';
    }
    return NepaliDateService.toDevanagariDigits('$tithi');
  }

  /// e.g. "NS 1147 Kachhala Ga 5" or "NS 1147 Kachhala Thwa Punhi"
  String get formattedEn => 'NS $year $monthEn ${paksha.nsEn} $dayLabelEn';

  /// e.g. "ने.सं. ११४७ कछला गा ५"
  String get formattedDeva =>
      'ने.सं. ${NepaliDateService.toDevanagariDigits('$year')} $monthDeva ${paksha.nsDeva} $dayLabelDeva';

  /// Compact form for header badges: "NS 1147 Kachhala" / "ने.सं. ११४७ कछला"
  String get shortEn => 'NS $year $monthEn';
  String get shortDeva =>
      'ने.सं. ${NepaliDateService.toDevanagariDigits('$year')} $monthDeva';
}

/// Complete Lunar Panchang snapshot at true Kathmandu sunrise for any Gregorian date.
class LunarDayInfo {
  const LunarDayInfo({
    required this.amantaMonth,
    required this.purnimantaMonth,
    required this.paksha,
    required this.tithi,
    required this.isAdhika,
    required this.moonIllumination,
    required this.elongationDeg,
    this.sunriseNptMinutes = 390,
    this.tithiEndNptMinutes,
  });

  /// 1..12: 1=Chaitra, 2=Vaishakha, ..., 8=Kartika, ..., 12=Phalguna
  final int amantaMonth;

  /// 1..12: North India / Nepal BS Panchang month (shifts during Krishna Paksha)
  final int purnimantaMonth;

  final LunarPaksha paksha;

  /// 1..15 (15 in Shukla = Purnima, 15 in Krishna = Amavasya)
  final int tithi;

  final bool isAdhika;

  /// 0.0 (New Moon) to 1.0 (Full Moon)
  final double moonIllumination;

  /// 0..360° angular separation (Moon - Sun) at true Kathmandu sunrise
  final double elongationDeg;

  /// Exact astronomical Kathmandu sunrise in minutes from midnight NPT (UTC+5:45)
  final int sunriseNptMinutes;

  /// Approximate time (minutes from midnight NPT) when current tithi ends.
  /// Values >= 1440 indicate the tithi continues into tomorrow (subtract 1440).
  final int? tithiEndNptMinutes;

  static String formatMinutesNpt(int minutes, {bool devanagari = false}) {
    final m = minutes.clamp(0, 1439);
    final h24 = m ~/ 60;
    final min = m % 60;
    final period = h24 >= 12 ? 'PM' : 'AM';
    final h12 = h24 == 0 ? 12 : (h24 > 12 ? h24 - 12 : h24);
    final raw = '$h12:${min.toString().padLeft(2, '0')} $period';
    return devanagari ? NepaliDateService.toDevanagariDigits(raw) : raw;
  }

  static const List<String> lunarMonthsEn = [
    'Chaitra',
    'Vaishakha',
    'Jyeshtha',
    'Ashadha',
    'Shravana',
    'Bhadrapada',
    'Ashwin',
    'Kartika',
    'Margashirsha',
    'Pausha',
    'Magha',
    'Phalguna',
  ];

  static const List<String> lunarMonthsDeva = [
    'चैत्र',
    'वैशाख',
    'ज्येष्ठ',
    'आषाढ',
    'श्रावण',
    'भाद्रपद',
    'आश्विन',
    'कार्तिक',
    'मार्गशीर्ष',
    'पौष',
    'माघ',
    'फाल्गुन',
  ];

  static const List<String> tithiNamesEn = [
    'Pratipada',
    'Dwitiya',
    'Tritiya',
    'Chaturthi',
    'Panchami',
    'Shashthi',
    'Saptami',
    'Ashtami',
    'Navami',
    'Dashami',
    'Ekadashi',
    'Dwadashi',
    'Trayodashi',
    'Chaturdashi',
    'Purnima',
  ];

  static const List<String> tithiNamesDeva = [
    'प्रतिपदा',
    'द्वितीया',
    'तृतीया',
    'चतुर्थी',
    'पञ्चमी',
    'षष्ठी',
    'सप्तमी',
    'अष्टमी',
    'नवमी',
    'दशमी',
    'एकादशी',
    'द्वादशी',
    'त्रयोदशी',
    'चतुर्दशी',
    'पूर्णिमा',
  ];

  String get tithiNameEn {
    if (tithi == 15 && paksha == LunarPaksha.krishna) return 'Amavasya';
    return tithiNamesEn[(tithi - 1).clamp(0, 14)];
  }

  String get tithiNameDeva {
    if (tithi == 15 && paksha == LunarPaksha.krishna) return 'औँसी (अमावस्या)';
    return tithiNamesDeva[(tithi - 1).clamp(0, 14)];
  }

  String get tithiShortDeva {
    if (tithi == 15 && paksha == LunarPaksha.krishna) return 'औँसी';
    return tithiNamesDeva[(tithi - 1).clamp(0, 14)];
  }

  String get purnimantaMonthEn =>
      '${isAdhika ? 'Adhika ' : ''}${lunarMonthsEn[(purnimantaMonth - 1).clamp(0, 11)]}';

  String get purnimantaMonthDeva =>
      '${isAdhika ? 'अधिक ' : ''}${lunarMonthsDeva[(purnimantaMonth - 1).clamp(0, 11)]}';

  String get fullLabelEn => '$purnimantaMonthEn ${paksha.labelEn} $tithiNameEn';

  String get fullLabelDeva =>
      '$purnimantaMonthDeva ${paksha.labelDeva} $tithiShortDeva';

  String get moonPhaseEmoji {
    final deg = elongationDeg % 360.0;
    if (deg < 12 || deg >= 348) return '🌑';
    if (deg < 78) return '🌒';
    if (deg < 102) return '🌓';
    if (deg < 168) return '🌔';
    if (deg < 192) return '🌕';
    if (deg < 258) return '🌖';
    if (deg < 282) return '🌗';
    return '🌘';
  }
}

/// Unified multi-calendar snapshot for a single civil date (AD + BS + NS + Lunar).
class AtmaDateSnapshot {
  const AtmaDateSnapshot({
    required this.ad,
    required this.bs,
    required this.ns,
    required this.lunar,
  });

  final DateTime ad;
  final NepaliDateTime bs;
  final NepalSambatDate ns;
  final LunarDayInfo lunar;

  String get isoDate =>
      '${ad.year.toString().padLeft(4, '0')}-${ad.month.toString().padLeft(2, '0')}-${ad.day.toString().padLeft(2, '0')}';

  String formatBs(AppLanguage lang) {
    final bsLang = lang == AppLanguage.english
        ? Language.english
        : Language.nepali;
    try {
      final formatted = NepaliDateFormat('d MMMM y', bsLang).format(bs);
      return lang == AppLanguage.english
          ? '$formatted BS'
          : '$formatted वि.सं.';
    } catch (_) {
      return lang == AppLanguage.english
          ? '${bs.day}/${bs.month}/${bs.year} BS'
          : '${NepaliDateService.toDevanagariDigits('${bs.day}/${bs.month}/${bs.year}')} वि.सं.';
    }
  }

  String formatAd(AppLanguage lang) {
    final formatted = NepaliDateService.formatNow(
      dateTime: ad,
      script: lang == AppLanguage.english
          ? AppDateScript.english
          : AppDateScript.nepali,
      language: lang,
    );
    return formatted.adDateStr;
  }

  String weekday(AppLanguage lang) {
    final formatted = NepaliDateService.formatNow(
      dateTime: ad,
      script: lang == AppLanguage.english
          ? AppDateScript.english
          : AppDateScript.nepali,
      language: lang,
    );
    return formatted.weekdayStr;
  }
}

/// Pure-Dart multi-calendar engine computing:
/// - Gregorian (AD)
/// - Bikram Sambat (BS) via `nepali_utils`
/// - Astronomical Lunar Panchang (Tithi, Paksha, Lunar Month, Moon Phase)
/// - Nepal Sambat (NS) in both English and Devanagari
class AtmaCalendarService {
  AtmaCalendarService._();

  static const double _deg2rad = math.pi / 180.0;
  static const double _synodicMonth = 29.530588853;
  static final Map<int, AtmaDateSnapshot> _cache = {};

  static DateTime dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  static AtmaDateSnapshot snapshotFor(DateTime date) {
    final key = (date.year * 512) + (date.month * 32) + date.day;
    final cached = _cache[key];
    if (cached != null) return cached;

    final clean = dateOnly(date);
    final bs = _adToBs(clean);
    final lunar = _computeLunarDay(clean);
    final ns = _computeNepalSambat(clean, lunar);
    final snap = AtmaDateSnapshot(ad: clean, bs: bs, ns: ns, lunar: lunar);
    if (_cache.length > 900) _cache.clear();
    _cache[key] = snap;
    return snap;
  }

  /// Timezone-safe AD -> BS conversion that compensates for `nepali_utils`'s
  /// +1 day offset quirk on Windows when the host timezone is Nepal Time (+05:45).
  static NepaliDateTime _adToBs(DateTime clean) {
    var bs = clean.toNepaliDateTime();
    for (var i = 0; i < 2; i++) {
      final backAd = dateOnly(bs.toDateTime());
      final diff = backAd.difference(clean).inDays;
      if (diff == 0) break;
      bs = _stepBsDays(bs, -diff);
    }
    return bs;
  }

  static NepaliDateTime _stepBsDays(NepaliDateTime bs, int delta) {
    var y = bs.year;
    var m = bs.month;
    var d = bs.day + delta;
    while (d < 1) {
      m -= 1;
      if (m < 1) {
        m = 12;
        y -= 1;
      }
      d += NepaliDateTime(y, m, 1).totalDays;
    }
    while (d > NepaliDateTime(y, m, 1).totalDays) {
      d -= NepaliDateTime(y, m, 1).totalDays;
      m += 1;
      if (m > 12) {
        m = 1;
        y += 1;
      }
    }
    return NepaliDateTime(y, m, d);
  }

  /// Returns all days in a Bikram Sambat month.
  static List<AtmaDateSnapshot> daysInBsMonth(int bsYear, int bsMonth) {
    final firstBs = NepaliDateTime(bsYear, bsMonth, 1);
    final total = firstBs.totalDays;
    return List.generate(total, (i) {
      final bsDay = NepaliDateTime(bsYear, bsMonth, i + 1);
      return snapshotFor(bsDay.toDateTime());
    });
  }

  /// Returns all days in a Gregorian month.
  static List<AtmaDateSnapshot> daysInAdMonth(int adYear, int adMonth) {
    final total = DateTime(adYear, adMonth + 1, 0).day;
    return List.generate(
      total,
      (i) => snapshotFor(DateTime(adYear, adMonth, i + 1)),
    );
  }

  /// Returns all civil days belonging to the Nepal Sambat month containing [anchor].
  static List<AtmaDateSnapshot> daysInNsMonthAround(DateTime anchor) {
    final target = snapshotFor(anchor);
    final targetYear = target.ns.year;
    final targetMonth = target.ns.monthIndex;
    final targetAdhika = target.ns.isAdhika;

    // Walk backward to find the first civil day of this NS month
    var start = target.ad;
    for (var i = 0; i < 34; i++) {
      final prev = start.subtract(const Duration(days: 1));
      final pSnap = snapshotFor(prev);
      if (pSnap.ns.year == targetYear &&
          pSnap.ns.monthIndex == targetMonth &&
          pSnap.ns.isAdhika == targetAdhika) {
        start = prev;
      } else {
        break;
      }
    }

    final result = <AtmaDateSnapshot>[];
    var cursor = start;
    for (var i = 0; i < 34; i++) {
      final cSnap = snapshotFor(cursor);
      if (cSnap.ns.year == targetYear &&
          cSnap.ns.monthIndex == targetMonth &&
          cSnap.ns.isAdhika == targetAdhika) {
        result.add(cSnap);
        cursor = cursor.add(const Duration(days: 1));
      } else {
        break;
      }
    }
    return result;
  }

  /// Step forward or backward by one Nepal Sambat lunar month from [anchor].
  static DateTime shiftNsMonth(DateTime anchor, int deltaMonths) {
    final currentDays = daysInNsMonthAround(anchor);
    if (currentDays.isEmpty) {
      return anchor.add(Duration(days: deltaMonths * 30));
    }
    if (deltaMonths > 0) {
      return currentDays.last.ad.add(const Duration(days: 2));
    } else if (deltaMonths < 0) {
      return currentDays.first.ad.subtract(const Duration(days: 2));
    }
    return anchor;
  }

  static String bsMonthName(int bsMonth, AppLanguage lang) {
    const en = [
      'Baisakh',
      'Jestha',
      'Ashadh',
      'Shrawan',
      'Bhadra',
      'Ashwin',
      'Kartik',
      'Mangsir',
      'Poush',
      'Magh',
      'Falgun',
      'Chaitra',
    ];
    const deva = [
      'वैशाख',
      'जेठ',
      'असार',
      'साउन',
      'भदौ',
      'असोज',
      'कात्तिक',
      'मङ्सिर',
      'पुस',
      'माघ',
      'फागुन',
      'चैत',
    ];
    final idx = (bsMonth - 1).clamp(0, 11);
    return lang == AppLanguage.english ? en[idx] : deva[idx];
  }

  static String adMonthName(int adMonth, AppLanguage lang) {
    const en = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    const ne = [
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
    const hi = [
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
    final idx = (adMonth - 1).clamp(0, 11);
    return switch (lang) {
      AppLanguage.english => en[idx],
      AppLanguage.nepali => ne[idx],
      AppLanguage.hindi => hi[idx],
    };
  }

  // ---------------------------------------------------------------------------
  // Astronomical Panchang Engine (Kathmandu True Sunrise + Meeus Ch. 25 & 47)
  // Aligned with Nepal Panchanga Nirnayak Bikas Samiti (Udaya Tithi at 27.7172°N, 85.3240°E)
  // ---------------------------------------------------------------------------

  static const double _kathmanduLat = 27.7172;
  static const double _kathmanduLon = 85.3240;
  static const double _nptOffsetHours = 5.75; // UTC+5:45

  /// Base Julian Day at 00:00 UTC for civil date [d].
  static double _julianDayAtUtcMidnight(DateTime d) {
    var y = d.year;
    var m = d.month;
    if (m <= 2) {
      y -= 1;
      m += 12;
    }
    final a = (y / 100).floor();
    final b = 2 - a + (a / 4).floor();
    return (365.25 * (y + 4716)).floor() +
        (30.6001 * (m + 1)).floor() +
        d.day +
        b -
        1524.5;
  }

  /// Computes exact astronomical sunrise time in UTC hours for Kathmandu
  /// (solar altitude -0.833° for refraction + semi-diameter).
  static ({double jdSunrise, int sunriseNptMinutes}) _kathmanduSunrise(
    DateTime d,
  ) {
    final jd0 = _julianDayAtUtcMidnight(d);
    final jdNoon = jd0 + 0.5 - (_kathmanduLon / 360.0);
    final t = (jdNoon - 2451545.0) / 36525.0;

    final l0 = _norm360(280.46646 + 36000.76983 * t + 0.0003032 * t * t);
    final m = _norm360(357.52911 + 35999.05029 * t - 0.0001537 * t * t);
    final e = 0.016708634 - 0.000042037 * t - 0.0000001267 * t * t;
    final mRad = m * _deg2rad;
    final c =
        (1.914602 - 0.004817 * t - 0.000014 * t * t) * math.sin(mRad) +
        (0.019993 - 0.000101 * t) * math.sin(2 * mRad) +
        0.000289 * math.sin(3 * mRad);
    final sunTrueLon = _norm360(l0 + c);
    final omega = 125.04 - 1934.136 * t;
    final lambda = sunTrueLon - 0.00569 - 0.00478 * math.sin(omega * _deg2rad);
    final eps0 =
        23.0 +
        (26.0 +
                ((21.448 - t * (46.815 + t * (0.00059 - t * 0.001813))) /
                    60.0)) /
            60.0;
    final eps = eps0 + 0.00256 * math.cos(omega * _deg2rad);
    final epsRad = eps * _deg2rad;

    final sinDec = math.sin(epsRad) * math.sin(lambda * _deg2rad);
    final decRad = math.asin(sinDec.clamp(-1.0, 1.0));

    final yVar = math.tan(epsRad / 2.0) * math.tan(epsRad / 2.0);
    final l0Rad = l0 * _deg2rad;
    final eqTimeRad =
        yVar * math.sin(2 * l0Rad) -
        2 * e * math.sin(mRad) +
        4 * e * yVar * math.sin(mRad) * math.cos(2 * l0Rad) -
        0.5 * yVar * yVar * math.sin(4 * l0Rad) -
        1.25 * e * e * math.sin(2 * mRad);
    final eqTimeMinutes = 4.0 * (eqTimeRad / _deg2rad);

    final latRad = _kathmanduLat * _deg2rad;
    final cosH0 =
        (math.cos(90.833 * _deg2rad) / (math.cos(latRad) * math.cos(decRad))) -
        math.tan(latRad) * math.tan(decRad);
    final h0Deg = math.acos(cosH0.clamp(-1.0, 1.0)) / _deg2rad;

    final sunriseUtcMinutes =
        720.0 - 4.0 * (_kathmanduLon + h0Deg) - eqTimeMinutes;
    final sunriseNptMinutes = (sunriseUtcMinutes + _nptOffsetHours * 60.0)
        .round();
    final jdSunrise = jd0 + (sunriseUtcMinutes / 1440.0);
    return (jdSunrise: jdSunrise, sunriseNptMinutes: sunriseNptMinutes);
  }

  static double _norm360(double deg) {
    var v = deg % 360.0;
    if (v < 0) v += 360.0;
    return v;
  }

  // ---------------------------------------------------------------------------
  // Authentic Surya Siddhanta Panchang Engine
  // Aligned with Nepal Panchanga Nirnayak Bikas Samiti (nepalipatro.com.np / hamropatro.com)
  // - Kaliyuga Epoch: Feb 18, 3102 BCE 00:00 Ujjain LMT (JD 588465.5 - 75.768/360)
  // - True Kathmandu Sunrise: 27.7172° N, 85.3240° E (NPT = UTC+5:45)
  // ---------------------------------------------------------------------------

  static const double _kaliEpochJd = 588465.5 - (75.768 / 360.0);
  static const double _mahayugaDays = 1577917828.0;
  static const double _sunRevPerMahayuga = 4320000.0;
  static const double _moonRevPerMahayuga = 57753336.0;
  static const double _moonApogeeRevPerMahayuga = 488203.0;
  static const double _sunApogeeDeg = 77.283333; // 77°17'

  /// Surya Siddhanta True Sidereal (Nirayana) Solar Longitude (degrees).
  static double _sunLongitude(double jd) {
    final ahargana = jd - _kaliEpochJd;
    final sunMean = _norm360(
      (ahargana * _sunRevPerMahayuga / _mahayugaDays) * 360.0,
    );
    final anomRad = _norm360(sunMean - _sunApogeeDeg) * _deg2rad;
    final epi = 14.0 - (1.0 / 3.0) * math.sin(anomRad).abs();
    final manda =
        -(math.asin((math.sin(anomRad) * epi / 360.0).clamp(-1.0, 1.0)) /
            _deg2rad);
    return _norm360(sunMean + manda);
  }

  /// Surya Siddhanta True Sidereal (Nirayana) Lunar Longitude (degrees).
  static double _moonLongitude(double jd) {
    final ahargana = jd - _kaliEpochJd;
    final moonMean = _norm360(
      (ahargana * _moonRevPerMahayuga / _mahayugaDays) * 360.0,
    );
    final moonApogee = _norm360(
      90.0 + (ahargana * _moonApogeeRevPerMahayuga / _mahayugaDays) * 360.0,
    );
    final anomRad = _norm360(moonMean - moonApogee) * _deg2rad;
    final epi = 32.0 - (1.0 / 3.0) * math.sin(anomRad).abs();
    final manda =
        -(math.asin((math.sin(anomRad) * epi / 360.0).clamp(-1.0, 1.0)) /
            _deg2rad);
    return _norm360(moonMean + manda);
  }

  /// Signed elongation (Moon - Sun) in (-180, 180].
  static double _signedElongation(double jd) {
    var diff = _norm360(_moonLongitude(jd) - _sunLongitude(jd));
    if (diff > 180.0) diff -= 360.0;
    return diff;
  }

  /// Finds the exact Julian Day of the previous New Moon before or at [jd].
  static double _previousNewMoonJd(double jd) {
    final elong = _norm360(_moonLongitude(jd) - _sunLongitude(jd));
    var guess = jd - (elong / 360.0) * _synodicMonth;
    for (var i = 0; i < 6; i++) {
      final err = _signedElongation(guess);
      if (err.abs() < 1e-4) break;
      guess -= (err / 360.0) * _synodicMonth;
    }
    return guess;
  }

  /// Finds the exact Julian Day of the next New Moon after [prevNewMoonJd].
  static double _nextNewMoonJd(double prevNewMoonJd) {
    var guess = prevNewMoonJd + _synodicMonth;
    for (var i = 0; i < 6; i++) {
      final err = _signedElongation(guess);
      if (err.abs() < 1e-4) break;
      guess -= (err / 360.0) * _synodicMonth;
    }
    return guess;
  }

  /// Solar Rashi (0 = Mesha .. 11 = Meena) directly from Surya Siddhanta Nirayana Sun.
  static int _siderealSolarRashi(double jd) {
    return (_sunLongitude(jd) / 30.0).floor() % 12;
  }

  static LunarDayInfo _computeLunarDay(DateTime date) {
    final sr = _kathmanduSunrise(date);
    final jd = sr.jdSunrise;
    final sun = _sunLongitude(jd);
    final moon = _moonLongitude(jd);
    final elong = _norm360(moon - sun);

    final tithiIdx = (elong / 12.0).floor().clamp(0, 29);
    final paksha = tithiIdx < 15 ? LunarPaksha.shukla : LunarPaksha.krishna;
    final tithi = (tithiIdx % 15) + 1;

    // Estimate exact NPT minute when current tithi ends (if before midnight NPT)
    int? tithiEndNptMinutes;
    final nextBoundaryDeg = (tithiIdx + 1) * 12.0;
    final degRemaining = nextBoundaryDeg - elong;
    final elongPlus6h = _norm360(
      _moonLongitude(jd + 0.25) - _sunLongitude(jd + 0.25),
    );
    var ratePerDay = (elongPlus6h - elong) * 4.0;
    if (ratePerDay < 0) ratePerDay += 360.0 * 4.0;
    if (ratePerDay > 5.0 && ratePerDay < 20.0) {
      final hoursToEnd = (degRemaining / ratePerDay) * 24.0;
      final endMin = sr.sunriseNptMinutes + (hoursToEnd * 60.0).round();
      if (endMin > sr.sunriseNptMinutes) {
        tithiEndNptMinutes = endMin;
      }
    }

    final prevNm = _previousNewMoonJd(jd);
    final nextNm = _nextNewMoonJd(prevNm);
    final prevRashi = _siderealSolarRashi(prevNm);
    final nextRashi = _siderealSolarRashi(nextNm);

    // Amanta lunar month: New Moon in Meena (11) -> Chaitra (1), Mesha (0) -> Vaishakha (2), ...
    final amantaMonth = ((prevRashi + 1) % 12) + 1;
    final isAdhika = prevRashi == nextRashi;

    // Purnimanta shifts ahead by 1 month during Krishna Paksha (except in Adhika)
    final purnimantaMonth = (paksha == LunarPaksha.krishna && !isAdhika)
        ? (amantaMonth % 12) + 1
        : amantaMonth;

    final illumination = (1.0 - math.cos(elong * _deg2rad)) / 2.0;

    return LunarDayInfo(
      amantaMonth: amantaMonth,
      purnimantaMonth: purnimantaMonth,
      paksha: paksha,
      tithi: tithi,
      isAdhika: isAdhika,
      moonIllumination: illumination,
      elongationDeg: elong,
      sunriseNptMinutes: sr.sunriseNptMinutes,
      tithiEndNptMinutes: tithiEndNptMinutes,
    );
  }

  static NepalSambatDate _computeNepalSambat(
    DateTime date,
    LunarDayInfo lunar,
  ) {
    // Amanta Kartika (8) = NS Month 1 (Kachhala)
    // Mapping: amanta 8->1, 9->2, 10->3, 11->4, 12->5, 1->6, 2->7, 3->8, 4->9, 5->10, 6->11, 7->12
    final nsMonth = ((lunar.amantaMonth - 8) % 12 + 12) % 12 + 1;

    // NS Year transitions on Kachhala Thwa 1 (around Oct/Nov).
    // If Gregorian month is Oct/Nov/Dec and we are already in Kachhala (1), Thinla (2), or Pohela (3),
    // the new NS year (AD - 879) has begun.
    final isNewNsYearInLateAd = date.month >= 10 && nsMonth <= 3;
    final nsYear = isNewNsYearInLateAd ? date.year - 879 : date.year - 880;

    return NepalSambatDate(
      year: nsYear,
      monthIndex: nsMonth,
      paksha: lunar.paksha,
      tithi: lunar.tithi,
      isAdhika: lunar.isAdhika,
    );
  }
}
