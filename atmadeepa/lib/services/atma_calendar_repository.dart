import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:drift/drift.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../app_localizations.dart';
import '../database/database.dart';
import 'atma_calendar_service.dart';
import 'nepali_date_service.dart';

/// Domain model for an AtmaDeepa Calendar Event (cultural & scriptural occasion).
class AtmaCalendarEvent {
  const AtmaCalendarEvent({
    required this.id,
    required this.titleEn,
    this.titleNe = '',
    this.titleHi = '',
    this.titleSanskrit = '',
    this.subtitleEn = '',
    this.subtitleNe = '',
    this.subtitleHi = '',
    this.descriptionEn = '',
    this.descriptionNe = '',
    this.descriptionHi = '',
    this.category = 'FESTIVAL',
    this.region = 'BOTH',
    this.dateType = 'LUNAR_TITHI',
    this.adMonth,
    this.adDay,
    this.bsMonth,
    this.bsDay,
    this.exactStartDate,
    this.exactEndDate,
    this.lunarMonth,
    this.lunarPaksha,
    this.lunarTithi,
    this.durationDays = 1,
    this.earlyReminderDays = 2,
    this.earlyReminderEn = '',
    this.earlyReminderNe = '',
    this.earlyReminderHi = '',
    this.recommendedScriptureIds = const [],
    this.recommendedVerseIds = const [],
    this.culturalNoteEn = '',
    this.culturalNoteNe = '',
    this.culturalNoteHi = '',
    this.showOnHome = true,
    this.homeHeadlineEn = '',
    this.homeHeadlineNe = '',
    this.homeHeadlineHi = '',
    this.homeCtaEn = '',
    this.homeCtaNe = '',
    this.homeCtaHi = '',
    this.notifyPhone = true,
    this.notifyInApp = true,
    this.isMajor = false,
    this.isActive = true,
    this.sortOrder = 0,
  });

  final String id;
  final String titleEn;
  final String titleNe;
  final String titleHi;
  final String titleSanskrit;
  final String subtitleEn;
  final String subtitleNe;
  final String subtitleHi;
  final String descriptionEn;
  final String descriptionNe;
  final String descriptionHi;
  final String category;
  final String region;
  final String dateType;
  final int? adMonth;
  final int? adDay;
  final int? bsMonth;
  final int? bsDay;
  final String? exactStartDate;
  final String? exactEndDate;
  final int? lunarMonth;
  final String? lunarPaksha;
  final int? lunarTithi;
  final int durationDays;
  final int earlyReminderDays;
  final String earlyReminderEn;
  final String earlyReminderNe;
  final String earlyReminderHi;
  final List<String> recommendedScriptureIds;
  final List<String> recommendedVerseIds;
  final String culturalNoteEn;
  final String culturalNoteNe;
  final String culturalNoteHi;
  final bool showOnHome;
  final String homeHeadlineEn;
  final String homeHeadlineNe;
  final String homeHeadlineHi;
  final String homeCtaEn;
  final String homeCtaNe;
  final String homeCtaHi;
  final bool notifyPhone;
  final bool notifyInApp;
  final bool isMajor;
  final bool isActive;
  final int sortOrder;

  String homeHeadlineFor(AppLanguage lang) {
    final custom = switch (lang) {
      AppLanguage.english => homeHeadlineEn,
      AppLanguage.nepali =>
        homeHeadlineNe.isNotEmpty ? homeHeadlineNe : homeHeadlineEn,
      AppLanguage.hindi =>
        homeHeadlineHi.isNotEmpty ? homeHeadlineHi : homeHeadlineEn,
    };
    return custom.isNotEmpty ? custom : subtitleFor(lang);
  }

  String homeCtaFor(AppLanguage lang) => switch (lang) {
    AppLanguage.english => homeCtaEn,
    AppLanguage.nepali => homeCtaNe.isNotEmpty ? homeCtaNe : homeCtaEn,
    AppLanguage.hindi => homeCtaHi.isNotEmpty ? homeCtaHi : homeCtaEn,
  };

  String titleFor(AppLanguage lang) => switch (lang) {
    AppLanguage.english => titleEn,
    AppLanguage.nepali => titleNe.isNotEmpty ? titleNe : titleEn,
    AppLanguage.hindi => titleHi.isNotEmpty ? titleHi : titleEn,
  };

  /// Governing calendar system: `'LUNAR'` (Tithi) or `'SOLAR'` (BS / AD).
  String get calendarSystem => dateType == 'LUNAR_TITHI' ? 'LUNAR' : 'SOLAR';
  bool get isLunar => dateType == 'LUNAR_TITHI';
  bool get isSolar => !isLunar;
  bool get isMonthlyTithi =>
      dateType == 'LUNAR_TITHI' && (lunarMonth == null || lunarMonth == 0);

  /// Standard preparation milestones before the occasion (7d, 3d, 1d) governed
  /// by [earlyReminderDays]. Day 0 (the occasion itself) is always announced.
  List<int> get reminderMilestoneDays {
    if (earlyReminderDays <= 0) return const [];
    return [
      for (final d in const [7, 3, 1])
        if (d <= earlyReminderDays) d,
    ];
  }

  /// Short human-readable label of the governing calendar system.
  String calendarGovernanceLabel(AppLanguage lang) => switch (dateType) {
    'LUNAR_TITHI' => switch (lang) {
      AppLanguage.english => 'Lunar Tithi',
      AppLanguage.nepali => 'चान्द्र तिथि',
      AppLanguage.hindi => 'चंद्र तिथि',
    },
    'FIXED_BS' => switch (lang) {
      AppLanguage.english => 'Solar BS',
      AppLanguage.nepali => 'सौर्य वि.सं.',
      AppLanguage.hindi => 'सौर वि.सं.',
    },
    _ => switch (lang) {
      AppLanguage.english => 'Solar AD',
      AppLanguage.nepali => 'सौर्य ई.सं.',
      AppLanguage.hindi => 'सौर ई.सं.',
    },
  };

  /// Clean short display name tailored for the user's cultural region and
  /// natural sentences like "Today is Maghe Sankranti" / "Today is Makar Sankranti".
  String displayNameFor(AppLanguage lang, {CulturalRegion? region}) {
    if (id == 'maghe_makar_sankranti' &&
        region == CulturalRegion.india &&
        lang == AppLanguage.english) {
      return 'Makar Sankranti';
    }
    if (id == 'janai_purnima_raksha_bandhan' &&
        region == CulturalRegion.india &&
        lang == AppLanguage.english) {
      return 'Raksha Bandhan';
    }
    if (id == 'bhai_tika_bhai_dooj' && lang == AppLanguage.english) {
      return region == CulturalRegion.india ? 'Bhai Dooj' : 'Bhai Tika';
    }
    final raw = titleFor(lang).trim();
    final sepIdx = raw.indexOf(' · ');
    return sepIdx > 0 ? raw.substring(0, sepIdx).trim() : raw;
  }

  /// Natural on-the-day headline: e.g. "Today is Maghe Sankranti", "Today is Vijaya Dashami".
  String todayAnnouncementFor(AppLanguage lang, {CulturalRegion? region}) {
    final name = displayNameFor(lang, region: region);
    return switch (lang) {
      AppLanguage.english => 'Today is $name',
      AppLanguage.nepali => 'आज $name हो',
      AppLanguage.hindi => 'आज $name है',
    };
  }

  /// Natural approaching headline: e.g. "Maghe Sankranti is approaching".
  String approachingHeadlineFor(AppLanguage lang, {CulturalRegion? region}) {
    final name = displayNameFor(lang, region: region);
    return switch (lang) {
      AppLanguage.english => '$name is approaching',
      AppLanguage.nepali => '$name नजिकिँदैछ',
      AppLanguage.hindi => '$name निकट है',
    };
  }

  /// Concise countdown label for notifications & the Home approaching badge.
  static String daysRemainingLabel(int daysUntil, AppLanguage lang) {
    final numStr = lang == AppLanguage.english
        ? '$daysUntil'
        : NepaliDateService.toDevanagariDigits('$daysUntil');
    if (daysUntil <= 0) {
      return switch (lang) {
        AppLanguage.english => 'Today',
        AppLanguage.nepali => 'आज',
        AppLanguage.hindi => 'आज',
      };
    }
    if (daysUntil == 1) {
      return switch (lang) {
        AppLanguage.english => 'Tomorrow',
        AppLanguage.nepali => 'भोलि',
        AppLanguage.hindi => 'कल',
      };
    }
    return switch (lang) {
      AppLanguage.english => '$numStr days remaining',
      AppLanguage.nepali => '$numStr दिन बाँकी',
      AppLanguage.hindi => '$numStr दिन शेष',
    };
  }

  /// Compact pill label ("7d left", "3d left", "Tomorrow") for tight spaces.
  static String compactDaysLabel(int daysUntil, AppLanguage lang) {
    final numStr = lang == AppLanguage.english
        ? '$daysUntil'
        : NepaliDateService.toDevanagariDigits('$daysUntil');
    if (daysUntil <= 0) {
      return switch (lang) {
        AppLanguage.english => 'Today',
        AppLanguage.nepali => 'आज',
        AppLanguage.hindi => 'आज',
      };
    }
    if (daysUntil == 1) {
      return switch (lang) {
        AppLanguage.english => 'Tomorrow',
        AppLanguage.nepali => 'भोलि',
        AppLanguage.hindi => 'कल',
      };
    }
    return switch (lang) {
      AppLanguage.english => '$numStr days',
      AppLanguage.nepali => '$numStr दिन',
      AppLanguage.hindi => '$numStr दिन',
    };
  }

  String subtitleFor(AppLanguage lang) => switch (lang) {
    AppLanguage.english => subtitleEn,
    AppLanguage.nepali => subtitleNe.isNotEmpty ? subtitleNe : subtitleEn,
    AppLanguage.hindi => subtitleHi.isNotEmpty ? subtitleHi : subtitleEn,
  };

  String descriptionFor(AppLanguage lang) => switch (lang) {
    AppLanguage.english => descriptionEn,
    AppLanguage.nepali =>
      descriptionNe.isNotEmpty ? descriptionNe : descriptionEn,
    AppLanguage.hindi =>
      descriptionHi.isNotEmpty ? descriptionHi : descriptionEn,
  };

  String earlyReminderFor(AppLanguage lang) => switch (lang) {
    AppLanguage.english =>
      earlyReminderEn.isNotEmpty ? earlyReminderEn : descriptionEn,
    AppLanguage.nepali =>
      earlyReminderNe.isNotEmpty ? earlyReminderNe : descriptionFor(lang),
    AppLanguage.hindi =>
      earlyReminderHi.isNotEmpty ? earlyReminderHi : descriptionFor(lang),
  };

  String culturalNoteFor(AppLanguage lang) => switch (lang) {
    AppLanguage.english => culturalNoteEn,
    AppLanguage.nepali =>
      culturalNoteNe.isNotEmpty ? culturalNoteNe : culturalNoteEn,
    AppLanguage.hindi =>
      culturalNoteHi.isNotEmpty ? culturalNoteHi : culturalNoteEn,
  };

  String regionBadge(AppLanguage lang) => switch (region) {
    'NEPAL' => switch (lang) {
      AppLanguage.english => 'Nepal',
      AppLanguage.nepali => 'नेपाल',
      AppLanguage.hindi => 'नेपाल',
    },
    'INDIA' => switch (lang) {
      AppLanguage.english => 'India',
      AppLanguage.nepali => 'भारत',
      AppLanguage.hindi => 'भारत',
    },
    'BOTH' => switch (lang) {
      AppLanguage.english => 'India & Nepal',
      AppLanguage.nepali => 'नेपाल र भारत',
      AppLanguage.hindi => 'भारत और नेपाल',
    },
    _ => switch (lang) {
      AppLanguage.english => 'Universal',
      AppLanguage.nepali => 'विश्वव्यापी',
      AppLanguage.hindi => 'सार्वभौमिक',
    },
  };

  factory AtmaCalendarEvent.fromJson(Map<String, dynamic> json) {
    List<String> parseList(dynamic raw) {
      if (raw is List) {
        return raw.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList();
      }
      if (raw is String && raw.trim().isNotEmpty) {
        try {
          final decoded = jsonDecode(raw);
          if (decoded is List) {
            return decoded.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList();
          }
        } catch (_) {
          return raw
              .split(',')
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty)
              .toList();
        }
      }
      return const [];
    }

    int? parseInt(dynamic v) {
      if (v == null || v == '') return null;
      if (v is int) return v;
      if (v is num) return v.toInt();
      return int.tryParse(v.toString());
    }

    final tr = json['translations'] is Map ? json['translations'] as Map : const {};
    final trNe = tr['ne'] is Map ? tr['ne'] as Map : const {};
    final trHi = tr['hi'] is Map ? tr['hi'] as Map : const {};

    return AtmaCalendarEvent(
      id: (json['id'] ?? '').toString(),
      titleEn: (json['titleEn'] ?? json['titleEnglish'] ?? '').toString(),
      titleNe: (json['titleNe'] ?? trNe['title'] ?? '').toString(),
      titleHi: (json['titleHi'] ?? trHi['title'] ?? '').toString(),
      titleSanskrit: (json['titleSanskrit'] ?? '').toString(),
      subtitleEn: (json['subtitleEn'] ?? '').toString(),
      subtitleNe: (json['subtitleNe'] ?? trNe['subtitle'] ?? '').toString(),
      subtitleHi: (json['subtitleHi'] ?? trHi['subtitle'] ?? '').toString(),
      descriptionEn: (json['descriptionEn'] ?? '').toString(),
      descriptionNe: (json['descriptionNe'] ?? trNe['description'] ?? '').toString(),
      descriptionHi: (json['descriptionHi'] ?? trHi['description'] ?? '').toString(),
      category: (json['category'] ?? 'FESTIVAL').toString().toUpperCase(),
      region: (json['region'] ?? 'BOTH').toString().toUpperCase(),
      dateType: (json['dateType'] ?? 'LUNAR_TITHI').toString().toUpperCase(),
      adMonth: parseInt(json['adMonth']),
      adDay: parseInt(json['adDay']),
      bsMonth: parseInt(json['bsMonth']),
      bsDay: parseInt(json['bsDay']),
      exactStartDate: json['exactStartDate']?.toString().trim().isEmpty ?? true
          ? null
          : json['exactStartDate'].toString().trim(),
      exactEndDate: json['exactEndDate']?.toString().trim().isEmpty ?? true
          ? null
          : json['exactEndDate'].toString().trim(),
      lunarMonth: parseInt(json['lunarMonth']),
      lunarPaksha: json['lunarPaksha']?.toString().trim().isEmpty ?? true
          ? null
          : json['lunarPaksha'].toString().trim().toUpperCase(),
      lunarTithi: parseInt(json['lunarTithi']),
      durationDays: (parseInt(json['durationDays']) ?? 1).clamp(1, 45),
      earlyReminderDays: (parseInt(json['earlyReminderDays']) ?? 2).clamp(0, 30),
      earlyReminderEn: (json['earlyReminderEn'] ?? '').toString(),
      earlyReminderNe:
          (json['earlyReminderNe'] ?? trNe['earlyReminder'] ?? '').toString(),
      earlyReminderHi:
          (json['earlyReminderHi'] ?? trHi['earlyReminder'] ?? '').toString(),
      recommendedScriptureIds: parseList(
        json['recommendedScriptureIds'] ?? json['recommendedScriptureIdsJson'],
      ),
      recommendedVerseIds: parseList(
        json['recommendedVerseIds'] ?? json['recommendedVerseIdsJson'],
      ),
      culturalNoteEn: (json['culturalNoteEn'] ?? '').toString(),
      culturalNoteNe:
          (json['culturalNoteNe'] ?? trNe['culturalNote'] ?? '').toString(),
      culturalNoteHi:
          (json['culturalNoteHi'] ?? trHi['culturalNote'] ?? '').toString(),
      showOnHome: json['showOnHome'] != false,
      homeHeadlineEn: (json['homeHeadlineEn'] ?? '').toString(),
      homeHeadlineNe:
          (json['homeHeadlineNe'] ?? trNe['homeHeadline'] ?? '').toString(),
      homeHeadlineHi:
          (json['homeHeadlineHi'] ?? trHi['homeHeadline'] ?? '').toString(),
      homeCtaEn: (json['homeCtaEn'] ?? '').toString(),
      homeCtaNe: (json['homeCtaNe'] ?? trNe['homeCta'] ?? '').toString(),
      homeCtaHi: (json['homeCtaHi'] ?? trHi['homeCta'] ?? '').toString(),
      notifyPhone: json['notifyPhone'] != false,
      notifyInApp: json['notifyInApp'] != false,
      isMajor: json['isMajor'] == true,
      isActive: json['isActive'] != false,
      sortOrder: parseInt(json['sortOrder']) ?? 0,
    );
  }

  factory AtmaCalendarEvent.fromDrift(CalendarEvent row) {
    List<String> decodeIds(String raw) {
      try {
        final list = jsonDecode(raw);
        if (list is List) return list.map((e) => e.toString()).toList();
      } catch (_) {}
      return const [];
    }

    return AtmaCalendarEvent(
      id: row.id,
      titleEn: row.titleEn,
      titleNe: row.titleNe,
      titleHi: row.titleHi,
      titleSanskrit: row.titleSanskrit,
      subtitleEn: row.subtitleEn,
      subtitleNe: row.subtitleNe,
      subtitleHi: row.subtitleHi,
      descriptionEn: row.descriptionEn,
      descriptionNe: row.descriptionNe,
      descriptionHi: row.descriptionHi,
      category: row.category,
      region: row.region,
      dateType: row.dateType,
      adMonth: row.adMonth,
      adDay: row.adDay,
      bsMonth: row.bsMonth,
      bsDay: row.bsDay,
      exactStartDate: row.exactStartDate,
      exactEndDate: row.exactEndDate,
      lunarMonth: row.lunarMonth,
      lunarPaksha: row.lunarPaksha,
      lunarTithi: row.lunarTithi,
      durationDays: row.durationDays,
      earlyReminderDays: row.earlyReminderDays,
      earlyReminderEn: row.earlyReminderEn,
      earlyReminderNe: row.earlyReminderNe,
      earlyReminderHi: row.earlyReminderHi,
      recommendedScriptureIds: decodeIds(row.recommendedScriptureIdsJson),
      recommendedVerseIds: decodeIds(row.recommendedVerseIdsJson),
      culturalNoteEn: row.culturalNoteEn,
      culturalNoteNe: row.culturalNoteNe,
      culturalNoteHi: row.culturalNoteHi,
      showOnHome: row.showOnHome,
      homeHeadlineEn: row.homeHeadlineEn,
      homeHeadlineNe: row.homeHeadlineNe,
      homeHeadlineHi: row.homeHeadlineHi,
      homeCtaEn: row.homeCtaEn,
      homeCtaNe: row.homeCtaNe,
      homeCtaHi: row.homeCtaHi,
      notifyPhone: row.notifyPhone,
      notifyInApp: row.notifyInApp,
      isMajor: row.isMajor,
      isActive: row.isActive,
      sortOrder: row.sortOrder,
    );
  }

  CalendarEventsCompanion toDriftCompanion() => CalendarEventsCompanion.insert(
    id: id,
    titleEn: titleEn,
    titleNe: Value(titleNe),
    titleHi: Value(titleHi),
    titleSanskrit: Value(titleSanskrit),
    subtitleEn: Value(subtitleEn),
    subtitleNe: Value(subtitleNe),
    subtitleHi: Value(subtitleHi),
    descriptionEn: Value(descriptionEn),
    descriptionNe: Value(descriptionNe),
    descriptionHi: Value(descriptionHi),
    category: Value(category),
    region: Value(region),
    dateType: Value(dateType),
    adMonth: Value(adMonth),
    adDay: Value(adDay),
    bsMonth: Value(bsMonth),
    bsDay: Value(bsDay),
    exactStartDate: Value(exactStartDate),
    exactEndDate: Value(exactEndDate),
    lunarMonth: Value(lunarMonth),
    lunarPaksha: Value(lunarPaksha),
    lunarTithi: Value(lunarTithi),
    durationDays: Value(durationDays),
    earlyReminderDays: Value(earlyReminderDays),
    earlyReminderEn: Value(earlyReminderEn),
    earlyReminderNe: Value(earlyReminderNe),
    earlyReminderHi: Value(earlyReminderHi),
    recommendedScriptureIdsJson: Value(jsonEncode(recommendedScriptureIds)),
    recommendedVerseIdsJson: Value(jsonEncode(recommendedVerseIds)),
    culturalNoteEn: Value(culturalNoteEn),
    culturalNoteNe: Value(culturalNoteNe),
    culturalNoteHi: Value(culturalNoteHi),
    showOnHome: Value(showOnHome),
    homeHeadlineEn: Value(homeHeadlineEn),
    homeHeadlineNe: Value(homeHeadlineNe),
    homeHeadlineHi: Value(homeHeadlineHi),
    homeCtaEn: Value(homeCtaEn),
    homeCtaNe: Value(homeCtaNe),
    homeCtaHi: Value(homeCtaHi),
    notifyPhone: Value(notifyPhone),
    notifyInApp: Value(notifyInApp),
    isMajor: Value(isMajor),
    isActive: Value(isActive),
    sortOrder: Value(sortOrder),
    updatedAt: Value(DateTime.now()),
  );

  /// True if this event's primary observance starts on [snap].
  bool startsOn(AtmaDateSnapshot snap) {
    if (!isActive) return false;
    switch (dateType) {
      case 'EXACT_AD':
        return exactStartDate != null && exactStartDate == snap.isoDate;
      case 'FIXED_AD':
        return adMonth == snap.ad.month && adDay == snap.ad.day;
      case 'FIXED_BS':
        return bsMonth == snap.bs.month && bsDay == snap.bs.day;
      case 'LUNAR_TITHI':
        if (lunarTithi == null) return false;
        if (snap.lunar.isAdhika) return false;
        if (snap.lunar.tithi != lunarTithi) return false;
        if (lunarPaksha != null &&
            lunarPaksha != 'ANY' &&
            snap.lunar.paksha.code != lunarPaksha) {
          return false;
        }
        if (lunarMonth != null &&
            lunarMonth != 0 &&
            snap.lunar.amantaMonth != lunarMonth) {
          return false;
        }
        // Avoid double-triggering if the same tithi spans two consecutive sunrises
        final prev = AtmaCalendarService.snapshotFor(
          snap.ad.subtract(const Duration(days: 1)),
        );
        if (prev.lunar.tithi == snap.lunar.tithi &&
            prev.lunar.paksha == snap.lunar.paksha &&
            prev.lunar.amantaMonth == snap.lunar.amantaMonth) {
          return false;
        }
        return true;
      default:
        return false;
    }
  }

  /// True if [snap] falls within this event's active observance window (start..start+durationDays-1).
  bool isActiveOn(AtmaDateSnapshot snap) {
    if (!isActive) return false;
    if (dateType == 'EXACT_AD' && exactStartDate != null) {
      final start = DateTime.tryParse(exactStartDate!);
      if (start == null) return false;
      final end = exactEndDate != null
          ? (DateTime.tryParse(exactEndDate!) ??
                start.add(Duration(days: durationDays - 1)))
          : start.add(Duration(days: durationDays - 1));
      return !snap.ad.isBefore(AtmaCalendarService.dateOnly(start)) &&
          !snap.ad.isAfter(AtmaCalendarService.dateOnly(end));
    }
    if (startsOn(snap)) return true;
    if (durationDays <= 1) return false;
    for (var offset = 1; offset < durationDays; offset++) {
      final earlier = AtmaCalendarService.snapshotFor(
        snap.ad.subtract(Duration(days: offset)),
      );
      if (startsOn(earlier)) return true;
    }
    return false;
  }

  /// Returns the 1-based day index within a multi-day observance (e.g. Day 4 of 30),
  /// or null if the event is not active on [snap].
  int? activeDayIndexOn(AtmaDateSnapshot snap) {
    if (!isActive) return null;
    if (dateType == 'EXACT_AD' && exactStartDate != null) {
      final start = DateTime.tryParse(exactStartDate!);
      if (start == null) return null;
      final cleanStart = AtmaCalendarService.dateOnly(start);
      final end = exactEndDate != null
          ? (DateTime.tryParse(exactEndDate!) ??
                cleanStart.add(Duration(days: durationDays - 1)))
          : cleanStart.add(Duration(days: durationDays - 1));
      if (snap.ad.isBefore(cleanStart) ||
          snap.ad.isAfter(AtmaCalendarService.dateOnly(end))) {
        return null;
      }
      return snap.ad.difference(cleanStart).inDays + 1;
    }
    if (startsOn(snap)) return 1;
    if (durationDays <= 1) return null;
    for (var offset = 1; offset < durationDays; offset++) {
      final earlier = AtmaCalendarService.snapshotFor(
        snap.ad.subtract(Duration(days: offset)),
      );
      if (startsOn(earlier)) return offset + 1;
    }
    return null;
  }
}

/// User-created personal calendar event (single day or multi-day range).
/// Persisted in Drift `UserCalendarEvents` table.
class AtmaUserCalendarEvent {
  const AtmaUserCalendarEvent({
    required this.id,
    required this.title,
    this.notes = '',
    this.eventType = 'PARAYANA',
    required this.startDate,
    required this.endDate,
    this.linkedScriptureId,
    this.reminderEnabled = true,
    this.earlyReminderDays = 1,
  });

  final String id;
  final String title;
  final String notes;
  final String eventType; // PARAYANA, VRATA, PUJA, SANKALPA, PERSONAL
  final String startDate; // YYYY-MM-DD
  final String endDate; // YYYY-MM-DD
  final String? linkedScriptureId;
  final bool reminderEnabled;
  final int earlyReminderDays;

  DateTime get startDateTime =>
      AtmaCalendarService.dateOnly(DateTime.parse(startDate));
  DateTime get endDateTime =>
      AtmaCalendarService.dateOnly(DateTime.parse(endDate));

  int get totalDays =>
      (endDateTime.difference(startDateTime).inDays + 1).clamp(1, 366);

  bool get isRange => totalDays > 1;

  bool isActiveOn(DateTime date) {
    final d = AtmaCalendarService.dateOnly(date);
    return !d.isBefore(startDateTime) && !d.isAfter(endDateTime);
  }

  int? activeDayIndexOn(DateTime date) {
    if (!isActiveOn(date)) return null;
    return AtmaCalendarService.dateOnly(date).difference(startDateTime).inDays +
        1;
  }

  String typeLabel(AppLanguage lang) => switch (eventType) {
    'PARAYANA' => switch (lang) {
      AppLanguage.english => 'Scripture Parayana',
      AppLanguage.nepali => 'शास्त्र पारायण',
      AppLanguage.hindi => 'शास्त्र पारायण',
    },
    'VRATA' => switch (lang) {
      AppLanguage.english => 'Vrata / Fast',
      AppLanguage.nepali => 'व्रत / उपवास',
      AppLanguage.hindi => 'व्रत / उपवास',
    },
    'PUJA' => switch (lang) {
      AppLanguage.english => 'Puja & Devotion',
      AppLanguage.nepali => 'पूजा / उपासना',
      AppLanguage.hindi => 'पूजा / उपासना',
    },
    'SANKALPA' => switch (lang) {
      AppLanguage.english => 'Sankalpa',
      AppLanguage.nepali => 'सङ्कल्प',
      AppLanguage.hindi => 'संकल्प',
    },
    _ => switch (lang) {
      AppLanguage.english => 'Personal',
      AppLanguage.nepali => 'व्यक्तिगत',
      AppLanguage.hindi => 'व्यक्तिगत',
    },
  };

  factory AtmaUserCalendarEvent.fromDrift(UserCalendarEvent row) =>
      AtmaUserCalendarEvent(
        id: row.id,
        title: row.title,
        notes: row.notes,
        eventType: row.eventType,
        startDate: row.startDate,
        endDate: row.endDate,
        linkedScriptureId: row.linkedScriptureId,
        reminderEnabled: row.reminderEnabled,
        earlyReminderDays: row.earlyReminderDays,
      );

  static AtmaUserCalendarEvent? fromJson(dynamic raw) {
    if (raw is! Map) return null;
    final id = raw['id']?.toString().trim() ?? '';
    final title = raw['title']?.toString().trim() ?? '';
    final startDate = raw['startDate']?.toString().trim() ?? '';
    final endDate = raw['endDate']?.toString().trim() ?? '';
    if (id.isEmpty ||
        title.isEmpty ||
        DateTime.tryParse(startDate) == null ||
        DateTime.tryParse(endDate) == null) {
      return null;
    }
    final linked = raw['linkedScriptureId']?.toString().trim();
    return AtmaUserCalendarEvent(
      id: id,
      title: title,
      notes: raw['notes']?.toString() ?? '',
      eventType: (raw['eventType']?.toString().trim().isNotEmpty ?? false)
          ? raw['eventType'].toString().trim()
          : 'PARAYANA',
      startDate: startDate,
      endDate: endDate,
      linkedScriptureId: (linked == null || linked.isEmpty) ? null : linked,
      reminderEnabled: raw['reminderEnabled'] is bool
          ? raw['reminderEnabled'] as bool
          : true,
      earlyReminderDays: ((raw['earlyReminderDays'] as num?)?.toInt() ?? 1)
          .clamp(0, 30),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'notes': notes,
    'eventType': eventType,
    'startDate': startDate,
    'endDate': endDate,
    if (linkedScriptureId != null && linkedScriptureId!.isNotEmpty)
      'linkedScriptureId': linkedScriptureId,
    'reminderEnabled': reminderEnabled,
    'earlyReminderDays': earlyReminderDays,
  };

  UserCalendarEventsCompanion toDriftCompanion() =>
      UserCalendarEventsCompanion.insert(
        id: id,
        title: title,
        notes: Value(notes),
        eventType: Value(eventType),
        startDate: startDate,
        endDate: endDate,
        linkedScriptureId: Value(linkedScriptureId),
        reminderEnabled: Value(reminderEnabled),
        earlyReminderDays: Value(earlyReminderDays),
        updatedAt: Value(DateTime.now()),
      );
}

/// An occurrence of an [AtmaCalendarEvent] on a resolved civil date.
class CalendarOccurrence {
  const CalendarOccurrence({
    required this.event,
    required this.date,
    required this.daysUntil,
    required this.isOngoing,
    required this.isInEarlyReminderWindow,
  });

  final AtmaCalendarEvent event;
  final AtmaDateSnapshot date;
  final int daysUntil;
  final bool isOngoing;
  final bool isInEarlyReminderWindow;
}

/// Offline-first repository for AtmaDeepa Calendar Events.
/// - Seeds rich India & Nepal cultural & scriptural occasions into Drift SQLite.
/// - Syncs live updates from Firestore (`calendar_events`) & content releases
///   managed by the owner in AtmaDeepa Scripture Studio.
class AtmaCalendarRepository {
  AtmaCalendarRepository._();
  static final AtmaCalendarRepository instance = AtmaCalendarRepository._();

  List<AtmaCalendarEvent> _events = List<AtmaCalendarEvent>.from(
    kDefaultCalendarEvents,
  );
  List<AtmaUserCalendarEvent> _userEvents = [];
  bool _initialized = false;

  List<AtmaCalendarEvent> get events =>
      _events.where((e) => e.isActive).toList(growable: false);

  /// Active events filtered by optional [region]. When [region] is null,
  /// returns all active events across every region.
  List<AtmaCalendarEvent> eventsForRegion(CulturalRegion? region) {
    if (region == null) return events;
    return _events
        .where((e) => e.isActive && region.matchesEventRegion(e.region))
        .toList(growable: false);
  }

  List<AtmaUserCalendarEvent> get userEvents => List.unmodifiable(_userEvents);

  bool get isInitialized => _initialized;

  /// Loads persisted events & user personal events from Drift (seeding defaults on first launch
  /// and merging any newly curated default occasions cleanly).
  Future<void> initialize(AppDatabase? db) async {
    if (_initialized && db == null) return;
    if (db != null) {
      try {
        final rows = await db.getAllCalendarEvents();
        if (rows.isEmpty) {
          await db.upsertCalendarEvents([
            for (final ev in kDefaultCalendarEvents) ev.toDriftCompanion(),
          ]);
          _events = List<AtmaCalendarEvent>.from(kDefaultCalendarEvents);
        } else {
          final loaded = rows.map(AtmaCalendarEvent.fromDrift).toList();
          final existingIds = loaded.map((e) => e.id).toSet();
          final missingDefaults = [
            for (final def in kDefaultCalendarEvents)
              if (!existingIds.contains(def.id)) def,
          ];
          if (missingDefaults.isNotEmpty) {
            await db.upsertCalendarEvents([
              for (final ev in missingDefaults) ev.toDriftCompanion(),
            ]);
            loaded.addAll(missingDefaults);
          }
          loaded.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
          _events = loaded;
        }
        final userRows = await db.getAllUserCalendarEvents();
        _userEvents = userRows.map(AtmaUserCalendarEvent.fromDrift).toList();
      } catch (e) {
        debugPrint('Calendar DB init fallback: $e');
        _events = List<AtmaCalendarEvent>.from(kDefaultCalendarEvents);
      }
    }
    _initialized = true;
  }

  /// Creates or updates a user's personal calendar event (1-day or date range).
  Future<void> saveUserEvent(
    AtmaUserCalendarEvent event,
    AppDatabase? db,
  ) async {
    final idx = _userEvents.indexWhere((e) => e.id == event.id);
    if (idx >= 0) {
      _userEvents[idx] = event;
    } else {
      _userEvents.add(event);
    }
    _userEvents.sort((a, b) => a.startDate.compareTo(b.startDate));
    if (db != null) {
      try {
        await db.upsertUserCalendarEvent(event.toDriftCompanion());
      } catch (e) {
        debugPrint('Save user calendar event notice: $e');
      }
    }
  }

  /// Deletes a user's personal calendar event.
  Future<void> deleteUserEvent(String id, AppDatabase? db) async {
    _userEvents.removeWhere((e) => e.id == id);
    if (db != null) {
      try {
        await db.deleteUserCalendarEvent(id);
      } catch (e) {
        debugPrint('Delete user calendar event notice: $e');
      }
    }
  }

  /// Replaces the active user calendar events from synced account state.
  Future<void> replaceUserEvents(
    List<AtmaUserCalendarEvent> events,
    AppDatabase? db,
  ) async {
    final deduped = <String, AtmaUserCalendarEvent>{};
    for (final ev in events) {
      deduped[ev.id] = ev;
    }
    final nextList = deduped.values.toList()
      ..sort((a, b) => a.startDate.compareTo(b.startDate));
    final previousIds = _userEvents.map((e) => e.id).toSet();
    final nextIds = nextList.map((e) => e.id).toSet();
    _userEvents = nextList;
    _initialized = true;
    if (db != null) {
      for (final removedId in previousIds.difference(nextIds)) {
        try {
          await db.deleteUserCalendarEvent(removedId);
        } catch (e) {
          debugPrint('Delete user calendar event notice: $e');
        }
      }
      for (final ev in nextList) {
        try {
          await db.upsertUserCalendarEvent(ev.toDriftCompanion());
        } catch (e) {
          debugPrint('Save user calendar event notice: $e');
        }
      }
    }
  }

  /// User personal events active on [date] (covers both 1-day and multi-day ranges).
  List<AtmaUserCalendarEvent> userEventsOn(DateTime date) =>
      _userEvents.where((e) => e.isActiveOn(date)).toList();

  /// User events starting today or in their early reminder window.
  List<({AtmaUserCalendarEvent event, int daysUntil, bool isOngoing})>
  upcomingUserEvents({DateTime? fromDate, int horizonDays = 30}) {
    final today = AtmaCalendarService.dateOnly(fromDate ?? DateTime.now());
    final out =
        <({AtmaUserCalendarEvent event, int daysUntil, bool isOngoing})>[];
    for (final ev in _userEvents) {
      if (ev.isActiveOn(today)) {
        out.add((event: ev, daysUntil: 0, isOngoing: true));
      } else {
        final diff = ev.startDateTime.difference(today).inDays;
        if (diff > 0 && diff <= horizonDays) {
          out.add((event: ev, daysUntil: diff, isOngoing: false));
        }
      }
    }
    out.sort((a, b) => a.daysUntil.compareTo(b.daysUntil));
    return out;
  }

  /// Returns active & approaching occasions flagged `showOnHome` for the
  /// Home page special-day block (filtered by [region], ordered cleanly:
  /// today's major festival -> today's lunar tithi -> nearest approaching event).
  List<CalendarOccurrence> homepageSpotlights({
    DateTime? date,
    CulturalRegion? region,
  }) {
    final today = AtmaCalendarService.dateOnly(date ?? DateTime.now());
    final todaySnap = AtmaCalendarService.snapshotFor(today);
    final result = <CalendarOccurrence>[];
    final seen = <String>{};

    for (final ev in eventsOn(todaySnap, region: region)) {
      if (!ev.showOnHome) continue;
      seen.add(ev.id);
      result.add(
        CalendarOccurrence(
          event: ev,
          date: todaySnap,
          daysUntil: 0,
          isOngoing: true,
          isInEarlyReminderWindow: false,
        ),
      );
    }

    for (final occ in activeEarlyReminders(fromDate: today, region: region)) {
      if (!occ.event.showOnHome || seen.contains(occ.event.id)) continue;
      seen.add(occ.event.id);
      result.add(occ);
    }
    return result;
  }

  /// Replaces/merges events coming from a Studio content release bundle.
  Future<void> applyReleaseEvents(
    List<Map<String, dynamic>> rawEvents,
    AppDatabase? db,
  ) async {
    if (rawEvents.isEmpty) return;
    final parsed = rawEvents
        .map(AtmaCalendarEvent.fromJson)
        .where((e) => e.id.isNotEmpty && e.titleEn.isNotEmpty)
        .toList();
    if (parsed.isEmpty) return;
    _events = parsed..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    if (db != null) {
      try {
        await db.replaceAllCalendarEvents([
          for (final ev in _events) ev.toDriftCompanion(),
        ]);
      } catch (e) {
        debugPrint('Calendar DB sync error: $e');
      }
    }
  }

  DateTime? _lastFirestoreSyncAt;

  /// Fetches live `calendar_events` directly from Firestore (published by Studio).
  Future<bool> syncFromFirestore(AppDatabase? db, {bool force = false}) async {
    if (Firebase.apps.isEmpty) return false;
    final now = DateTime.now();
    if (!force &&
        _lastFirestoreSyncAt != null &&
        now.difference(_lastFirestoreSyncAt!) < const Duration(minutes: 10)) {
      return false;
    }
    try {
      final snap = await FirebaseFirestore.instance
          .collection('calendar_events')
          .get(const GetOptions(source: Source.serverAndCache))
          .timeout(const Duration(seconds: 10));
      _lastFirestoreSyncAt = now;
      if (snap.docs.isEmpty) return false;
      final list = <Map<String, dynamic>>[];
      for (final doc in snap.docs) {
        final data = Map<String, dynamic>.from(doc.data());
        if (data['isDeleted'] == true) continue;
        data['id'] = doc.id;
        list.add(data);
      }
      if (list.isEmpty) return false;
      await applyReleaseEvents(list, db);
      return true;
    } catch (e) {
      debugPrint('Calendar Firestore sync notice: $e');
      return false;
    }
  }

  /// All events active on [snap] (including multi-day observances like Swasthani),
  /// optionally filtered by [region].
  List<AtmaCalendarEvent> eventsOn(
    AtmaDateSnapshot snap, {
    CulturalRegion? region,
  }) {
    final matches = eventsForRegion(region)
        .where((ev) => ev.isActiveOn(snap))
        .toList();
    matches.sort((a, b) {
      // Annual festivals/jayantis take priority over recurring monthly tithis
      if (a.isMonthlyTithi != b.isMonthlyTithi) {
        return a.isMonthlyTithi ? 1 : -1;
      }
      if (a.isMajor != b.isMajor) return a.isMajor ? -1 : 1;
      return a.sortOrder.compareTo(b.sortOrder);
    });
    return matches;
  }

  /// Upcoming occurrences within [horizonDays] from [fromDate], flagging early reminders
  /// and optionally filtering by [region].
  List<CalendarOccurrence> upcomingOccurrences({
    DateTime? fromDate,
    int horizonDays = 45,
    CulturalRegion? region,
  }) {
    final start = AtmaCalendarService.dateOnly(fromDate ?? DateTime.now());
    final todaySnap = AtmaCalendarService.snapshotFor(start);
    final seenIds = <String>{};
    final results = <CalendarOccurrence>[];
    final pool = eventsForRegion(region);

    // First include any observance active today
    for (final ev in eventsOn(todaySnap, region: region)) {
      seenIds.add(ev.id);
      results.add(
        CalendarOccurrence(
          event: ev,
          date: todaySnap,
          daysUntil: 0,
          isOngoing: true,
          isInEarlyReminderWindow: false,
        ),
      );
    }

    // Scan forward for upcoming starts
    for (var d = 1; d <= horizonDays; d++) {
      final daySnap = AtmaCalendarService.snapshotFor(
        start.add(Duration(days: d)),
      );
      for (final ev in pool) {
        if (seenIds.contains(ev.id)) continue;
        if (ev.startsOn(daySnap)) {
          seenIds.add(ev.id);
          results.add(
            CalendarOccurrence(
              event: ev,
              date: daySnap,
              daysUntil: d,
              isOngoing: false,
              isInEarlyReminderWindow:
                  ev.earlyReminderDays > 0 && d <= ev.earlyReminderDays,
            ),
          );
        }
      }
    }

    results.sort((a, b) {
      final cmp = a.daysUntil.compareTo(b.daysUntil);
      if (cmp != 0) return cmp;
      if (a.event.isMonthlyTithi != b.event.isMonthlyTithi) {
        return a.event.isMonthlyTithi ? 1 : -1;
      }
      if (a.event.isMajor != b.event.isMajor) return a.event.isMajor ? -1 : 1;
      return a.event.sortOrder.compareTo(b.event.sortOrder);
    });
    return results;
  }

  /// Active early reminders right now (occasions starting within their
  /// `earlyReminderDays` countdown window — used for the Home approaching block).
  List<CalendarOccurrence> activeEarlyReminders({
    DateTime? fromDate,
    CulturalRegion? region,
  }) {
    return upcomingOccurrences(
      fromDate: fromDate,
      horizonDays: 15,
      region: region,
    ).where((o) => o.isInEarlyReminderWindow).toList();
  }

  /// Notification milestone reminders: fires ONLY on exact preparation milestones
  /// (7 days before, 3 days before, and 1 day before) so phone alerts are timely
  /// and never noisy.
  List<CalendarOccurrence> notificationEarlyReminders({
    DateTime? fromDate,
    CulturalRegion? region,
  }) {
    return upcomingOccurrences(
          fromDate: fromDate,
          horizonDays: 10,
          region: region,
        )
        .where(
          (o) =>
              o.daysUntil > 0 &&
              o.event.reminderMilestoneDays.contains(o.daysUntil),
        )
        .toList();
  }
}

/// Curated, culturally authentic Nepal, India & Universal Vedanta calendar events.
/// Governed explicitly by Lunar (Tithi) or Solar (BS / AD) calendars.
/// Editable and publishable from AtmaDeepa Scripture Studio.
const List<AtmaCalendarEvent> kDefaultCalendarEvents = [
  AtmaCalendarEvent(
    id: 'ekadashi_vrata',
    titleEn: 'Ekadashi',
    titleNe: 'एकादशी',
    titleHi: 'एकादशी',
    titleSanskrit: 'एकादशी',
    subtitleEn: 'Twice-monthly lunar day for stillness, fasting, and Gita study',
    subtitleNe: 'व्रत, शान्ति र श्रीमद्भगवद्गीता स्वाध्यायको पावन तिथि',
    subtitleHi: 'उपवास, शांति और श्रीमद्भगवद्गीता स्वाध्याय की पावन तिथि',
    descriptionEn: 'The 11th lunar tithi of both Shukla and Krishna Paksha invites light eating, stillness, and contemplative reading.',
    descriptionNe: 'शुक्ल र कृष्ण दुवै पक्षको एकादशी तिथि उपवास, ध्यान र श्रीमद्भगवद्गीता स्वाध्यायका लागि उत्तम मानिन्छ।',
    descriptionHi: 'शुक्ल व कृष्ण दोनों पक्षों की एकादशी उपवास, ध्यान और श्रीमद्भगवद्गीता स्वाध्याय हेतु पावन मानी जाती है।',
    category: 'EKADASHI',
    region: 'UNIVERSAL',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 0,
    lunarPaksha: 'ANY',
    lunarTithi: 11,
    earlyReminderDays: 1,
    earlyReminderEn: 'Tomorrow is Ekadashi — set aside quiet time for stillness and Gita study.',
    earlyReminderNe: 'भोलि एकादशी हो — शान्ति र गीता स्वाध्यायका लागि समय छुट्याउनुहोस्।',
    earlyReminderHi: 'कल एकादशी है — शांति और गीता स्वाध्याय के लिए समय निकालें।',
    recommendedScriptureIds: ['gita', 'bhaja_govindam'],
    isMajor: false,
    sortOrder: 40,
  ),
  AtmaCalendarEvent(
    id: 'purnima_contemplation',
    titleEn: 'Purnima',
    titleNe: 'पूर्णिमा',
    titleHi: 'पूर्णिमा',
    titleSanskrit: 'पूर्णिमा',
    subtitleEn: 'Full Moon · Contemplation on wholeness (Purnamadah)',
    subtitleNe: 'पूर्णचन्द्र · ॐ पूर्णमदः पूर्णमिदम्‌को मनन',
    subtitleHi: 'पूर्णचंद्र · ॐ पूर्णमदः पूर्णमिदम् का चिंतन',
    descriptionEn: 'Every full moon invites quiet reflection on fullness and non-dual completeness in Isha and Chandogya Upanishads.',
    descriptionNe: 'प्रत्येक पूर्णिमाका दिन ईशावास्य र छान्दोग्य उपनिषद्को शान्त स्वाध्यायले पूर्णताको बोध जगाउँछ।',
    descriptionHi: 'प्रत्येक पूर्णिमा पर ईशावास्य और छान्दोग्य उपनिषद् का स्वाध्याय पूर्णता का बोध कराता है।',
    category: 'PURNIMA',
    region: 'UNIVERSAL',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 0,
    lunarPaksha: 'SHUKLA',
    lunarTithi: 15,
    earlyReminderDays: 1,
    earlyReminderEn: 'Tomorrow is Purnima — pause to contemplate fullness and inner clarity.',
    earlyReminderNe: 'भोलि पूर्णिमा हो — पूर्णता र अन्तर्मनको शान्तिको मनन गर्नुहोस्।',
    earlyReminderHi: 'कल पूर्णिमा है — पूर्णता और आंतरिक शांति का चिंतन करें।',
    recommendedScriptureIds: ['isha', 'chandogya'],
    isMajor: false,
    sortOrder: 41,
  ),
  AtmaCalendarEvent(
    id: 'amavasya_silence',
    titleEn: 'Amavasya',
    titleNe: 'औँसी (अमावस्या)',
    titleHi: 'अमावस्या',
    titleSanskrit: 'अमावस्या',
    subtitleEn: 'New Moon · Inward silence and gratitude',
    subtitleNe: 'अन्तर्मौन, पितृस्मरण र कृतज्ञताको तिथि',
    subtitleHi: 'अंतर्मौन, पितृस्मरण और कृतज्ञता की तिथि',
    descriptionEn: 'The new moon draws attention inward — a quiet evening for Aparokshanubhuti or Avadhuta Gita.',
    descriptionNe: 'औँसीको शान्त रातमा अपरोक्षानुभूति वा अवधूत गीताको स्वाध्यायले अन्तर्मुखी शान्ति दिन्छ।',
    descriptionHi: 'अमावस्या के शांत समय में अपरोक्षानुभूति अथवा अवधूत गीता का मनन अंतर्मुखी शांति देता है।',
    category: 'VRATA',
    region: 'UNIVERSAL',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 0,
    lunarPaksha: 'KRISHNA',
    lunarTithi: 15,
    earlyReminderDays: 1,
    earlyReminderEn: 'Tomorrow is Amavasya — welcome inward silence and quiet gratitude.',
    earlyReminderNe: 'भोलि औँसी हो — अन्तर्मौन र कृतज्ञताको अभ्यासका लागि तयार रहनुहोस्।',
    earlyReminderHi: 'कल अमावस्या है — अंतर्मौन और कृतज्ञता के अभ्यास की तैयारी करें।',
    recommendedScriptureIds: ['aparokshanubhuti', 'avadhuta_gita'],
    isMajor: false,
    sortOrder: 42,
  ),
  AtmaCalendarEvent(
    id: 'guru_purnima',
    titleEn: 'Guru Purnima',
    titleNe: 'गुरु पूर्णिमा',
    titleHi: 'गुरु पूर्णिमा',
    titleSanskrit: 'गुरुपूर्णिमा',
    subtitleEn: 'Vyasa Purnima · Gratitude to the lineage of Vedanta teachers',
    subtitleNe: 'व्यास पूर्णिमा · महर्षि व्यास र गुरु परम्पराप्रति कृतज्ञता',
    subtitleHi: 'व्यास पूर्णिमा · महर्षि व्यास एवं गुरु परंपरा के प्रति कृतज्ञता',
    descriptionEn: 'Ashadha Shukla Purnima honors Maharshi Vedavyasa and the unbroken Guru Parampara of Self-knowledge.',
    descriptionNe: 'आषाढ शुक्ल पूर्णिमाका दिन महर्षि वेदव्यास र गुरु परम्पराको स्मरण गर्दै ब्रह्मसूत्र र तैत्तिरीय उपनिषद्को अध्ययन गरिन्छ।',
    descriptionHi: 'आषाढ़ शुक्ल पूर्णिमा पर महर्षि वेदव्यास और गुरु परंपरा का वंदन करते हुए ब्रह्मसूत्र व तैत्तिरीय उपनिषद् का स्वाध्याय किया जाता है।',
    category: 'PURNIMA',
    region: 'UNIVERSAL',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 4,
    lunarPaksha: 'SHUKLA',
    lunarTithi: 15,
    earlyReminderDays: 7,
    earlyReminderEn: 'Guru Purnima is approaching. Prepare to offer gratitude through Taittiriya Upanishad or Brahma Sutras.',
    earlyReminderNe: 'गुरु पूर्णिमा नजिकिँदैछ। तैत्तिरीय उपनिषद् वा ब्रह्मसूत्र स्वाध्यायद्वारा गुरुवन्दनाको तयारी गर्नुहोस्।',
    earlyReminderHi: 'गुरु पूर्णिमा निकट है। तैत्तिरीय उपनिषद् या ब्रह्मसूत्र स्वाध्याय से गुरुवंदना की तैयारी करें।',
    recommendedScriptureIds: ['brahma_sutras', 'taittiriya', 'mundaka'],
    isMajor: true,
    sortOrder: 1,
  ),
  AtmaCalendarEvent(
    id: 'gita_jayanti',
    titleEn: 'Gita Jayanti',
    titleNe: 'गीता जयन्ती',
    titleHi: 'गीता जयंती',
    titleSanskrit: 'गीताजयन्ती',
    subtitleEn: 'Mokshada Ekadashi · Revelation of the Bhagavad Gita',
    subtitleNe: 'मोक्षदा एकादशी · श्रीमद्भगवद्गीताको प्राकट्य दिवस',
    subtitleHi: 'मोक्षदा एकादशी · श्रीमद्भगवद्गीता का प्राकट्य दिवस',
    descriptionEn: 'Margashirsha Shukla Ekadashi celebrates the timeless dialogue of Shri Krishna and Arjuna.',
    descriptionNe: 'मार्गशीर्ष शुक्ल एकादशीका दिन श्रीकृष्णले अर्जुनलाई श्रीमद्भगवद्गीताको उपदेश दिनुभएको पावन दिवस।',
    descriptionHi: 'मार्गशीर्ष शुक्ल एकादशी को भगवान श्रीकृष्ण ने अर्जुन को श्रीमद्भगवद्गीता का दिव्य उपदेश दिया था।',
    category: 'JAYANTI',
    region: 'UNIVERSAL',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 9,
    lunarPaksha: 'SHUKLA',
    lunarTithi: 11,
    earlyReminderDays: 7,
    earlyReminderEn: 'Gita Jayanti is approaching. Choose a chapter of the Bhagavad Gita for contemplative study.',
    earlyReminderNe: 'गीता जयन्ती नजिकिँदैछ। श्रीमद्भगवद्गीताको एक अध्याय मनन गर्ने सङ्कल्प तयार गर्नुहोस्।',
    earlyReminderHi: 'गीता जयंती निकट है। श्रीमद्भगवद्गीता के एक अध्याय के स्वाध्याय का संकल्प लें।',
    recommendedScriptureIds: ['gita'],
    isMajor: true,
    sortOrder: 2,
  ),
  AtmaCalendarEvent(
    id: 'shankara_jayanti',
    titleEn: 'Adi Shankaracharya Jayanti',
    titleNe: 'आदि शङ्कराचार्य जयन्ती',
    titleHi: 'आदि शंकराचार्य जयंती',
    titleSanskrit: 'आदिशङ्कराचार्यजयन्ती',
    subtitleEn: 'Vaishakha Shukla Panchami · Master of Advaita Vedanta',
    subtitleNe: 'वैशाख शुक्ल पञ्चमी · अद्वैत वेदान्तका आचार्य',
    subtitleHi: 'वैशाख शुक्ल पंचमी · अद्वैत वेदान्त के आचार्य',
    descriptionEn: 'Honors Jagadguru Adi Shankaracharya, author of Vivekachudamani, Atma Bodha, and the Prasthanatrayi Bhashyas.',
    descriptionNe: 'जगद्गुरु आदि शङ्कराचार्यको प्राकट्य दिवस — विवेकचूडामणि, आत्मबोध र तत्त्वबोध स्वाध्यायको उत्तम अवसर।',
    descriptionHi: 'जगद्गुरु आदि शंकराचार्य की जयंती — विवेकचूडामणि, आत्मबोध और तत्त्वबोध के स्वाध्याय का पावन दिवस।',
    category: 'JAYANTI',
    region: 'UNIVERSAL',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 2,
    lunarPaksha: 'SHUKLA',
    lunarTithi: 5,
    earlyReminderDays: 7,
    earlyReminderEn: 'Adi Shankaracharya Jayanti is approaching. Reflect on Vivekachudamani or Atma Bodha.',
    earlyReminderNe: 'आदि शङ्कराचार्य जयन्ती नजिकिँदैछ। विवेकचूडामणि वा आत्मबोध अध्ययनको तयारी गर्नुहोस्।',
    earlyReminderHi: 'आदि शंकराचार्य जयंती निकट है। विवेकचूडामणि या आत्मबोध के स्वाध्याय की तैयारी करें।',
    recommendedScriptureIds: ['vivekachudamani', 'atmabodha', 'tattvabodha'],
    isMajor: true,
    sortOrder: 3,
  ),
  AtmaCalendarEvent(
    id: 'buddha_purnima',
    titleEn: 'Buddha Purnima',
    titleNe: 'बुद्ध पूर्णिमा',
    titleHi: 'बुद्ध पूर्णिमा',
    titleSanskrit: 'वैशाखपूर्णिमा',
    subtitleEn: 'Vaishakha Purnima · Awakening, compassion, and witness awareness',
    subtitleNe: 'वैशाख पूर्णिमा · करुणा, मौन र साक्षी चैतन्यको पर्व',
    subtitleHi: 'वैशाख पूर्णिमा · करुणा, मौन और साक्षी चैतन्य का पर्व',
    descriptionEn: 'Celebrated every Vaishakha Shukla Purnima honoring the birth and awakening of Gautama Buddha in Lumbini.',
    descriptionNe: 'नेपालको लुम्बिनीमा जन्मिनुभएका भगवान् बुद्धको पावन वैशाख पूर्णिमा — माण्डूक्योपनिषद् र दृग्दृश्यविवेकको शान्त मनन।',
    descriptionHi: 'वैशाख पूर्णिमा पर भगवान बुद्ध के स्मरण के साथ माण्डूक्योपनिषद् और दृग्दृश्यविवेक का शांत चिंतन।',
    category: 'PURNIMA',
    region: 'UNIVERSAL',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 2,
    lunarPaksha: 'SHUKLA',
    lunarTithi: 15,
    earlyReminderDays: 7,
    earlyReminderEn: 'Buddha Purnima (Vaishakha Purnima) is approaching. Prepare for quiet stillness and Mandukya contemplation.',
    earlyReminderNe: 'बुद्ध पूर्णिमा नजिकिँदैछ। शान्त ध्यान र माण्डूक्योपनिषद् मननका लागि तयार रहनुहोस्।',
    earlyReminderHi: 'बुद्ध पूर्णिमा निकट है। शांत ध्यान और माण्डूक्योपनिषद् चिंतन की तैयारी करें।',
    recommendedScriptureIds: ['mandukya', 'drik_drishya_viveka'],
    isMajor: true,
    sortOrder: 4,
  ),
  AtmaCalendarEvent(
    id: 'maha_shivaratri',
    titleEn: 'Maha Shivaratri',
    titleNe: 'महाशिवरात्रि',
    titleHi: 'महाशिवरात्रि',
    titleSanskrit: 'महाशिवरात्रिः',
    subtitleEn: 'Great night of stillness and non-dual awareness (Shivoham)',
    subtitleNe: 'शिवतत्त्व र अद्वैत बोधको महान रात्रि',
    subtitleHi: 'शिवतत्त्व और अद्वैत बोध की महापावन रात्रि',
    descriptionEn: 'Observed on Krishna Chaturdashi (Purnimanta Phalguna / Amanta Magha) with vigil, meditation, and Nirvana Shatkam.',
    descriptionNe: 'फाल्गुन कृष्ण चतुर्दशीका दिन जागरण, ध्यान र निर्वाणषट्कम् तथा कैवल्योपनिषद्को मनन गरिने महान रात्रि।',
    descriptionHi: 'फाल्गुन कृष्ण चतुर्दशी पर जागरण, ध्यान और निर्वाणषट्कम् व कैवल्योपनिषद् स्वाध्याय की महापावन रात्रि।',
    category: 'FESTIVAL',
    region: 'UNIVERSAL',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 11,
    lunarPaksha: 'KRISHNA',
    lunarTithi: 14,
    earlyReminderDays: 7,
    earlyReminderEn: 'Maha Shivaratri is approaching. Prepare to contemplate Nirvana Shatkam and Kaivalya Upanishad.',
    earlyReminderNe: 'महाशिवरात्रि नजिकिँदैछ। निर्वाणषट्कम् र कैवल्योपनिषद् मननको तयारी गर्नुहोस्।',
    earlyReminderHi: 'महाशिवरात्रि निकट है। निर्वाणषट्कम् और कैवल्योपनिषद् के चिंतन की तैयारी करें।',
    recommendedScriptureIds: ['nirvana_shatkam', 'kaivalya', 'shvetashvatara'],
    isMajor: true,
    sortOrder: 5,
  ),
  AtmaCalendarEvent(
    id: 'international_yoga_day',
    titleEn: 'International Day of Yoga',
    titleNe: 'अन्तर्राष्ट्रिय योग दिवस',
    titleHi: 'अंतर्राष्ट्रीय योग दिवस',
    titleSanskrit: 'योगदिवसः',
    subtitleEn: 'Summer Solstice · Union of breath, mind, and awareness',
    subtitleNe: 'ग्रीष्म अयनान्त · प्राण, मन र चेतनाको एकात्मता',
    subtitleHi: 'ग्रीष्म अयनांत · प्राण, मन और चेतना का एकात्म भाव',
    descriptionEn: 'June 21 celebrates the timeless discipline of Yoga — contemplate Katha Upanishad and Gita Chapter 6.',
    descriptionNe: 'जुन २१ का दिन कठोपनिषद् र श्रीमद्भगवद्गीताको ध्यानयोग (अध्याय ६) अध्ययन गर्नुहोस्।',
    descriptionHi: '२१ जून को कठोपनिषद् और श्रीमद्भगवद्गीता के ध्यानयोग (अध्याय ६) का स्वाध्याय करें।',
    category: 'CULTURAL',
    region: 'UNIVERSAL',
    dateType: 'FIXED_AD',
    adMonth: 6,
    adDay: 21,
    earlyReminderDays: 7,
    earlyReminderEn: 'International Day of Yoga is approaching. Set aside time for stillness and Gita Chapter 6.',
    earlyReminderNe: 'अन्तर्राष्ट्रिय योग दिवस नजिकिँदैछ। ध्यान र गीता अध्याय ६ अध्ययनको तयारी गर्नुहोस्।',
    earlyReminderHi: 'अंतर्राष्ट्रीय योग दिवस निकट है। ध्यान और गीता अध्याय ६ के स्वाध्याय की तैयारी करें।',
    recommendedScriptureIds: ['katha', 'gita'],
    isMajor: true,
    sortOrder: 20,
  ),
  AtmaCalendarEvent(
    id: 'world_meditation_day',
    titleEn: 'World Meditation Day',
    titleNe: 'विश्व ध्यान दिवस',
    titleHi: 'विश्व ध्यान दिवस',
    titleSanskrit: 'ध्यानदिवसः',
    subtitleEn: 'Winter Solstice · Resting in silent witness consciousness',
    subtitleNe: 'शीत अयनान्त · शान्त साक्षी चैतन्यमा विश्राम',
    subtitleHi: 'शीत अयनांत · शांत साक्षी चैतन्य में विश्राम',
    descriptionEn: 'December 21 marks World Meditation Day and the Winter Solstice — ideal for Mandukya Upanishad and Dhyana.',
    descriptionNe: 'डिसेम्बर २१ का दिन विश्व ध्यान दिवसको अवसरमा शान्त ध्यान र माण्डूक्योपनिषद्को मनन गर्नुहोस्।',
    descriptionHi: '२१ दिसंबर को विश्व ध्यान दिवस के अवसर पर शांत ध्यान और माण्डूक्योपनिषद् का चिंतन करें।',
    category: 'CULTURAL',
    region: 'UNIVERSAL',
    dateType: 'FIXED_AD',
    adMonth: 12,
    adDay: 21,
    earlyReminderDays: 7,
    earlyReminderEn: 'World Meditation Day is approaching. Plan a quiet session of silent witness meditation.',
    earlyReminderNe: 'विश्व ध्यान दिवस नजिकिँदैछ। शान्त ध्यान र आत्ममननका लागि समय तय गर्नुहोस्।',
    earlyReminderHi: 'विश्व ध्यान दिवस निकट है। शांत ध्यान और आत्मचिंतन के लिए समय निर्धारित करें।',
    recommendedScriptureIds: ['mandukya', 'kaivalya'],
    isMajor: true,
    sortOrder: 21,
  ),
  AtmaCalendarEvent(
    id: 'international_peace_day',
    titleEn: 'International Day of Peace',
    titleNe: 'अन्तर्राष्ट्रिय शान्ति दिवस',
    titleHi: 'अंतर्राष्ट्रीय शांति दिवस',
    titleSanskrit: 'शान्तिदिवसः',
    subtitleEn: 'Om Shanti · Cultivating non-dual harmony within and without',
    subtitleNe: 'ॐ शान्तिः · भित्री र बाहिरी समभावको साधना',
    subtitleHi: 'ॐ शांतिः · आंतरिक और बाह्य समभाव की साधना',
    descriptionEn: 'September 21 invites reflection on Isha Upanishad’s vision of seeing the Self in all beings.',
    descriptionNe: 'सेप्टेम्बर २१ का दिन सम्पूर्ण प्राणीमा एउटै आत्मतत्त्व देख्ने ईशावास्योपनिषद्को शान्ति-दृष्टि मनन गर्नुहोस्।',
    descriptionHi: '२१ सितंबर को सभी प्राणियों में एक ही आत्मतत्त्व देखने वाले ईशावास्योपनिषद् के शांति-दर्शन का चिंतन करें।',
    category: 'CULTURAL',
    region: 'UNIVERSAL',
    dateType: 'FIXED_AD',
    adMonth: 9,
    adDay: 21,
    earlyReminderDays: 7,
    earlyReminderEn: 'International Day of Peace is approaching. Reflect on Isha Upanishad and inner equanimity.',
    earlyReminderNe: 'अन्तर्राष्ट्रिय शान्ति दिवस नजिकिँदैछ। ईशावास्योपनिषद् र समभावको मनन गर्नुहोस्।',
    earlyReminderHi: 'अंतर्राष्ट्रीय शांति दिवस निकट है। ईशावास्योपनिषद् और समभाव का चिंतन करें।',
    recommendedScriptureIds: ['isha', 'gita'],
    isMajor: false,
    sortOrder: 22,
  ),
  AtmaCalendarEvent(
    id: 'vivekananda_jayanti',
    titleEn: 'Swami Vivekananda Jayanti',
    titleNe: 'स्वामी विवेकानन्द जयन्ती',
    titleHi: 'स्वामी विवेकानंद जयंती',
    titleSanskrit: 'विवेकानन्दजयन्ती',
    subtitleEn: 'Strength, fearlessness, and Practical Vedanta',
    subtitleNe: 'अभय, आत्मबल र व्यावहारिक वेदान्तको स्मरण',
    subtitleHi: 'अभय, आत्मबल और व्यावहारिक वेदान्त का स्मरण',
    descriptionEn: 'January 12 honors Swami Vivekananda, who carried the lion-roar of Katha Upanishad and Advaita Vedanta to the world.',
    descriptionNe: 'जनवरी १२ का दिन कठोपनिषद्को "उत्तिष्ठत जाग्रत" सन्देश विश्वभर फैलाउने स्वामी विवेकानन्दको स्मरण गरिन्छ।',
    descriptionHi: '१२ जनवरी को कठोपनिषद् का "उत्तिष्ठत जाग्रत" संदेश विश्व को देने वाले स्वामी विवेकानंद की जयंती मनाई जाती है।',
    category: 'JAYANTI',
    region: 'UNIVERSAL',
    dateType: 'FIXED_AD',
    adMonth: 1,
    adDay: 12,
    earlyReminderDays: 7,
    earlyReminderEn: 'Swami Vivekananda Jayanti is approaching. Revisit Katha Upanishad ("Arise, Awake!").',
    earlyReminderNe: 'स्वामी विवेकानन्द जयन्ती नजिकिँदैछ। कठोपनिषद्को अध्ययनका लागि तयार रहनुहोस्।',
    earlyReminderHi: 'स्वामी विवेकानंद जयंती निकट है। कठोपनिषद् के स्वाध्याय की तैयारी करें।',
    recommendedScriptureIds: ['katha', 'mundaka'],
    isMajor: false,
    sortOrder: 23,
  ),
  AtmaCalendarEvent(
    id: 'ramana_maharshi_jayanti',
    titleEn: 'Ramana Maharshi Jayanti',
    titleNe: 'भगवान् रमण महर्षि जयन्ती',
    titleHi: 'भगवान रमण महर्षि जयंती',
    titleSanskrit: 'रमणमहर्षिजयन्ती',
    subtitleEn: 'Self-Inquiry (Atma Vichara · "Who am I?")',
    subtitleNe: 'आत्मविचार ("कोऽहम्?") र मौन बोधको स्मरण',
    subtitleHi: 'आत्मविचार ("कोऽहम्?") और मौन बोध का स्मरण',
    descriptionEn: 'December 30 remembers Bhagavan Sri Ramana Maharshi, whose silent presence illuminated direct Advaitic Self-inquiry.',
    descriptionNe: 'डिसेम्बर ३० का दिन आत्मविचारका महान् सन्त भगवान् रमण महर्षिको स्मरण गर्दै अष्टावक्र गीता र दृग्दृश्यविवेक मनन गर्नुहोस्।',
    descriptionHi: '३० दिसंबर को आत्मविचार के महान संत भगवान रमण महर्षि के स्मरण में अष्टावक्र गीता और दृग्दृश्यविवेक का चिंतन करें।',
    category: 'JAYANTI',
    region: 'UNIVERSAL',
    dateType: 'FIXED_AD',
    adMonth: 12,
    adDay: 30,
    earlyReminderDays: 7,
    earlyReminderEn: 'Ramana Maharshi Jayanti is approaching. Pause for direct Self-inquiry ("Who am I?").',
    earlyReminderNe: 'भगवान् रमण महर्षि जयन्ती नजिकिँदैछ। आत्मविचार र मौन मननको तयारी गर्नुहोस्।',
    earlyReminderHi: 'भगवान रमण महर्षि जयंती निकट है। आत्मविचार और मौन चिंतन की तैयारी करें।',
    recommendedScriptureIds: ['ashtavakra_gita', 'drik_drishya_viveka'],
    isMajor: false,
    sortOrder: 24,
  ),
  AtmaCalendarEvent(
    id: 'vernal_equinox',
    titleEn: 'Vernal Equinox',
    titleNe: 'वसन्त विषुव (समान दिन-रात)',
    titleHi: 'वसंत विषुव',
    titleSanskrit: 'वसन्तविषुवः',
    subtitleEn: 'Equal day and night · Contemplating inner balance (Samatva)',
    subtitleNe: 'दिन र रात समान हुने दिवस · समत्व योगको मनन',
    subtitleHi: 'समान दिन-रात · समत्व योग का चिंतन',
    descriptionEn: 'March 20 marks cosmic balance between light and darkness — a serene reminder of Samatva in the Bhagavad Gita.',
    descriptionNe: 'मार्च २० का दिन प्रकृतिमा प्रकाश र अन्धकारको सन्तुलनसँगै गीताको समत्व योग मनन गर्नुहोस्।',
    descriptionHi: '२० मार्च को प्रकृति के संतुलन के साथ श्रीमद्भगवद्गीता के समत्व योग का चिंतन करें।',
    category: 'SEASONAL',
    region: 'UNIVERSAL',
    dateType: 'FIXED_AD',
    adMonth: 3,
    adDay: 20,
    earlyReminderDays: 7,
    earlyReminderEn: 'Vernal Equinox is approaching — reflect on harmony and inner equanimity.',
    earlyReminderNe: 'वसन्त विषुव नजिकिँदैछ — समत्व र भित्री सन्तुलनको मनन गर्नुहोस्।',
    earlyReminderHi: 'वसंत विषुव निकट है — समत्व और आंतरिक संतुलन का चिंतन करें।',
    recommendedScriptureIds: ['gita', 'kena'],
    isMajor: false,
    sortOrder: 25,
  ),
  AtmaCalendarEvent(
    id: 'new_year_sankalpa',
    titleEn: 'New Year Sankalpa',
    titleNe: 'नयाँ वर्ष सङ्कल्प (ई.सं.)',
    titleHi: 'नववर्ष संकल्प (ई.सं.)',
    titleSanskrit: 'नववर्षसङ्कल्पः',
    subtitleEn: 'January 1 · Beginning the year with clarity and quiet study',
    subtitleNe: 'जनवरी १ · स्पष्टता र स्वाध्यायको शान्त सङ्कल्प',
    subtitleHi: '१ जनवरी · स्पष्टता और स्वाध्याय का शांत संकल्प',
    descriptionEn: 'A fresh Gregorian year — set a steady, gentle intention for daily Vedanta contemplation.',
    descriptionNe: 'नयाँ अङ्ग्रेजी वर्षको सुरुवातमा दैनिक स्वाध्याय र आत्मचिन्तनको शान्त सङ्कल्प लिनुहोस्।',
    descriptionHi: 'नए वर्ष के आरम्भ में दैनिक स्वाध्याय और आत्मचिंतन का शांत संकल्प लें।',
    category: 'CULTURAL',
    region: 'UNIVERSAL',
    dateType: 'FIXED_AD',
    adMonth: 1,
    adDay: 1,
    earlyReminderDays: 7,
    earlyReminderEn: 'New Year is approaching. Set a calm, steady Sankalpa for daily Vedanta inquiry.',
    earlyReminderNe: 'नयाँ वर्ष नजिकिँदैछ। दैनिक स्वाध्यायको शान्त सङ्कल्प तय गर्नुहोस्।',
    earlyReminderHi: 'नववर्ष निकट है। दैनिक स्वाध्याय का शांत संकल्प तैयार करें।',
    recommendedScriptureIds: ['isha', 'atmabodha'],
    isMajor: false,
    sortOrder: 26,
  ),
  AtmaCalendarEvent(
    id: 'maghe_makar_sankranti',
    titleEn: 'Maghe Sankranti',
    titleNe: 'माघे सङ्क्रान्ति',
    titleHi: 'मकर संक्रांति',
    titleSanskrit: 'मकरसङ्क्रान्तिः',
    subtitleEn: 'Makar Sankranti · Sun enters Uttarayana, the northward path of light',
    subtitleNe: 'माघ १ (वि.सं.) · सूर्यको उत्तरायण यात्राको पावन आरम्भ',
    subtitleHi: 'उत्तरायण आरम्भ · प्रकाश और तपस्या का पावन पर्व',
    descriptionEn: 'Celebrated on Magh 1 (BS) as Maghe Sankranti in Nepal and Makar Sankranti in India, marking the sun’s northward turn toward light.',
    descriptionNe: 'माघ १ गते नेपालमा माघे सङ्क्रान्ति (माघी) र भारतमा मकर संक्रान्तिका रूपमा मनाइने उत्तरायणको पावन दिन।',
    descriptionHi: 'उत्तरायण के इस पावन पर्व पर कठोपनिषद् और श्रीमद्भगवद्गीता का चिंतन विशेष शुभ माना जाता है।',
    category: 'SANKRANTI',
    region: 'BOTH',
    dateType: 'FIXED_BS',
    bsMonth: 10,
    bsDay: 1,
    earlyReminderDays: 7,
    earlyReminderEn: 'Maghe / Makar Sankranti (Uttarayana) is approaching. Contemplate Katha Upanishad & Gita Chapter 8.',
    earlyReminderNe: 'माघे सङ्क्रान्ति नजिकिँदैछ। उत्तरायणको पावन अवसरमा कठोपनिषद् र गीता अध्ययनको तयारी गर्नुहोस्।',
    earlyReminderHi: 'मकर संक्रांति निकट है। उत्तरायण के पावन अवसर पर कठोपनिषद् और गीता स्वाध्याय की तैयारी करें।',
    recommendedScriptureIds: ['katha', 'gita', 'shree_swasthani_vrata_katha'],
    isMajor: true,
    sortOrder: 6,
  ),
  AtmaCalendarEvent(
    id: 'basanta_panchami',
    titleEn: 'Basanta Panchami',
    titleNe: 'वसन्त पञ्चमी (श्रीपञ्चमी)',
    titleHi: 'बसंत पंचमी',
    titleSanskrit: 'वसन्तपञ्चमी',
    subtitleEn: 'Saraswati Puja · Auspicious day of sacred learning (Vidyarambha)',
    subtitleNe: 'सरस्वती पूजा · विद्यारम्भ र ज्ञान उपासनाको पावन दिवस',
    subtitleHi: 'सरस्वती पूजा · विद्यारम्भ और ज्ञान उपासना का पावन दिवस',
    descriptionEn: 'Magha Shukla Panchami honors Devi Saraswati and fresh scriptural study — ideal for starting Tattva Bodha or Kena Upanishad.',
    descriptionNe: 'माघ शुक्ल पञ्चमीका दिन विद्याकी देवी सरस्वतीको पूजा गरी तत्त्वबोध वा केनोपनिषद् अध्ययन सुरु गर्ने परम्परा छ।',
    descriptionHi: 'माघ शुक्ल पंचमी पर माँ सरस्वती की वंदना के साथ तत्त्वबोध या केनोपनिषद् अध्ययन का शुभारम्भ किया जाता है।',
    category: 'FESTIVAL',
    region: 'BOTH',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 11,
    lunarPaksha: 'SHUKLA',
    lunarTithi: 5,
    earlyReminderDays: 7,
    earlyReminderEn: 'Basanta Panchami (Saraswati Puja) is approaching. Begin a fresh scripture study with Tattva Bodha.',
    earlyReminderNe: 'वसन्त पञ्चमी (सरस्वती पूजा) नजिकिँदैछ। तत्त्वबोधबाट नयाँ स्वाध्याय सुरु गर्ने तयारी गर्नुहोस्।',
    earlyReminderHi: 'बसंत पंचमी निकट है। तत्त्वबोध के साथ नए स्वाध्याय का शुभारम्भ करने की तैयारी करें।',
    recommendedScriptureIds: ['tattvabodha', 'kena', 'mundaka'],
    isMajor: true,
    sortOrder: 7,
  ),
  AtmaCalendarEvent(
    id: 'holi_fagu_purnima',
    titleEn: 'Holi · Fagu Purnima',
    titleNe: 'फागु पूर्णिमा (होली)',
    titleHi: 'होली · फाल्गुन पूर्णिमा',
    titleSanskrit: 'फाल्गुनपूर्णिमा',
    subtitleEn: 'Phalguna Purnima · Joy, renewal, and the triumph of devotion',
    subtitleNe: 'आनन्द, सद्भाव र प्रह्लादको अटल भक्तिको उत्सव',
    subtitleHi: 'आनंद, सद्भाव और भक्त प्रह्लाद की अटल निष्ठा का पर्व',
    descriptionEn: 'Phalguna Shukla Purnima celebrates spring renewal and Prahlada’s unwavering devotion to the indwelling Lord.',
    descriptionNe: 'फाल्गुन शुक्ल पूर्णिमाका दिन आनन्द र समभावका साथ भज गोविन्दम् र भगवद्गीताको भक्तियोग मनन गरिन्छ।',
    descriptionHi: 'फाल्गुन शुक्ल पूर्णिमा पर आनंद और भक्ति के साथ भज गोविन्दम् व भगवद्गीता के भक्तियोग का चिंतन करें।',
    category: 'FESTIVAL',
    region: 'BOTH',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 12,
    lunarPaksha: 'SHUKLA',
    lunarTithi: 15,
    earlyReminderDays: 7,
    earlyReminderEn: 'Fagu Purnima / Holi is approaching — celebrate with inner joy and equanimity.',
    earlyReminderNe: 'फागु पूर्णिमा (होली) नजिकिँदैछ — आनन्द र सद्भावका साथ मनाउन तयार रहनुहोस्।',
    earlyReminderHi: 'होली (फाल्गुन पूर्णिमा) निकट है — आनंद और सद्भाव के साथ मनाने की तैयारी करें।',
    recommendedScriptureIds: ['bhaja_govindam', 'gita'],
    isMajor: true,
    sortOrder: 8,
  ),
  AtmaCalendarEvent(
    id: 'chaitra_navaratri_chaite_dashain',
    titleEn: 'Chaitra Navaratri',
    titleNe: 'चैत्र नवरात्रि · चैते दशैँ',
    titleHi: 'चैत्र नवरात्रि',
    titleSanskrit: 'चैत्रनवरात्रिः',
    subtitleEn: 'Nine spring nights of Shakti contemplation leading to Rama Navami',
    subtitleNe: 'वसन्तकालीन शक्ति उपासना र रामनवमीको पावन क्रम',
    subtitleHi: 'वसंतकालीन शक्ति उपासना और श्रीराम नवमी का पावन पर्व',
    descriptionEn: 'Begins on Chaitra Shukla Pratipada — nine days of quiet Shakti devotion and Kena Upanishad reflection.',
    descriptionNe: 'चैत्र शुक्ल प्रतिपदादेखि नवमीसम्म शक्ति उपासना र केनोपनिषद् (उमा हैमवती) को अध्ययन गरिन्छ।',
    descriptionHi: 'चैत्र शुक्ल प्रतिपदा से नवमी तक शक्ति उपासना और केनोपनिषद् (उमा हैमवती संवाद) का स्वाध्याय।',
    category: 'FESTIVAL',
    region: 'BOTH',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 1,
    lunarPaksha: 'SHUKLA',
    lunarTithi: 1,
    durationDays: 9,
    earlyReminderDays: 7,
    earlyReminderEn: 'Chaitra Navaratri is approaching — prepare a 9-day rhythm of contemplation.',
    earlyReminderNe: 'चैत्र नवरात्रि नजिकिँदैछ — नौ दिने साधना र स्वाध्यायको तयारी गर्नुहोस्।',
    earlyReminderHi: 'चैत्र नवरात्रि निकट हैं — नौ दिवसीय साधना और स्वाध्याय की तैयारी करें।',
    recommendedScriptureIds: ['kena', 'gita'],
    isMajor: true,
    sortOrder: 9,
  ),
  AtmaCalendarEvent(
    id: 'ram_navami',
    titleEn: 'Shri Rama Navami',
    titleNe: 'श्रीराम नवमी',
    titleHi: 'श्रीराम नवमी',
    titleSanskrit: 'श्रीरामनवमी',
    subtitleEn: 'Chaitra Shukla Navami · Dharma, equanimity, and serene action',
    subtitleNe: 'चैत्र शुक्ल नवमी · धर्म, मर्यादा र समत्वको दिवस',
    subtitleHi: 'चैत्र शुक्ल नवमी · धर्म, मर्यादा और समत्व का दिवस',
    descriptionEn: 'Chaitra Shukla Navami honors Shri Rama — ideal for contemplating dharma and stillness in Bhagavad Gita and Ashtavakra Gita.',
    descriptionNe: 'चैत्र शुक्ल नवमीका दिन मर्यादा पुरुषोत्तम श्रीरामको स्मरण गर्दै भगवद्गीता र अष्टावक्र गीताको मनन गरिन्छ।',
    descriptionHi: 'चैत्र शुक्ल नवमी पर मर्यादा पुरुषोत्तम श्रीराम का स्मरण करते हुए भगवद्गीता व अष्टावक्र गीता का स्वाध्याय।',
    category: 'JAYANTI',
    region: 'BOTH',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 1,
    lunarPaksha: 'SHUKLA',
    lunarTithi: 9,
    earlyReminderDays: 7,
    earlyReminderEn: 'Shri Rama Navami is approaching. Reflect on dharma and serenity in Bhagavad Gita.',
    earlyReminderNe: 'श्रीराम नवमी नजिकिँदैछ। धर्म र समत्वका लागि भगवद्गीता अध्ययनको तयारी गर्नुहोस्।',
    earlyReminderHi: 'श्रीराम नवमी निकट है। धर्म और समत्व के लिए भगवद्गीता स्वाध्याय की तैयारी करें।',
    recommendedScriptureIds: ['gita', 'ashtavakra_gita'],
    isMajor: true,
    sortOrder: 10,
  ),
  AtmaCalendarEvent(
    id: 'akshaya_tritiya',
    titleEn: 'Akshaya Tritiya',
    titleNe: 'अक्षय तृतीया',
    titleHi: 'अक्षय तृतीया',
    titleSanskrit: 'अक्षयतृतीया',
    subtitleEn: 'Vaishakha Shukla Tritiya · Imperishable merit and fresh inquiry',
    subtitleNe: 'वैशाख शुक्ल तृतीया · अक्षय पुण्य र स्वाध्याय आरम्भको दिन',
    subtitleHi: 'वैशाख शुक्ल तृतीया · अक्षय पुण्य और शुभ आरम्भ का दिवस',
    descriptionEn: 'Revered as a day of imperishable grace — begin a lasting daily scripture habit or Sankalpa.',
    descriptionNe: 'वैशाख शुक्ल तृतीयाका दिन अक्षय फल दिने नित्य स्वाध्याय वा शुभ सङ्कल्प सुरु गर्ने परम्परा छ।',
    descriptionHi: 'वैशाख शुक्ल तृतीया पर अक्षय फलदायी दैनिक स्वाध्याय अथवा शुभ संकल्प का आरम्भ किया जाता है।',
    category: 'FESTIVAL',
    region: 'BOTH',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 2,
    lunarPaksha: 'SHUKLA',
    lunarTithi: 3,
    earlyReminderDays: 7,
    earlyReminderEn: 'Akshaya Tritiya is approaching — an auspicious day to start a steady scripture Sankalpa.',
    earlyReminderNe: 'अक्षय तृतीया नजिकिँदैछ — नियमित स्वाध्यायको शुभ सङ्कल्प सुरु गर्न तयार रहनुहोस्।',
    earlyReminderHi: 'अक्षय तृतीया निकट है — नियमित स्वाध्याय का शुभ संकल्प आरम्भ करने की तैयारी करें।',
    recommendedScriptureIds: ['tattvabodha', 'isha'],
    isMajor: false,
    sortOrder: 11,
  ),
  AtmaCalendarEvent(
    id: 'janai_purnima_raksha_bandhan',
    titleEn: 'Janai Purnima',
    titleNe: 'जनै पूर्णिमा · ऋषितर्पणी',
    titleHi: 'श्रावणी पूर्णिमा · रक्षाबन्धन',
    titleSanskrit: 'श्रावणीपूर्णिमा',
    subtitleEn: 'Shravana Purnima · Upakarma renewal of Vedic study & Raksha Bandhan',
    subtitleNe: 'श्रावण शुक्ल पूर्णिमा · वेदाध्ययन नवीकरण र रक्षाबन्धन',
    subtitleHi: 'श्रावण शुक्ल पूर्णिमा · उपाकर्म (वेदाध्ययन) और रक्षाबन्धन',
    descriptionEn: 'Shravana Shukla Purnima is Upakarma — renewing one’s vow of Upanishadic study and honoring the Rishis.',
    descriptionNe: 'श्रावण शुक्ल पूर्णिमाका दिन ऋषितर्पणी र वेदाध्ययन (उपाकर्म) नवीकरण गर्दै तैत्तिरीय र प्रश्नोपनिषद्को पाठ गरिन्छ।',
    descriptionHi: 'श्रावण शुक्ल पूर्णिमा पर ऋषि तर्पण और वेदाध्ययन के नवीकरण के साथ तैत्तिरीय व प्रश्नोपनिषद् का स्वाध्याय।',
    category: 'PURNIMA',
    region: 'BOTH',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 5,
    lunarPaksha: 'SHUKLA',
    lunarTithi: 15,
    earlyReminderDays: 7,
    earlyReminderEn: 'Janai Purnima / Shravana Purnima is approaching — prepare to renew your Vedic study.',
    earlyReminderNe: 'जनै पूर्णिमा (रक्षाबन्धन) नजिकिँदैछ — वेदाध्ययन नवीकरण र ऋषिस्मरणको तयारी गर्नुहोस्।',
    earlyReminderHi: 'श्रावणी पूर्णिमा (रक्षाबन्धन) निकट है — वेदाध्ययन नवीकरण और ऋषिस्मरण की तैयारी करें।',
    recommendedScriptureIds: ['taittiriya', 'prashna', 'aitareya'],
    isMajor: true,
    sortOrder: 12,
  ),
  AtmaCalendarEvent(
    id: 'krishna_janmashtami',
    titleEn: 'Shri Krishna Janmashtami',
    titleNe: 'श्रीकृष्ण जन्माष्टमी',
    titleHi: 'श्रीकृष्ण जन्माष्टमी',
    titleSanskrit: 'श्रीकृष्णजन्माष्टमी',
    subtitleEn: 'Bhadra Krishna Ashtami · Appearance of Yogeshwara Shri Krishna',
    subtitleNe: 'भाद्र कृष्ण अष्टमी · योगेश्वर श्रीकृष्णको प्राकट्य पर्व',
    subtitleHi: 'भाद्रपद कृष्ण अष्टमी · योगेश्वर श्रीकृष्ण का जन्मोत्सव',
    descriptionEn: 'Celebrated with devotion and vigil across Nepal and India — ideal day to reflect on the Bhagavad Gita.',
    descriptionNe: 'नेपाल र भारतभर भक्ति र जागरणका साथ मनाइने श्रीकृष्ण जन्माष्टमी — श्रीमद्भगवद्गीता मननको विशेष अवसर।',
    descriptionHi: 'भारत और नेपाल में भक्ति व जागरण के साथ मनाई जाने वाली श्रीकृष्ण जन्माष्टमी — भगवद्गीता चिंतन का पावन दिवस।',
    category: 'JAYANTI',
    region: 'BOTH',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 5,
    lunarPaksha: 'KRISHNA',
    lunarTithi: 8,
    earlyReminderDays: 7,
    earlyReminderEn: 'Shri Krishna Janmashtami is approaching. Prepare to study Bhagavad Gita & Bhaja Govindam.',
    earlyReminderNe: 'श्रीकृष्ण जन्माष्टमी नजिकिँदैछ। श्रीमद्भगवद्गीता र भज गोविन्दम् पाठको तयारी गर्नुहोस्।',
    earlyReminderHi: 'श्रीकृष्ण जन्माष्टमी निकट है। श्रीमद्भगवद्गीता और भज गोविन्दम् स्वाध्याय की तैयारी करें।',
    recommendedScriptureIds: ['gita', 'bhaja_govindam'],
    isMajor: true,
    sortOrder: 13,
  ),
  AtmaCalendarEvent(
    id: 'haritalika_teej',
    titleEn: 'Haritalika Teej',
    titleNe: 'हरितालिका तीज',
    titleHi: 'हरतालिका तीज',
    titleSanskrit: 'हरितालिकातृतीया',
    subtitleEn: 'Bhadrapada Shukla Tritiya · Devotion and steadfastness',
    subtitleNe: 'भाद्र शुक्ल तृतीया · भक्ति, निष्ठा र शिव-पार्वती उपासना',
    subtitleHi: 'भाद्रपद शुक्ल तृतीया · भक्ति, निष्ठा और शिव-पार्वती उपासना',
    descriptionEn: 'Bhadrapada Shukla Tritiya celebrated across Nepal and North India with fasting and devotion to Shiva and Parvati.',
    descriptionNe: 'भाद्रपद शुक्ल तृतीयाका दिन शिव-पार्वतीको उपासना र अटल निष्ठाका साथ मनाइने पावन व्रत पर्व।',
    descriptionHi: 'भाद्रपद शुक्ल तृतीया पर शिव-पार्वती की उपासना और अखंड निष्ठा का पावन व्रत पर्व।',
    category: 'VRATA',
    region: 'BOTH',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 6,
    lunarPaksha: 'SHUKLA',
    lunarTithi: 3,
    earlyReminderDays: 7,
    earlyReminderEn: 'Haritalika Teej is approaching — contemplate devotion and inner steadfastness.',
    earlyReminderNe: 'हरितालिका तीज नजिकिँदैछ — भक्ति र निष्ठाको पावन पर्वका लागि तयार रहनुहोस्।',
    earlyReminderHi: 'हरतालिका तीज निकट है — भक्ति और निष्ठा के पावन पर्व की तैयारी करें।',
    recommendedScriptureIds: ['kaivalya', 'nirvana_shatkam'],
    isMajor: true,
    sortOrder: 14,
  ),
  AtmaCalendarEvent(
    id: 'sharad_navaratri_dashain',
    titleEn: 'Ghatasthapana',
    titleNe: 'घटस्थापना · बडादशैँ आरम्भ',
    titleHi: 'घटस्थापना · शारदीय नवरात्रि आरम्भ',
    titleSanskrit: 'घटस्थापना',
    subtitleEn: 'Ashwin Shukla Pratipada · Beginning of Sharad Navaratri & Dashain',
    subtitleNe: 'आश्विन शुक्ल प्रतिपदा · बडादशैँ र नवरात्रिको पावन शुभारम्भ',
    subtitleHi: 'आश्विन शुक्ल प्रतिपदा · शारदीय नवरात्रि का पावन शुभारम्भ',
    descriptionEn: 'Ashwin Shukla Pratipada opens the nine sacred nights of Shakti contemplation, leading to Vijaya Dashami.',
    descriptionNe: 'आश्विन शुक्ल प्रतिपदाका दिन जमरा राखी बडादशैँ र शारदीय नवरात्रिको पावन आरम्भ गरिन्छ।',
    descriptionHi: 'आश्विन शुक्ल प्रतिपदा को कलश स्थापना के साथ शारदीय नवरात्रि और शक्ति उपासना का आरम्भ होता है।',
    category: 'FESTIVAL',
    region: 'BOTH',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 7,
    lunarPaksha: 'SHUKLA',
    lunarTithi: 1,
    earlyReminderDays: 7,
    earlyReminderEn: 'Ghatasthapana & Sharad Navaratri are approaching. Prepare your nine-day contemplation sankalpa.',
    earlyReminderNe: 'घटस्थापना र बडादशैँ नजिकिँदैछ। नवरात्रि स्वाध्याय र उपासनाको तयारी गर्नुहोस्।',
    earlyReminderHi: 'घटस्थापना और शारदीय नवरात्रि निकट हैं। नौ दिवसीय उपासना व स्वाध्याय की तैयारी करें।',
    recommendedScriptureIds: ['kena', 'gita'],
    isMajor: true,
    sortOrder: 15,
  ),
  AtmaCalendarEvent(
    id: 'maha_ashtami_durga_ashtami',
    titleEn: 'Maha Ashtami',
    titleNe: 'महाअष्टमी',
    titleHi: 'महाष्टमी · दुर्गा अष्टमी',
    titleSanskrit: 'महाष्टमी',
    subtitleEn: 'Ashwin Shukla Ashtami · Peak of Navaratri Shakti devotion',
    subtitleNe: 'आश्विन शुक्ल अष्टमी · शारदीय नवरात्रिको पावन अष्टमी',
    subtitleHi: 'आश्विन शुक्ल अष्टमी · शारदीय नवरात्रि की पावन महाष्टमी',
    descriptionEn: 'The eighth lunar night of Navaratri honoring supreme Consciousness as Shakti (Uma Haimavati in Kena Upanishad).',
    descriptionNe: 'बडादशैँको आठौँ दिन महाअष्टमी — केनोपनिषद्को उमा हैमवती संवाद र शक्तिस्वरूप चैतन्यको स्मरण।',
    descriptionHi: 'नवरात्रि की अष्टमी पर केनोपनिषद् के उमा हैमवती संवाद और शक्तिस्वरूपा चेतना का चिंतन।',
    category: 'FESTIVAL',
    region: 'BOTH',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 7,
    lunarPaksha: 'SHUKLA',
    lunarTithi: 8,
    earlyReminderDays: 7,
    earlyReminderEn: 'Maha Ashtami is approaching — reflect on Shakti as pure consciousness in Kena Upanishad.',
    earlyReminderNe: 'महाअष्टमी नजिकिँदैछ — केनोपनिषद् र शक्ति उपासनाको मनन गर्नुहोस्।',
    earlyReminderHi: 'महाष्टमी निकट है — केनोपनिषद् और शक्ति उपासना का चिंतन करें।',
    recommendedScriptureIds: ['kena', 'isha'],
    isMajor: true,
    sortOrder: 16,
  ),
  AtmaCalendarEvent(
    id: 'vijaya_dashami_dussehra',
    titleEn: 'Vijaya Dashami',
    titleNe: 'विजयादशमी (बडादशैँ)',
    titleHi: 'विजयादशमी (दशहरा)',
    titleSanskrit: 'विजयादशमी',
    subtitleEn: 'Ashwin Shukla Dashami · Victory of knowledge and dharma over ignorance',
    subtitleNe: 'आश्विन शुक्ल दशमी · टीका, आशीर्वाद र अज्ञानमाथि ज्ञानको विजय',
    subtitleHi: 'आश्विन शुक्ल दशमी · अधर्म व अज्ञान पर धर्म और ज्ञान की विजय',
    descriptionEn: 'Ashwin Shukla Dashami celebrates Vijaya Dashami (Bada Dashain Tika / Dussehra) — the triumph of clarity over delusion.',
    descriptionNe: 'आश्विन शुक्ल दशमीका दिन मान्यजनको हातबाट टीका र आशीर्वाद ग्रहण गर्दै अज्ञानमाथि ज्ञानको विजय मनाइन्छ।',
    descriptionHi: 'आश्विन शुक्ल दशमी को अज्ञान पर ज्ञान और अधर्म पर धर्म की विजय के महापर्व विजयादशमी के रूप में मनाया जाता है।',
    category: 'FESTIVAL',
    region: 'BOTH',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 7,
    lunarPaksha: 'SHUKLA',
    lunarTithi: 10,
    earlyReminderDays: 7,
    earlyReminderEn: 'Vijaya Dashami is approaching — celebrate the victory of inner clarity and dharma.',
    earlyReminderNe: 'विजयादशमी (बडादशैँ) नजिकिँदैछ — आशीर्वाद, कृतज्ञता र आत्मस्पष्टताको उत्सव।',
    earlyReminderHi: 'विजयादशमी निकट है — आंतरिक स्पष्टता और धर्म की विजय के पर्व की तैयारी करें।',
    recommendedScriptureIds: ['gita', 'kena'],
    isMajor: true,
    sortOrder: 17,
  ),
  AtmaCalendarEvent(
    id: 'deepavali_laxmi_puja',
    titleEn: 'Deepavali · Laxmi Puja',
    titleNe: 'लक्ष्मी पूजा · दीपावली (तिहार)',
    titleHi: 'दीपावली · लक्ष्मी पूजा',
    titleSanskrit: 'दीपावली',
    subtitleEn: 'Kartika Amavasya · Festival of outer lamps and inner self-luminous light',
    subtitleNe: 'कार्तिक कृष्ण औँसी · दीप प्रज्वलन र आत्मज्योतिको महापर्व',
    subtitleHi: 'कार्तिक अमावस्या · दीप प्रज्वलन और अंतर्ज्योति का महापर्व',
    descriptionEn: 'As lamps illuminate homes on Kartika Amavasya, contemplate the self-luminous Atman in Isha and Brihadaranyaka Upanishads.',
    descriptionNe: 'कार्तिक कृष्ण औँसी (लक्ष्मी पूजा) का दिन दीप प्रज्वलनसँगै ईशावास्य र बृहदारण्यक उपनिषद्को आत्मज्योति मनन गरिन्छ।',
    descriptionHi: 'कार्तिक अमावस्या पर दीप प्रज्वलन के साथ ईशावास्य एवं बृहदारण्यक उपनिषद् की अंतर्ज्योति का स्वाध्याय करें।',
    category: 'FESTIVAL',
    region: 'BOTH',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 7,
    lunarPaksha: 'KRISHNA',
    lunarTithi: 15,
    earlyReminderDays: 7,
    earlyReminderEn: 'Deepavali & Laxmi Puja (Tihar) are approaching. Contemplate the inner light of Isha Upanishad.',
    earlyReminderNe: 'तिहार र लक्ष्मी पूजा नजिकिँदैछ। बाहिरी दीपसँगै ईशावास्योपनिषद्को आत्मज्योति स्मरण गर्नुहोस्।',
    earlyReminderHi: 'दीपावली और लक्ष्मी पूजा निकट हैं। बाहरी दीप के साथ ईशावास्योपनिषद् की अंतर्ज्योति का स्मरण करें।',
    recommendedScriptureIds: ['isha', 'brihadaranyaka'],
    isMajor: true,
    sortOrder: 18,
  ),
  AtmaCalendarEvent(
    id: 'bhai_tika_bhai_dooj',
    titleEn: 'Bhai Tika · Bhai Dooj',
    titleNe: 'भाइटीका (तिहार)',
    titleHi: 'भाई दूज · यम द्वितीया',
    titleSanskrit: 'यमद्वितीया',
    subtitleEn: 'Kartika Shukla Dwitiya · Sacred bond, gratitude, and well-being',
    subtitleNe: 'कार्तिक शुक्ल द्वितीया · स्नेह, दीर्घायु र कृतज्ञताको पर्व',
    subtitleHi: 'कार्तिक शुक्ल द्वितीया · स्नेह, मंगलकामना और कृतज्ञता का पर्व',
    descriptionEn: 'Kartika Shukla Dwitiya concludes Tihar/Deepavali with blessings of longevity, harmony, and heartfelt gratitude.',
    descriptionNe: 'कार्तिक शुक्ल द्वितीयाका दिन दिदीबहिनी र दाजुभाइबीच स्नेह, दीर्घायु र मङ्गलकामनाको भाइटीका मनाइन्छ।',
    descriptionHi: 'कार्तिक शुक्ल द्वितीया को स्नेह, मंगलकामना और कृतज्ञता के पावन पर्व भाई दूज के रूप में मनाया जाता है।',
    category: 'FESTIVAL',
    region: 'BOTH',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 8,
    lunarPaksha: 'SHUKLA',
    lunarTithi: 2,
    earlyReminderDays: 7,
    earlyReminderEn: 'Bhai Tika / Bhai Dooj is approaching — honor love, kinship, and gratitude.',
    earlyReminderNe: 'भाइटीका नजिकिँदैछ — स्नेह र कृतज्ञताको पावन पर्वका लागि तयार रहनुहोस्।',
    earlyReminderHi: 'भाई दूज निकट है — स्नेह और कृतज्ञता के पावन पर्व की तैयारी करें।',
    recommendedScriptureIds: ['taittiriya', 'isha'],
    isMajor: true,
    sortOrder: 19,
  ),
  AtmaCalendarEvent(
    id: 'hari_bodhini_ekadashi',
    titleEn: 'Haribodhini Ekadashi',
    titleNe: 'हरिबोधिनी एकादशी',
    titleHi: 'देवउठनी एकादशी',
    titleSanskrit: 'हरिबोधिनी एकादशी',
    subtitleEn: 'Kartika Shukla Ekadashi · Awakening of devotion and Tulasi Vivaha',
    subtitleNe: 'कार्तिक शुक्ल एकादशी · ठूलो एकादशी र तुलसी विवाह',
    subtitleHi: 'कार्तिक शुक्ल एकादशी · प्रबोधिनी एकादशी और तुलसी विवाह',
    descriptionEn: 'Concludes Chaturmasya — widely revered across Nepal and India as the greatest Ekadashi of the year.',
    descriptionNe: 'चतुर्मास समाप्ति र तुलसी विवाहको पावन ठूलो एकादशी — भगवद्गीता र भज गोविन्दम् स्वाध्यायको विशेष दिन।',
    descriptionHi: 'चातुर्मास की समाप्ति और देवउठनी एकादशी पर श्रीमद्भगवद्गीता एवं भज गोविन्दम् का विशेष स्वाध्याय।',
    category: 'EKADASHI',
    region: 'BOTH',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 8,
    lunarPaksha: 'SHUKLA',
    lunarTithi: 11,
    earlyReminderDays: 7,
    earlyReminderEn: 'Haribodhini Ekadashi (Thulo Ekadashi) is approaching — prepare for fasting and Gita study.',
    earlyReminderNe: 'हरिबोधिनी (ठूलो) एकादशी नजिकिँदैछ — व्रत र गीता स्वाध्यायको तयारी गर्नुहोस्।',
    earlyReminderHi: 'देवउठनी एकादशी निकट है — उपवास और गीता स्वाध्याय की तैयारी करें।',
    recommendedScriptureIds: ['gita', 'bhaja_govindam'],
    isMajor: true,
    sortOrder: 27,
  ),
  AtmaCalendarEvent(
    id: 'swasthani_brata_arambha',
    titleEn: 'Shree Swasthani Brata Katha Month',
    titleNe: 'श्री स्वस्थानी व्रत कथा आरम्भ',
    titleHi: 'श्री स्वस्थानी व्रत कथा मास',
    titleSanskrit: 'श्रीस्वस्थानीव्रतकथा',
    subtitleEn: 'Paush Shukla Purnima to Magh Shukla Purnima',
    subtitleNe: 'पौष शुक्ल पूर्णिमादेखि माघ शुक्ल पूर्णिमासम्म',
    subtitleHi: 'पौष शुक्ल पूर्णिमा से माघ शुक्ल पूर्णिमा तक',
    descriptionEn: 'A sacred one-month Himalayan vrata across Nepal, featuring daily family recitation of Shree Swasthani Vrata Katha.',
    descriptionNe: 'नेपालभर पौष शुक्ल पूर्णिमादेखि माघ शुक्ल पूर्णिमासम्म एक महिनासम्म हरेक साँझ परिवारसँगै पाठ गरिने पवित्र श्री स्वस्थानी व्रत कथा।',
    descriptionHi: 'नेपाल और हिमालयी परंपरा में पौष पूर्णिमा से माघ पूर्णिमा तक एक मास तक प्रतिदिन पाठ किया जाने वाला पावन व्रत कथा पर्व।',
    category: 'VRATA',
    region: 'NEPAL',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 10,
    lunarPaksha: 'SHUKLA',
    lunarTithi: 15,
    durationDays: 30,
    earlyReminderDays: 7,
    earlyReminderEn: 'Shree Swasthani Brata Katha begins soon. Prepare your sanctuary and begin Chapter 1 on Paush Purnima.',
    earlyReminderNe: 'श्री स्वस्थानी व्रत कथा सुरु हुँदैछ। पौष शुक्ल पूर्णिमाबाट प्रथम अध्याय पाठ गर्न तयार रहनुहोस्।',
    earlyReminderHi: 'श्री स्वस्थानी व्रत कथा शीघ्र आरम्भ हो रही है। पौष पूर्णिमा से प्रथम अध्याय पाठ की तैयारी करें।',
    recommendedScriptureIds: ['shree_swasthani_vrata_katha'],
    isMajor: true,
    sortOrder: 28,
  ),
  AtmaCalendarEvent(
    id: 'nepali_new_year_baisakh',
    titleEn: 'Nepali New Year (Baisakh 1)',
    titleNe: 'नेपाली नयाँ वर्ष (वैशाख १)',
    titleHi: 'नेपाली नववर्ष (बैसाख १)',
    titleSanskrit: 'मेषसङ्क्रान्तिः',
    subtitleEn: 'Bikram Sambat Solar New Year · Mesha Sankranti',
    subtitleNe: 'विक्रम संवत् नयाँ वर्ष · मेष सङ्क्रान्ति',
    subtitleHi: 'विक्रम संवत् नववर्ष · मेष संक्रांति',
    descriptionEn: 'Baisakh 1 (BS) opens a fresh Bikram Sambat solar year — begin with gratitude and Isha Upanishad.',
    descriptionNe: 'विक्रम संवत् नयाँ वर्षको प्रथम दिन — ईशावास्योपनिषद् र आत्मबोधका साथ नववर्षको शान्त आरम्भ गर्नुहोस्।',
    descriptionHi: 'विक्रम संवत् नववर्ष और मेष संक्रांति के पावन दिवस पर ईशावास्योपनिषद् का स्वाध्याय करें।',
    category: 'SANKRANTI',
    region: 'NEPAL',
    dateType: 'FIXED_BS',
    bsMonth: 1,
    bsDay: 1,
    earlyReminderDays: 7,
    earlyReminderEn: 'Nepali New Year (Baisakh 1 BS) is approaching. Set a calm daily scripture Sankalpa.',
    earlyReminderNe: 'नेपाली नयाँ वर्ष (वैशाख १) नजिकिँदैछ। दैनिक स्वाध्यायको सुन्दर सङ्कल्प तय गर्नुहोस्।',
    earlyReminderHi: 'नेपाली नववर्ष (बैसाख १) निकट है। दैनिक स्वाध्याय का पावन संकल्प लें।',
    recommendedScriptureIds: ['isha', 'atmabodha'],
    isMajor: true,
    sortOrder: 29,
  ),
  AtmaCalendarEvent(
    id: 'nepal_sambat_new_year',
    titleEn: 'Nepal Sambat New Year · Mha Puja',
    titleNe: 'नेपाल संवत् नयाँ वर्ष · म्हः पूजा',
    titleHi: 'नेपाल संवत् नववर्ष · म्हः पूजा',
    titleSanskrit: 'नेपालसंवत्सरारम्भः',
    subtitleEn: 'Kachhala Thwa 1 · Nhu Daya Bhintuna & honoring the Self within',
    subtitleNe: 'न्हू दँया भिन्तुना · आत्म-पूजाको पावन पर्व',
    subtitleHi: 'न्हू दँया भिन्तुना · आत्म-पूजा का पावन पर्व',
    descriptionEn: 'Kartika Shukla Pratipada marks the Nepal Sambat New Year and Mha Puja — reverencing the Atman within.',
    descriptionNe: 'कछला थ्व प्रतिपदाका दिन नेपाल संवत् नयाँ वर्ष तथा आफ्नै आत्मतत्त्वको पूजा (म्हः पूजा) मनाइन्छ।',
    descriptionHi: 'कार्तिक शुक्ल प्रतिपदा को नेपाल संवत् नववर्ष और आत्म-पूजा (म्हः पूजा) मनाई जाती है।',
    category: 'CULTURAL',
    region: 'NEPAL',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 8,
    lunarPaksha: 'SHUKLA',
    lunarTithi: 1,
    earlyReminderDays: 7,
    earlyReminderEn: 'Nepal Sambat New Year & Mha Puja are approaching. Contemplate Atma Bodha — knowing the Self within.',
    earlyReminderNe: 'नेपाल संवत् नयाँ वर्ष र म्हः पूजा नजिकिँदैछ। आत्मबोधको स्वाध्याय गर्न तयार रहनुहोस्।',
    earlyReminderHi: 'नेपाल संवत् नववर्ष एवं म्हः पूजा निकट हैं। आत्मबोध के स्वाध्याय की तैयारी करें।',
    recommendedScriptureIds: ['atmabodha', 'isha'],
    isMajor: true,
    sortOrder: 30,
  ),
  AtmaCalendarEvent(
    id: 'saune_sankranti',
    titleEn: 'Saune Sankranti',
    titleNe: 'साउने सङ्क्रान्ति',
    titleHi: 'कर्क संक्रांति (दक्षिणायन)',
    titleSanskrit: 'कर्कसङ्क्रान्तिः',
    subtitleEn: 'Shrawan 1 (BS) · Dakshinayana solar transition and inward reflection',
    subtitleNe: 'साउन १ (वि.सं.) · दक्षिणायन आरम्भ र अन्तर्मुखी साधना',
    subtitleHi: 'दक्षिणायन आरम्भ · अंतर्मुखी साधना का पावन समय',
    descriptionEn: 'Shrawan 1 of Bikram Sambat marks Dakshinayana — the contemplative monsoon season of steady inner study.',
    descriptionNe: 'साउन १ गते दक्षिणायन आरम्भसँगै साउने सङ्क्रान्ति मनाइन्छ — शान्त स्वाध्याय र साधनाको ऋतु।',
    descriptionHi: 'कर्क संक्रांति (दक्षिणायन) से अंतर्मुखी साधना और शांत स्वाध्याय के ऋतु का आरम्भ होता है।',
    category: 'SANKRANTI',
    region: 'NEPAL',
    dateType: 'FIXED_BS',
    bsMonth: 4,
    bsDay: 1,
    earlyReminderDays: 7,
    earlyReminderEn: 'Saune Sankranti (Shrawan 1 BS) is approaching — welcome the contemplative season of Dakshinayana.',
    earlyReminderNe: 'साउने सङ्क्रान्ति (साउन १) नजिकिँदैछ — दक्षिणायन साधनाको स्वागत गर्नुहोस्।',
    earlyReminderHi: 'कर्क संक्रांति निकट है — दक्षिणायन की शांत साधना का स्वागत करें।',
    recommendedScriptureIds: ['prashna', 'taittiriya'],
    isMajor: false,
    sortOrder: 31,
  ),
  AtmaCalendarEvent(
    id: 'fulpati_dashain',
    titleEn: 'Fulpati',
    titleNe: 'फूलपाती (सप्तमी)',
    titleHi: 'फूलपाती · महासप्तमी',
    titleSanskrit: 'महासप्तमी',
    subtitleEn: 'Ashwin Shukla Saptami · Welcoming the sacred nine-plant offering of Dashain',
    subtitleNe: 'आश्विन शुक्ल सप्तमी · बडादशैँको सातौँ पावन दिवस',
    subtitleHi: 'आश्विन शुक्ल सप्तमी · नवरात्रि महासप्तमी',
    descriptionEn: 'Ashwin Shukla Saptami marks Fulpati across Nepal, ushering in the main days of Bada Dashain.',
    descriptionNe: 'आश्विन शुक्ल सप्तमीका दिन नवपत्रिका (फूलपाती) भित्र्याई बडादशैँको मुख्य उत्सव सुरु गरिन्छ।',
    descriptionHi: 'आश्विन शुक्ल सप्तमी को महासप्तमी एवं नवपत्रिका पूजन का पावन दिवस मनाया जाता है।',
    category: 'FESTIVAL',
    region: 'NEPAL',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 7,
    lunarPaksha: 'SHUKLA',
    lunarTithi: 7,
    earlyReminderDays: 7,
    earlyReminderEn: 'Fulpati (Dashain Saptami) is approaching — prepare your home and heart for the sacred festival.',
    earlyReminderNe: 'फूलपाती नजिकिँदैछ — बडादशैँको पावन उत्सवका लागि तयार रहनुहोस्।',
    earlyReminderHi: 'महासप्तमी (फूलपाती) निकट है — पावन पर्व की तैयारी करें।',
    recommendedScriptureIds: ['kena'],
    isMajor: false,
    sortOrder: 32,
  ),
  AtmaCalendarEvent(
    id: 'kushe_aunsi',
    titleEn: 'Kushe Aunsi',
    titleNe: 'कुशे औँसी (बुबाको मुख हेर्ने दिन)',
    titleHi: 'कुशोत्पाटिनी अमावस्या',
    titleSanskrit: 'कुशोत्पाटिनी अमावस्या',
    subtitleEn: 'Bhadra Krishna Amavasya · Honoring fathers and gathering sacred Kusha grass',
    subtitleNe: 'भाद्र कृष्ण औँसी · पिताप्रति सम्मान र पवित्र कुश ग्रहण',
    subtitleHi: 'भाद्रपद कृष्ण अमावस्या · पितृ सम्मान एवं कुश ग्रहण',
    descriptionEn: 'Revered across Nepal as Father’s Day (Gokarna Aunsi) and the gathering of sacred Kusha grass for yearly rituals.',
    descriptionNe: 'नेपालभर पिताप्रति कृतज्ञता व्यक्त गर्ने र पवित्र कुश भित्र्याउने भाद्र कृष्ण औँसी।',
    descriptionHi: 'भाद्रपद कृष्ण अमावस्या पर पितृ सम्मान तथा वैदिक अनुष्ठान हेतु पवित्र कुश ग्रहण किया जाता है।',
    category: 'CULTURAL',
    region: 'NEPAL',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 5,
    lunarPaksha: 'KRISHNA',
    lunarTithi: 15,
    earlyReminderDays: 7,
    earlyReminderEn: 'Kushe Aunsi (Gokarna Aunsi) is approaching — pause in gratitude for father and ancestors.',
    earlyReminderNe: 'कुशे औँसी नजिकिँदैछ — पिता र पितृहरूप्रति कृतज्ञता व्यक्त गर्न तयार रहनुहोस्।',
    earlyReminderHi: 'कुशोत्पाटिनी अमावस्या निकट है — पितृ सम्मान और कृतज्ञता का स्मरण करें।',
    recommendedScriptureIds: ['taittiriya', 'katha'],
    isMajor: false,
    sortOrder: 33,
  ),
  AtmaCalendarEvent(
    id: 'pongal_uttarayana',
    titleEn: 'Pongal · Uttarayana',
    titleNe: 'पोंगल · उत्तरायण पर्व',
    titleHi: 'पोंगल · उत्तरायण पर्व',
    titleSanskrit: 'उत्तरायणपर्व',
    subtitleEn: 'January 14 · Thanksgiving to Surya and nature’s abundance',
    subtitleNe: 'जनवरी १४ · सूर्य र प्रकृतिप्रति कृतज्ञताको पर्व',
    subtitleHi: '१४ जनवरी · सूर्य देव और प्रकृति के प्रति कृतज्ञता का पर्व',
    descriptionEn: 'Celebrated across South India as Thai Pongal, honoring Surya and the sun’s northward ascent.',
    descriptionNe: 'दक्षिण भारतमा सूर्यको उत्तरायण गमन र प्रकृतिप्रति कृतज्ञता व्यक्त गर्दै पोंगल पर्व मनाइन्छ।',
    descriptionHi: 'दक्षिण भारत में सूर्य के उत्तरायण गमन और प्रकृति के प्रति कृतज्ञता के रूप में पोंगल मनाया जाता है।',
    category: 'SANKRANTI',
    region: 'INDIA',
    dateType: 'FIXED_AD',
    adMonth: 1,
    adDay: 14,
    earlyReminderDays: 7,
    earlyReminderEn: 'Pongal & Uttarayana are approaching — offer gratitude through Isha and Katha Upanishads.',
    earlyReminderNe: 'पोंगल र उत्तरायण नजिकिँदैछ — ईशावास्य र कठोपनिषद्को स्मरण गर्नुहोस्।',
    earlyReminderHi: 'पोंगल और उत्तरायण निकट हैं — ईशावास्य और कठोपनिषद् के स्वाध्याय की तैयारी करें।',
    recommendedScriptureIds: ['isha', 'katha'],
    isMajor: true,
    sortOrder: 34,
  ),
  AtmaCalendarEvent(
    id: 'ugadi_gudi_padwa',
    titleEn: 'Ugadi · Gudi Padwa',
    titleNe: 'उगादि · गुडी पाडवा',
    titleHi: 'उगादि · गुड़ी पड़वा',
    titleSanskrit: 'युगादिः',
    subtitleEn: 'Chaitra Shukla Pratipada · Lunar New Year across India',
    subtitleNe: 'चैत्र शुक्ल प्रतिपदा · भारतीय चान्द्र नववर्ष',
    subtitleHi: 'चैत्र शुक्ल प्रतिपदा · भारतीय चान्द्र नववर्ष (नव संवत्सर)',
    descriptionEn: 'Marks the start of the new lunar year (Samvatsara) across India — embracing life’s sweet and bitter with equanimity.',
    descriptionNe: 'चैत्र शुक्ल प्रतिपदाका दिन भारतका विविध भूभागमा उगादि र गुडी पाडवा नववर्षका रूपमा मनाइन्छ।',
    descriptionHi: 'चैत्र शुक्ल प्रतिपदा को भारत में नव संवत्सर (उगादि / गुड़ी पड़वा) के रूप में समभाव के संकल्प के साथ मनाया जाता है।',
    category: 'FESTIVAL',
    region: 'INDIA',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 1,
    lunarPaksha: 'SHUKLA',
    lunarTithi: 1,
    earlyReminderDays: 7,
    earlyReminderEn: 'Ugadi & Gudi Padwa are approaching — welcome the new lunar year with a clear Sankalpa.',
    earlyReminderNe: 'उगादि र गुडी पाडवा नजिकिँदैछ — नववर्षको शान्त सङ्कल्प तयार गर्नुहोस्।',
    earlyReminderHi: 'उगादि और गुड़ी पड़वा निकट हैं — नव संवत्सर के शांत संकल्प की तैयारी करें।',
    recommendedScriptureIds: ['gita', 'atmabodha'],
    isMajor: true,
    sortOrder: 35,
  ),
  AtmaCalendarEvent(
    id: 'ganesh_chaturthi',
    titleEn: 'Ganesh Chaturthi',
    titleNe: 'गणेश चतुर्थी',
    titleHi: 'गणेश चतुर्थी',
    titleSanskrit: 'गणेशचतुर्थी',
    subtitleEn: 'Bhadrapada Shukla Chaturthi · Wisdom and removal of inner obstacles',
    subtitleNe: 'भाद्र शुक्ल चतुर्थी · बुद्धि र विघ्ननिवारणको पावन पर्व',
    subtitleHi: 'भाद्रपद शुक्ल चतुर्थी · विवेक और विघ्ननिवारण का पावन पर्व',
    descriptionEn: 'Honors Shri Ganesha as the auspicious symbol of Viveka (discernment) and obstacle-free inquiry.',
    descriptionNe: 'भाद्रपद शुक्ल चतुर्थीका दिन विवेक र विघ्ननिवारणका प्रतीक श्रीगणेशको वन्दना गरिन्छ।',
    descriptionHi: 'भाद्रपद शुक्ल चतुर्थी पर विवेक और विघ्नहर्ता श्रीगणेश की वंदना के साथ स्वाध्याय किया जाता है।',
    category: 'FESTIVAL',
    region: 'INDIA',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 6,
    lunarPaksha: 'SHUKLA',
    lunarTithi: 4,
    earlyReminderDays: 7,
    earlyReminderEn: 'Ganesh Chaturthi is approaching — invoke clarity and discernment for your study.',
    earlyReminderNe: 'गणेश चतुर्थी नजिकिँदैछ — विवेक र स्पष्टताको कामनासहित तयार रहनुहोस्।',
    earlyReminderHi: 'गणेश चतुर्थी निकट है — विवेक और स्पष्टता के लिए स्वाध्याय की तैयारी करें।',
    recommendedScriptureIds: ['tattvabodha', 'mundaka'],
    isMajor: true,
    sortOrder: 36,
  ),
  AtmaCalendarEvent(
    id: 'sharad_purnima',
    titleEn: 'Sharad Purnima',
    titleNe: 'शरद पूर्णिमा (कोजाग्रत पूर्णिमा)',
    titleHi: 'शरद पूर्णिमा · कोजागरी पूर्णिमा',
    titleSanskrit: 'शरत्पूर्णिमा',
    subtitleEn: 'Ashwin Shukla Purnima · Autumn full moon of serenity and grace',
    subtitleNe: 'आश्विन शुक्ल पूर्णिमा · शरद ऋतुको निर्मल पूर्णचन्द्र',
    subtitleHi: 'आश्विन शुक्ल पूर्णिमा · शरद ऋतु की निर्मल अमृत पूर्णिमा',
    descriptionEn: 'Revered across India as the brightest autumn full moon — ideal for quiet contemplation on Chandogya Upanishad.',
    descriptionNe: 'आश्विन शुक्ल पूर्णिमाको निर्मल रात्रिमा शान्त ध्यान र छान्दोग्य उपनिषद्को मनन गरिन्छ।',
    descriptionHi: 'आश्विन शुक्ल पूर्णिमा की निर्मल रात्रि में शांत ध्यान और छान्दोग्य उपनिषद् का स्वाध्याय अत्यंत शुभ माना जाता है।',
    category: 'PURNIMA',
    region: 'INDIA',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 7,
    lunarPaksha: 'SHUKLA',
    lunarTithi: 15,
    earlyReminderDays: 7,
    earlyReminderEn: 'Sharad Purnima is approaching — pause beneath the autumn full moon for quiet reflection.',
    earlyReminderNe: 'शरद पूर्णिमा नजिकिँदैछ — शान्त मननका लागि समय छुट्याउनुहोस्।',
    earlyReminderHi: 'शरद पूर्णिमा निकट है — शांत चिंतन के लिए समय निर्धारित करें।',
    recommendedScriptureIds: ['chandogya', 'isha'],
    isMajor: false,
    sortOrder: 37,
  ),
  AtmaCalendarEvent(
    id: 'dattatreya_jayanti',
    titleEn: 'Shri Dattatreya Jayanti',
    titleNe: 'श्री दत्तात्रेय जयन्ती',
    titleHi: 'श्री दत्तात्रेय जयंती',
    titleSanskrit: 'दत्तात्रेयजयन्ती',
    subtitleEn: 'Margashirsha Purnima · Sage of the Avadhuta Gita and 24 natural Gurus',
    subtitleNe: 'मार्गशीर्ष पूर्णिमा · अवधूत गीताका आदि गुरुको स्मरण',
    subtitleHi: 'मार्गशीर्ष पूर्णिमा · अवधूत गीता के उपदेशक श्री दत्तात्रेय का पर्व',
    descriptionEn: 'Margashirsha Shukla Purnima honors Bhagavan Dattatreya, speaker of the Avadhuta Gita who learned from all of nature.',
    descriptionNe: 'मार्गशीर्ष शुक्ल पूर्णिमाका दिन अवधूत गीताका उपदेशक श्री दत्तात्रेयको स्मरण र स्वाध्याय गरिन्छ।',
    descriptionHi: 'मार्गशीर्ष शुक्ल पूर्णिमा पर अवधूत गीता के उपदेशक भगवान दत्तात्रेय का स्मरण व स्वाध्याय किया जाता है।',
    category: 'JAYANTI',
    region: 'INDIA',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 9,
    lunarPaksha: 'SHUKLA',
    lunarTithi: 15,
    earlyReminderDays: 7,
    earlyReminderEn: 'Shri Dattatreya Jayanti is approaching — revisit the non-dual songs of the Avadhuta Gita.',
    earlyReminderNe: 'श्री दत्तात्रेय जयन्ती नजिकिँदैछ — अवधूत गीता अध्ययनको तयारी गर्नुहोस्।',
    earlyReminderHi: 'श्री दत्तात्रेय जयंती निकट है — अवधूत गीता के स्वाध्याय की तैयारी करें।',
    recommendedScriptureIds: ['avadhuta_gita', 'ashtavakra_gita'],
    isMajor: false,
    sortOrder: 38,
  ),
  AtmaCalendarEvent(
    id: 'mahalaya_amavasya',
    titleEn: 'Mahalaya Amavasya',
    titleNe: 'सोह्र श्राद्ध समाप्ति (महालय औँसी)',
    titleHi: 'महालय अमावस्या · सर्वपितृ अमावस्या',
    titleSanskrit: 'सर्वपितृ अमावस्या',
    subtitleEn: 'Ashwin Krishna Amavasya · Gratitude to ancestors and lineage',
    subtitleNe: 'आश्विन कृष्ण औँसी · पितृहरूप्रति कृतज्ञता र स्मरण',
    subtitleHi: 'आश्विन कृष्ण अमावस्या · समस्त पूर्वजों के प्रति कृतज्ञता और स्मरण',
    descriptionEn: 'Marks the culmination of Pitru Paksha on the eve of Sharad Navaratri — a day of quiet remembrance and gratitude.',
    descriptionNe: 'शारदीय नवरात्रिको पूर्वसन्ध्यामा पितृहरूप्रति कृतज्ञता र शान्त स्मरण गर्ने पावन औँसी।',
    descriptionHi: 'शारदीय नवरात्रि की पूर्वसंध्या पर समस्त पूर्वजों के प्रति कृतज्ञता व शांत स्मरण का पावन दिवस।',
    category: 'VRATA',
    region: 'INDIA',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 6,
    lunarPaksha: 'KRISHNA',
    lunarTithi: 15,
    earlyReminderDays: 7,
    earlyReminderEn: 'Mahalaya (Sarva Pitru) Amavasya is approaching — pause in quiet gratitude for your lineage.',
    earlyReminderNe: 'महालय औँसी नजिकिँदैछ — पितृस्मरण र कृतज्ञताको तयारी गर्नुहोस्।',
    earlyReminderHi: 'महालय (सर्वपितृ) अमावस्या निकट है — पूर्वजों के प्रति शांत कृतज्ञता की तैयारी करें।',
    recommendedScriptureIds: ['katha', 'gita'],
    isMajor: false,
    sortOrder: 39,
  ),
  AtmaCalendarEvent(
    id: 'hanuman_jayanti',
    titleEn: 'Hanuman Jayanti',
    titleNe: 'हनुमान् जयन्ती',
    titleHi: 'हनुमान जयंती',
    titleSanskrit: 'हनुमज्जयन्ती',
    subtitleEn: 'Chaitra Purnima · Fearless devotion, strength, and selfless service',
    subtitleNe: 'चैत्र शुक्ल पूर्णिमा · निडर भक्ति, बल र निःस्वार्थ सेवाको दिवस',
    subtitleHi: 'चैत्र शुक्ल पूर्णिमा · निर्भय भक्ति, बल और निःस्वार्थ सेवा का पावन दिवस',
    descriptionEn: 'Celebrates Shri Hanuman — embodiment of unwavering bhakti, humility, and steady intellect dedicated to Dharma.',
    descriptionNe: 'अटुट भक्ति, विनम्रता र धर्मप्रति समर्पित स्थिर बुद्धिका प्रतीक श्री हनुमान्‌को पावन जयन्ती।',
    descriptionHi: 'अटूट भक्ति, विनम्रता और धर्म के प्रति समर्पित स्थिर बुद्धि के प्रतीक श्री हनुमान की पावन जयंती।',
    category: 'JAYANTI',
    region: 'BOTH',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 1,
    lunarPaksha: 'SHUKLA',
    lunarTithi: 15,
    earlyReminderDays: 7,
    earlyReminderEn: 'Hanuman Jayanti is approaching — reflect on fearless devotion and Karma Yoga.',
    earlyReminderNe: 'हनुमान् जयन्ती नजिकिँदैछ — निडर भक्ति र कर्मयोगको मनन गर्नुहोस्।',
    earlyReminderHi: 'हनुमान जयंती निकट है — निर्भय भक्ति और कर्मयोग का चिंतन करें।',
    recommendedScriptureIds: ['gita', 'bhaja_govindam'],
    isMajor: true,
    sortOrder: 43,
  ),
  AtmaCalendarEvent(
    id: 'matatirtha_aunsi',
    titleEn: 'Matatirtha Aunsi · Mother’s Day',
    titleNe: 'मातातीर्थ औँसी (आमाको मुख हेर्ने दिन)',
    titleHi: 'मातातीर्थ अमावस्या',
    titleSanskrit: 'मातातीर्थ अमावस्या',
    subtitleEn: 'Vaishakha Krishna Amavasya · Reverence and gratitude to mothers',
    subtitleNe: 'वैशाख कृष्ण औँसी · मातृभक्ति, कृतज्ञता र स्मरणको पावन दिन',
    subtitleHi: 'वैशाख कृष्ण अमावस्या · मातृभक्ति, कृतज्ञता और स्मरण का पावन दिवस',
    descriptionEn: 'A cherished Nepali observance honoring living mothers with blessings and remembering departed mothers with deep gratitude.',
    descriptionNe: 'जीवित आमाप्रति सम्मान र दिवङ्गत आमाको पावन स्मरण गर्दै कृतज्ञता अर्पण गर्ने नेपाली संस्कृति।',
    descriptionHi: 'माताओं के प्रति सम्मान और दिवंगत माताओं के स्मरण व कृतज्ञता का पावन पर्व।',
    category: 'CULTURAL',
    region: 'NEPAL',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 1,
    lunarPaksha: 'KRISHNA',
    lunarTithi: 15,
    earlyReminderDays: 7,
    earlyReminderEn: 'Matatirtha Aunsi is approaching — honor your mother with gratitude and reverence.',
    earlyReminderNe: 'मातातीर्थ औँसी नजिकिँदैछ — मातृसम्मान र कृतज्ञताको तयारी गर्नुहोस्।',
    earlyReminderHi: 'मातातीर्थ अमावस्या निकट है — मातृभक्ति और कृतज्ञता का स्मरण करें।',
    recommendedScriptureIds: ['taittiriya', 'gita'],
    isMajor: true,
    sortOrder: 44,
  ),
  AtmaCalendarEvent(
    id: 'nirjala_ekadashi',
    titleEn: 'Nirjala Ekadashi',
    titleNe: 'निर्जला एकादशी',
    titleHi: 'निर्जला एकादशी',
    titleSanskrit: 'निर्जला एकादशी',
    subtitleEn: 'Jyeshtha Shukla Ekadashi · Peak austerity, restraint, and inner clarity',
    subtitleNe: 'ज्येष्ठ शुक्ल एकादशी · संयम, तप र आत्मशुद्धिको श्रेष्ठ एकादशी',
    subtitleHi: 'ज्येष्ठ शुक्ल एकादशी · संयम, तप और आत्मशुद्धि की श्रेष्ठ एकादशी',
    descriptionEn: 'Known as Bhimseni Ekadashi, this sacred day inspires disciplined self-mastery, charity, and quiet study of the Gita.',
    descriptionNe: 'भीमसेनी एकादशीका रूपमा प्रसिद्ध यो दिन संयम, दान र गीता स्वाध्यायका लागि विशेष मानिन्छ।',
    descriptionHi: 'भीमसेनी एकादशी के रूप में प्रसिद्ध यह तिथि संयम, दान और गीता स्वाध्याय के लिए विशेष मानी जाती है।',
    category: 'EKADASHI',
    region: 'BOTH',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 3,
    lunarPaksha: 'SHUKLA',
    lunarTithi: 11,
    earlyReminderDays: 7,
    earlyReminderEn: 'Nirjala Ekadashi is approaching — prepare for quiet restraint and sacred reading.',
    earlyReminderNe: 'निर्जला एकादशी नजिकिँदैछ — संयम र स्वाध्यायको तयारी गर्नुहोस्।',
    earlyReminderHi: 'निर्जला एकादशी निकट है — संयम और स्वाध्याय की तैयारी करें।',
    recommendedScriptureIds: ['gita', 'atman_bodha'],
    isMajor: false,
    sortOrder: 45,
  ),
  AtmaCalendarEvent(
    id: 'harishayani_ekadashi',
    titleEn: 'Harishayani Ekadashi · Tulasi Ropana',
    titleNe: 'हरिशयनी एकादशी (तुलसी रोपण)',
    titleHi: 'देवशयनी एकादशी · चातुर्मास आरंभ',
    titleSanskrit: 'हरिशयनी एकादशी',
    subtitleEn: 'Ashadha Shukla Ekadashi · Beginning of Chaturmas and inward sadhana',
    subtitleNe: 'आषाढ शुक्ल एकादशी · तुलसी रोपण र चतुर्मास व्रतको आरम्भ',
    subtitleHi: 'आषाढ़ शुक्ल एकादशी · चातुर्मास और साधना काल का आरंभ',
    descriptionEn: 'Marks the start of the four-month Chaturmas season of steady contemplation, Tulasi planting, and scriptural discipline.',
    descriptionNe: 'घरआँगनमा तुलसी रोप्दै चार महिने चतुर्मास साधना र स्वाध्याय आरम्भ गर्ने पावन एकादशी।',
    descriptionHi: 'चार मास के चातुर्मास साधना काल, संयम और शास्त्र स्वाध्याय के आरंभ की पावन एकादशी।',
    category: 'EKADASHI',
    region: 'BOTH',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 4,
    lunarPaksha: 'SHUKLA',
    lunarTithi: 11,
    earlyReminderDays: 7,
    earlyReminderEn: 'Harishayani Ekadashi is approaching — set a steady Chaturmas study sankalpa.',
    earlyReminderNe: 'हरिशयनी एकादशी नजिकिँदैछ — तुलसी रोपण र चतुर्मास स्वाध्याय सङ्कल्पको तयारी गर्नुहोस्।',
    earlyReminderHi: 'देवशयनी एकादशी निकट है — चातुर्मास स्वाध्याय संकल्प की तैयारी करें।',
    recommendedScriptureIds: ['gita', 'vivekachudamani'],
    isMajor: true,
    sortOrder: 46,
  ),
  AtmaCalendarEvent(
    id: 'nag_panchami',
    titleEn: 'Nag Panchami',
    titleNe: 'नाग पञ्चमी',
    titleHi: 'नाग पंचमी',
    titleSanskrit: 'नागपञ्चमी',
    subtitleEn: 'Shravana Shukla Panchami · Harmony with nature and pranic vitality',
    subtitleNe: 'श्रावण शुक्ल पञ्चमी · प्रकृति संरक्षण र नागपूजनको पावन पर्व',
    subtitleHi: 'श्रावण शुक्ल पंचमी · प्रकृति के प्रति श्रद्धा और प्राण-ऊर्जा का पर्व',
    descriptionEn: 'Honors the sacred serpent deities symbolizing ecological balance, monsoon abundance, and awakened pranic energy.',
    descriptionNe: 'प्रकृति सन्तुलन, वर्षा र प्राणशक्तिका प्रतीक नागदेवताको पूजन गर्ने परम्परागत पर्व।',
    descriptionHi: 'प्रकृति संतुलन, वर्षा और प्राणशक्ति के प्रतीक नागदेवता के पूजन का पारंपरिक पर्व।',
    category: 'FESTIVAL',
    region: 'BOTH',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 5,
    lunarPaksha: 'SHUKLA',
    lunarTithi: 5,
    earlyReminderDays: 7,
    earlyReminderEn: 'Nag Panchami is approaching — pause in gratitude for nature’s sacred balance.',
    earlyReminderNe: 'नाग पञ्चमी नजिकिँदैछ — प्रकृतिप्रति श्रद्धा र कृतज्ञताको पर्व।',
    earlyReminderHi: 'नाग पंचमी निकट है — प्रकृति के प्रति श्रद्धा और कृतज्ञता का पर्व।',
    recommendedScriptureIds: ['isha', 'gita'],
    isMajor: false,
    sortOrder: 47,
  ),
  AtmaCalendarEvent(
    id: 'rishi_panchami',
    titleEn: 'Rishi Panchami',
    titleNe: 'ऋषि पञ्चमी',
    titleHi: 'ऋषि पंचमी',
    titleSanskrit: 'ऋषिपञ्चमी',
    subtitleEn: 'Bhadrapada Shukla Panchami · Reverence to the Saptarishis of the Vedas',
    subtitleNe: 'भाद्र शुक्ल पञ्चमी · सप्तर्षि र वैदिक ज्ञान परम्पराप्रति कृतज्ञता',
    subtitleHi: 'भाद्रपद शुक्ल पंचमी · सप्तर्षियों और वैदिक ज्ञान परंपरा के प्रति श्रद्धा',
    descriptionEn: 'Dedicated to the Seven Sages (Saptarishis) who preserved the Vedic and Upanishadic vision for humanity.',
    descriptionNe: 'वैदिक र उपनिषद् ज्ञानको रक्षा गर्ने सप्तर्षिहरूप्रति श्रद्धा अर्पण गर्ने पावन दिन।',
    descriptionHi: 'वैदिक और उपनिषद ज्ञान के संरक्षक सप्तर्षियों के प्रति श्रद्धा अर्पण का पावन दिवस।',
    category: 'VRATA',
    region: 'BOTH',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 6,
    lunarPaksha: 'SHUKLA',
    lunarTithi: 5,
    earlyReminderDays: 7,
    earlyReminderEn: 'Rishi Panchami is approaching — honor the Vedic seers through Upanishad study.',
    earlyReminderNe: 'ऋषि पञ्चमी नजिकिँदैछ — उपनिषद् स्वाध्यायमार्फत ऋषि परम्पराको स्मरण गर्नुहोस्।',
    earlyReminderHi: 'ऋषि पंचमी निकट है — उपनिषद स्वाध्याय द्वारा ऋषि परंपरा का स्मरण करें।',
    recommendedScriptureIds: ['mundaka', 'taittiriya'],
    isMajor: false,
    sortOrder: 48,
  ),
  AtmaCalendarEvent(
    id: 'maha_navami',
    titleEn: 'Maha Navami',
    titleNe: 'महानवमी',
    titleHi: 'महानवमी',
    titleSanskrit: 'महानवमी',
    subtitleEn: 'Ashwin Shukla Navami · Ninth day of Navaratri & reverence for instruments of work',
    subtitleNe: 'आश्विन शुक्ल नवमी · बडादशैँको नवौँ दिन र कर्मसाधनको पूजन',
    subtitleHi: 'आश्विन शुक्ल नवमी · नवरात्रि की नवमी और कर्म-साधनों का पूजन',
    descriptionEn: 'Culminates the nine nights of Navaratri with Ayudha/Vishwakarma reverence — seeing every tool and duty as sacred offering.',
    descriptionNe: 'नवरात्रिको नवौँ दिन आफ्ना कर्मसाधन र सिर्जनाशक्तिलाई ईश्वरीय प्रसादका रूपमा पूजन गर्ने दिन।',
    descriptionHi: 'नवरात्रि के नवें दिन अपने कर्म-साधनों और सृजनशक्ति को ईश्वरार्पण भाव से पूजने का दिवस।',
    category: 'FESTIVAL',
    region: 'BOTH',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 7,
    lunarPaksha: 'SHUKLA',
    lunarTithi: 9,
    earlyReminderDays: 7,
    earlyReminderEn: 'Maha Navami is approaching — offer your daily work and instruments in Karma Yoga.',
    earlyReminderNe: 'महानवमी नजिकिँदैछ — कर्मयोग भावले साधना र पूजनको तयारी गर्नुहोस्।',
    earlyReminderHi: 'महानवमी निकट है — कर्मयोग भाव से पूजन व स्वाध्याय की तैयारी करें।',
    recommendedScriptureIds: ['kena', 'gita'],
    isMajor: true,
    sortOrder: 49,
  ),
  AtmaCalendarEvent(
    id: 'dhanteras_kag_tihar',
    titleEn: 'Dhanteras · Kag Tihar',
    titleNe: 'काग तिहार · धनतेरस',
    titleHi: 'धनतेरस · धन्वंतरि जयंती',
    titleSanskrit: 'धनत्रयोदशी',
    subtitleEn: 'Kartika Krishna Trayodashi · Opening of Tihar & Deepavali, health and well-being',
    subtitleNe: 'कार्तिक कृष्ण त्रयोदशी · यमपञ्चक (तिहार) को शुभारम्भ र आरोग्य कामना',
    subtitleHi: 'कार्तिक कृष्ण त्रयोदशी · दीपोत्सव का शुभारंभ और आरोग्य की कामना',
    descriptionEn: 'Opens the five-day Festival of Lights with gratitude for health (Dhanvantari), prosperity, and kinship with all creatures.',
    descriptionNe: 'पाँच दिने तिहारको शुभारम्भ गर्दै स्वास्थ्य, समृद्धि र समस्त प्राणीप्रति सद्भाव व्यक्त गर्ने दिन।',
    descriptionHi: 'पंचदिवसीय दीपोत्सव के आरंभ पर आरोग्य (धन्वंतरि), समृद्धि और सद्भाव की कामना का पावन दिवस।',
    category: 'FESTIVAL',
    region: 'BOTH',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 7,
    lunarPaksha: 'KRISHNA',
    lunarTithi: 13,
    earlyReminderDays: 7,
    earlyReminderEn: 'Dhanteras & Kag Tihar are approaching — welcome the Festival of Lights with inner clarity.',
    earlyReminderNe: 'काग तिहार र धनतेरस नजिकिँदैछ — यमपञ्चकको पावन स्वागत गर्नुहोस्।',
    earlyReminderHi: 'धनतेरस निकट है — दीपोत्सव का स्वागत आरोग्य और कृतज्ञता के साथ करें।',
    recommendedScriptureIds: ['isha', 'gita'],
    isMajor: true,
    sortOrder: 50,
  ),
  AtmaCalendarEvent(
    id: 'kukur_tihar_naraka_chaturdashi',
    titleEn: 'Kukur Tihar · Naraka Chaturdashi',
    titleNe: 'कुकुर तिहार · नरक चतुर्दशी',
    titleHi: 'नरक चतुर्दशी · छोटी दिवाली',
    titleSanskrit: 'नरकचतुर्दशी',
    subtitleEn: 'Kartika Krishna Chaturdashi · Compassion toward animals and dispelling inner darkness',
    subtitleNe: 'कार्तिक कृष्ण चतुर्दशी · प्राणीदया, निष्ठा र अज्ञान निवारणको दिन',
    subtitleHi: 'कार्तिक कृष्ण चतुर्दशी · आंतरिक अंधकार निवारण और प्रकाश का पर्व',
    descriptionEn: 'Celebrated in Nepal as Kukur Tihar honoring dogs as faithful guardians, and across India as Naraka Chaturdashi celebrating light over darkness.',
    descriptionNe: 'नेपालमा निष्ठावान् कुकुरको पूजन र भारतमा अज्ञानरूपी अन्धकारमाथि प्रकाशको विजयका रूपमा मनाइने दिन।',
    descriptionHi: 'अज्ञान रूपी अंधकार पर प्रकाश की विजय और समस्त प्राणियों के प्रति करुणा का पावन पर्व।',
    category: 'FESTIVAL',
    region: 'BOTH',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 7,
    lunarPaksha: 'KRISHNA',
    lunarTithi: 14,
    earlyReminderDays: 7,
    earlyReminderEn: 'Kukur Tihar & Naraka Chaturdashi are approaching — honor compassion and inner light.',
    earlyReminderNe: 'कुकुर तिहार नजिकिँदैछ — प्राणीप्रेम र प्रकाशको उत्सव।',
    earlyReminderHi: 'नरक चतुर्दशी निकट है — प्रकाश और करुणा के उत्सव की तैयारी करें।',
    recommendedScriptureIds: ['gita', 'isha'],
    isMajor: true,
    sortOrder: 51,
  ),
  AtmaCalendarEvent(
    id: 'chhath_puja',
    titleEn: 'Chhath Puja',
    titleNe: 'छठ पर्व',
    titleHi: 'छठ पूजा · सूर्य षष्ठी',
    titleSanskrit: 'सूर्यषष्ठी',
    subtitleEn: 'Kartika Shukla Shashthi · Offering gratitude to the setting and rising Sun',
    subtitleNe: 'कार्तिक शुक्ल षष्ठी · अस्ताउँदो र उदाउँदो सूर्यप्रति कृतज्ञताको महापर्व',
    subtitleHi: 'कार्तिक शुक्ल षष्ठी · अस्ताचलगामी और उदीयमान सूर्य को अर्घ्य का महापर्व',
    descriptionEn: 'A deeply austere festival of purity and gratitude honoring Surya — the visible symbol of self-luminous consciousness.',
    descriptionNe: 'अत्यन्त शुद्धता र संयमका साथ अस्ताउँदो र उदाउँदो सूर्यलाई अर्घ्य अर्पण गर्ने लोकआस्थाको महापर्व।',
    descriptionHi: 'अत्यंत पवित्रता और संयम के साथ अस्ताचलगामी व उदीयमान सूर्य को अर्घ्य अर्पित करने का महापर्व।',
    category: 'FESTIVAL',
    region: 'BOTH',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 8,
    lunarPaksha: 'SHUKLA',
    lunarTithi: 6,
    earlyReminderDays: 7,
    earlyReminderEn: 'Chhath Puja is approaching — honor the Sun as the symbol of luminous awareness.',
    earlyReminderNe: 'छठ पर्व नजिकिँदैछ — सूर्य उपासना र कृतज्ञताको तयारी गर्नुहोस्।',
    earlyReminderHi: 'छठ पूजा निकट है — सूर्य उपासना और कृतज्ञता की तैयारी करें।',
    recommendedScriptureIds: ['isha', 'chandogya'],
    isMajor: true,
    sortOrder: 52,
  ),
  AtmaCalendarEvent(
    id: 'vivaha_panchami',
    titleEn: 'Vivaha Panchami',
    titleNe: 'विवाह पञ्चमी',
    titleHi: 'विवाह पंचमी',
    titleSanskrit: 'विवाहपञ्चमी',
    subtitleEn: 'Margashirsha Shukla Panchami · Sacred union of Shri Rama and Mata Sita',
    subtitleNe: 'मार्गशीर्ष शुक्ल पञ्चमी · श्रीराम र माता जानकीको पावन विवाह उत्सव',
    subtitleHi: 'मार्गशीर्ष शुक्ल पंचमी · श्रीराम और माता जानकी का पावन विवाहोत्सव',
    descriptionEn: 'Celebrated with great devotion in Janakpur and Ayodhya, honoring harmony, dharma, and sacred partnership.',
    descriptionNe: 'जनकपुरधाम र अयोध्यामा विशेष श्रद्धाका साथ मनाइने श्रीराम-जानकीको पावन विवाह उत्सव।',
    descriptionHi: 'जनकपुर और अयोध्या में विशेष श्रद्धा से मनाया जाने वाला श्रीराम-जानकी का पावन विवाहोत्सव।',
    category: 'FESTIVAL',
    region: 'BOTH',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 9,
    lunarPaksha: 'SHUKLA',
    lunarTithi: 5,
    earlyReminderDays: 7,
    earlyReminderEn: 'Vivaha Panchami is approaching — reflect on dharma, harmony, and devotion.',
    earlyReminderNe: 'विवाह पञ्चमी नजिकिँदैछ — धर्म र मर्यादाको पावन स्मरण गर्नुहोस्।',
    earlyReminderHi: 'विवाह पंचमी निकट है — धर्म, मर्यादा और भक्ति का स्मरण करें।',
    recommendedScriptureIds: ['gita', 'bhaja_govindam'],
    isMajor: false,
    sortOrder: 53,
  ),
  AtmaCalendarEvent(
    id: 'yomari_punhi_udhauli',
    titleEn: 'Yomari Punhi · Udhauli Parva',
    titleNe: 'योमरी पुन्ही · उधौली पर्व',
    titleHi: 'योमरी पूर्णिमा · उधौली पर्व',
    titleSanskrit: 'धान्यपूर्णिमा',
    subtitleEn: 'Margashirsha Purnima · Harvest thanksgiving and seasonal gratitude',
    subtitleNe: 'मार्गशीर्ष पूर्णिमा · धान्यपूर्णिमा, नयाँ अन्न र प्रकृतिप्रति कृतज्ञता',
    subtitleHi: 'मार्गशीर्ष पूर्णिमा · धान्यपूर्णिमा और फसल के प्रति कृतज्ञता का पर्व',
    descriptionEn: 'A joyful Nepali full-moon harvest celebration offering gratitude for grain, abundance, and seasonal rhythm.',
    descriptionNe: 'नयाँ बाली भित्र्याएपछि प्रकृति र अन्नपूर्णाप्रति कृतज्ञता व्यक्त गर्ने नेपालको पावन पूर्णिमा पर्व।',
    descriptionHi: 'नई फसल के उपरांत प्रकृति और अन्नपूर्णा के प्रति कृतज्ञता व्यक्त करने का पावन पूर्णिमा पर्व।',
    category: 'CULTURAL',
    region: 'NEPAL',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 9,
    lunarPaksha: 'SHUKLA',
    lunarTithi: 15,
    earlyReminderDays: 7,
    earlyReminderEn: 'Yomari Punhi & Udhauli Parva are approaching — offer gratitude for nature’s abundance.',
    earlyReminderNe: 'योमरी पुन्ही र उधौली पर्व नजिकिँदैछ — अन्न र प्रकृतिप्रति कृतज्ञता व्यक्त गर्नुहोस्।',
    earlyReminderHi: 'योमरी पूर्णिमा निकट है — प्रकृति की समृद्धि के प्रति कृतज्ञता व्यक्त करें।',
    recommendedScriptureIds: ['taittiriya', 'isha'],
    isMajor: true,
    sortOrder: 54,
  ),
];
