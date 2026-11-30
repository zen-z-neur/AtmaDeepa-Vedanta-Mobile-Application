import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:drift/drift.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../app_localizations.dart';
import '../database/database.dart';
import 'atma_calendar_service.dart';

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

  List<AtmaUserCalendarEvent> get userEvents => List.unmodifiable(_userEvents);

  /// Loads persisted events & user personal events from Drift (seeding defaults on first launch).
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
          _events = rows.map(AtmaCalendarEvent.fromDrift).toList();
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

  /// Returns active & early-reminder occasions flagged `showOnHome` for the
  /// Homepage Scripture Spotlight card (ordered by active first, then major).
  List<CalendarOccurrence> homepageSpotlights({DateTime? date}) {
    final today = AtmaCalendarService.dateOnly(date ?? DateTime.now());
    final todaySnap = AtmaCalendarService.snapshotFor(today);
    final result = <CalendarOccurrence>[];
    final seen = <String>{};

    for (final ev in eventsOn(todaySnap)) {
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

    for (final occ in activeEarlyReminders(fromDate: today)) {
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

  /// Fetches live `calendar_events` directly from Firestore (published by Studio).
  Future<bool> syncFromFirestore(AppDatabase? db) async {
    if (Firebase.apps.isEmpty) return false;
    try {
      final snap = await FirebaseFirestore.instance
          .collection('calendar_events')
          .get(const GetOptions(source: Source.serverAndCache))
          .timeout(const Duration(seconds: 10));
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

  /// All events active on [snap] (including multi-day observances like Navaratri or Swasthani).
  List<AtmaCalendarEvent> eventsOn(AtmaDateSnapshot snap) {
    final matches = events.where((ev) => ev.isActiveOn(snap)).toList();
    matches.sort((a, b) {
      if (a.isMajor != b.isMajor) return a.isMajor ? -1 : 1;
      return a.sortOrder.compareTo(b.sortOrder);
    });
    return matches;
  }

  /// Upcoming occurrences within [horizonDays] from [fromDate], flagging early reminders.
  List<CalendarOccurrence> upcomingOccurrences({
    DateTime? fromDate,
    int horizonDays = 45,
  }) {
    final start = AtmaCalendarService.dateOnly(fromDate ?? DateTime.now());
    final todaySnap = AtmaCalendarService.snapshotFor(start);
    final seenIds = <String>{};
    final results = <CalendarOccurrence>[];

    // First include any multi-day observance already ongoing today
    for (final ev in eventsOn(todaySnap)) {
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
      for (final ev in events) {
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
      if (a.event.isMajor != b.event.isMajor) return a.event.isMajor ? -1 : 1;
      return a.event.sortOrder.compareTo(b.event.sortOrder);
    });
    return results;
  }

  /// Active early reminders right now (occasions starting within their earlyReminderDays window).
  List<CalendarOccurrence> activeEarlyReminders({DateTime? fromDate}) {
    return upcomingOccurrences(fromDate: fromDate, horizonDays: 15)
        .where((o) => o.isInEarlyReminderWindow)
        .toList();
  }
}

/// Rich, culturally authentic India & Nepal default scriptural calendar events.
/// All editable, extendable, and deletable by the owner from AtmaDeepa Scripture Studio.
const List<AtmaCalendarEvent> kDefaultCalendarEvents = [
  AtmaCalendarEvent(
    id: 'swasthani_brata_arambha',
    titleEn: 'Shree Swasthani Brata Katha Month',
    titleNe: 'श्री स्वस्थानी व्रत कथा आरम्भ',
    titleHi: 'श्री स्वस्थानी व्रत कथा मास',
    titleSanskrit: 'श्रीस्वस्थानीव्रतकथा',
    subtitleEn: 'Paush Shukla Purnima to Magh Shukla Purnima',
    subtitleNe: 'पौष शुक्ल पूर्णिमादेखि माघ शुक्ल पूर्णिमासम्म',
    subtitleHi: 'पौष शुक्ल पूर्णिमा से माघ शुक्ल पूर्णिमा तक',
    descriptionEn:
        'A sacred one-month Himalayan vrata cherished across Nepal, featuring nightly family recitation of Shree Swasthani Brata Katha.',
    descriptionNe:
        'नेपालभर पौष शुक्ल पूर्णिमादेखि माघ शुक्ल पूर्णिमासम्म एक महिनासम्म हरेक साँझ परिवारसँगै पाठ गरिने पवित्र श्री स्वस्थानी व्रत कथा।',
    descriptionHi:
        'नेपाल और हिमालयी परंपरा में पौष पूर्णिमा से माघ पूर्णिमा तक एक मास तक प्रतिदिन पाठ किया जाने वाला पावन व्रत कथा पर्व।',
    category: 'VRATA',
    region: 'NEPAL',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 10, // Pausha
    lunarPaksha: 'SHUKLA',
    lunarTithi: 15, // Purnima
    durationDays: 30,
    earlyReminderDays: 5,
    earlyReminderEn:
        'Shree Swasthani Brata Katha begins soon. Prepare your sanctuary and begin Chapter 1 from Paush Shukla Purnima.',
    earlyReminderNe:
        'श्री स्वस्थानी व्रत कथा सुरु हुँदैछ। पौष शुक्ल पूर्णिमाबाट प्रथम अध्याय पाठ गर्न तयार रहनुहोस्।',
    earlyReminderHi:
        'श्री स्वस्थानी व्रत कथा शीघ्र आरम्भ हो रही है। पौष शुक्ल पूर्णिमा से प्रथम अध्याय के पाठ की तैयारी करें।',
    recommendedScriptureIds: ['swasthani_brata_katha'],
    culturalNoteEn:
        'Devotees observe fasts, bathe at Salinadi (Sankhu), and read one chapter each evening until Magha Purnima.',
    culturalNoteNe:
        'साँखुको शालीनदीमा स्नान गरी एक महिनासम्म प्रतिदिन एक अध्याय पाठ गर्ने परम्परा छ।',
    culturalNoteHi:
        'भक्तजन शालीनदी में स्नान कर एक मास तक प्रतिदिन एक अध्याय का पाठ करते हैं।',
    isMajor: true,
    sortOrder: 1,
  ),
  AtmaCalendarEvent(
    id: 'sharad_navaratri_dashain',
    titleEn: 'Sharad Navaratri & Bada Dashain',
    titleNe: 'घटस्थापना · बडादशैँ (नवरात्रि)',
    titleHi: 'शारदीय नवरात्रि · दुर्गा पूजा',
    titleSanskrit: 'शारदीय नवरात्रिः',
    subtitleEn: 'Nine sacred nights of Devi Mahatmya (Durga Saptashati)',
    subtitleNe: 'दुर्गा सप्तशती (चण्डी) पाठका नौ पवित्र रात्रि',
    subtitleHi: 'दुर्गा सप्तशती (देवी माहात्म्य) पाठ के नौ पावन दिवस',
    descriptionEn:
        'From Ghatasthapana to Vijayadashami, seekers across Nepal and India recite Devi Mahatmya (Chandi Path) invoking the supreme Shakti.',
    descriptionNe:
        'घटस्थापनादेखि विजयादशमीसम्म नेपाल र भारतभर शक्तिस्वरूपा भगवतीको उपासना गर्दै दुर्गा सप्तशती (चण्डी) पाठ गरिन्छ।',
    descriptionHi:
        'घटस्थापना से विजयादशमी तक भारत और नेपाल में माँ दुर्गा की आराधना एवं देवी माहात्म्य (दुर्गा सप्तशती) का पाठ किया जाता है।',
    category: 'FESTIVAL',
    region: 'BOTH',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 7, // Ashwin
    lunarPaksha: 'SHUKLA',
    lunarTithi: 1, // Pratipada
    durationDays: 10,
    earlyReminderDays: 4,
    earlyReminderEn:
        'Sharad Navaratri & Ghatasthapana approach. Begin your Devi Mahatmya (Durga Saptashati) recitation plan.',
    earlyReminderNe:
        'घटस्थापना र बडादशैँ नजिकिँदैछ। दुर्गा सप्तशती (चण्डी) पाठको सङ्कल्प तयार गर्नुहोस्।',
    earlyReminderHi:
        'शारदीय नवरात्रि निकट हैं। देवी माहात्म्य (दुर्गा सप्तशती) के पावन पाठ की तैयारी करें।',
    recommendedScriptureIds: ['devi_mahatmya', 'kena'],
    culturalNoteEn:
        'Chandi Path (Devi Mahatmya) and Kena Upanishad (Uma Haimavati) illuminate Shakti as pure consciousness.',
    culturalNoteNe:
        'नवरात्रिमा चण्डी पाठ तथा उमा हैमवतीको प्रसङ्ग भएको केनोपनिषद् अध्ययन विशेष फलदायी मानिन्छ।',
    culturalNoteHi:
        'नवरात्रि में दुर्गा सप्तशती तथा उमा हैमवती संवाद (केनोपनिषद्) का अध्ययन अत्यंत शुभ माना जाता है।',
    isMajor: true,
    sortOrder: 2,
  ),
  AtmaCalendarEvent(
    id: 'chaitra_navaratri_chaite_dashain',
    titleEn: 'Chaitra Navaratri & Chaite Dashain',
    titleNe: 'चैते दशैँ · चैत्र नवरात्रि',
    titleHi: 'चैत्र नवरात्रि · वासन्तिक नवरात्रि',
    titleSanskrit: 'चैत्रनवरात्रिः',
    subtitleEn: 'Spring festival of Devi Mahatmya & Rama Navami',
    subtitleNe: 'वसन्तकालीन दुर्गा उपासना र रामनवमी',
    subtitleHi: 'वसंतकालीन दुर्गा उपासना और रामनवमी',
    descriptionEn:
        'Nine spring days of Devi worship culminating in Chaite Dashain and Shri Rama Navami.',
    descriptionNe:
        'वसन्त ऋतुमा देवी उपासना गरिने चैत्र नवरात्रि, चैते दशैँ र रामनवमीको पावन पर्व।',
    descriptionHi:
        'वसंत ऋतु में शक्ति उपासना, देवी माहात्म्य पाठ और श्रीराम नवमी का पावन पर्व।',
    category: 'FESTIVAL',
    region: 'BOTH',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 1, // Chaitra
    lunarPaksha: 'SHUKLA',
    lunarTithi: 1,
    durationDays: 9,
    earlyReminderDays: 3,
    earlyReminderEn:
        'Chaitra Navaratri begins soon — an auspicious time to recite Devi Mahatmya.',
    earlyReminderNe:
        'चैत्र नवरात्रि सुरु हुँदैछ — देवी माहात्म्य (चण्डी) पाठको पावन अवसर।',
    earlyReminderHi:
        'चैत्र नवरात्रि आरम्भ होने वाली हैं — देवी माहात्म्य पाठ का पावन समय।',
    recommendedScriptureIds: ['devi_mahatmya'],
    isMajor: true,
    sortOrder: 3,
  ),
  AtmaCalendarEvent(
    id: 'gita_jayanti',
    titleEn: 'Gita Jayanti · Mokshada Ekadashi',
    titleNe: 'गीता जयन्ती · मोक्षदा एकादशी',
    titleHi: 'गीता जयंती · मोक्षदा एकादशी',
    titleSanskrit: 'गीताजयन्ती',
    subtitleEn: 'The sacred day Bhagavad Gita was revealed',
    subtitleNe: 'श्रीमद्भगवद्गीताको प्राकट्य दिवस',
    subtitleHi: 'श्रीमद्भगवद्गीता के प्राकट्य का पावन दिवस',
    descriptionEn:
        'Celebrates the immortal dialogue between Shri Krishna and Arjuna on Margashirsha Shukla Ekadashi.',
    descriptionNe:
        'मार्गशीर्ष शुक्ल एकादशीका दिन श्रीकृष्णले अर्जुनलाई श्रीमद्भगवद्गीताको उपदेश दिनुभएको पावन दिवस।',
    descriptionHi:
        'मार्गशीर्ष शुक्ल एकादशी के दिन भगवान श्रीकृष्ण ने अर्जुन को श्रीमद्भगवद्गीता का दिव्य उपदेश दिया था।',
    category: 'JAYANTI',
    region: 'BOTH',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 9, // Margashirsha
    lunarPaksha: 'SHUKLA',
    lunarTithi: 11,
    earlyReminderDays: 4,
    earlyReminderEn:
        'Gita Jayanti is approaching. Choose a chapter of the Bhagavad Gita for contemplative study.',
    earlyReminderNe:
        'गीता जयन्ती नजिकिँदैछ। श्रीमद्भगवद्गीताको कुनै एक अध्याय मनन गर्ने सङ्कल्प लिनुहोस्।',
    earlyReminderHi:
        'गीता जयंती निकट है। श्रीमद्भगवद्गीता के किसी एक अध्याय के स्वाध्याय का संकल्प लें।',
    recommendedScriptureIds: ['gita'],
    culturalNoteEn:
        'Traditionally celebrated with complete or chapter-wise parayana of the Bhagavad Gita.',
    culturalNoteNe:
        'यस दिन भगवद्गीताको सम्पूर्ण वा अध्यायगत पारायण गर्ने परम्परा छ।',
    culturalNoteHi:
        'इस दिन श्रीमद्भगवद्गीता का संपूर्ण अथवा अध्यायगत पारायण किया जाता है।',
    isMajor: true,
    sortOrder: 4,
  ),
  AtmaCalendarEvent(
    id: 'maha_shivaratri',
    titleEn: 'Maha Shivaratri',
    titleNe: 'महाशिवरात्रि',
    titleHi: 'महाशिवरात्रि',
    titleSanskrit: 'महाशिवरात्रिः',
    subtitleEn: 'Great night of stillness, Shiva, and non-dual awareness',
    subtitleNe: 'शिवतत्त्व र अद्वैत बोधको महान रात्रि',
    subtitleHi: 'शिवतत्त्व और अद्वैत बोध की महापावन रात्रि',
    descriptionEn:
        'Observed with vigil, contemplation, and chanting of Nirvana Shatkam ("Chidananda Rupah Shivoham") and Kaivalya Upanishad.',
    descriptionNe:
        'पशुपतिनाथ लगायत सम्पूर्ण शिवालयहरूमा जागरण, ध्यान र निर्वाणषट्कम् (चिदानन्दरूपः शिवोऽहम्) तथा कैवल्योपनिषद्को मनन गरिने महान रात्रि।',
    descriptionHi:
        'जागरण, ध्यान तथा निर्वाणषट्कम् (चिदानन्दरूपः शिवोऽहम्) एवं कैवल्योपनिषद् के स्वाध्याय की महापावन रात्रि।',
    category: 'FESTIVAL',
    region: 'BOTH',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 11, // Magha Krishna 14 (Amanta Magha / Purnimanta Phalguna)
    lunarPaksha: 'KRISHNA',
    lunarTithi: 14,
    earlyReminderDays: 3,
    earlyReminderEn:
        'Maha Shivaratri approaches. Reflect on Adi Shankara’s Nirvana Shatkam and Kaivalya Upanishad.',
    earlyReminderNe:
        'महाशिवरात्रि नजिकिँदैछ। आदि शङ्कराचार्यको निर्वाणषट्कम् र कैवल्योपनिषद् मनन गर्नुहोस्।',
    earlyReminderHi:
        'महाशिवरात्रि निकट है। आदि शंकराचार्य के निर्वाणषट्कम् और कैवल्योपनिषद् का चिंतन करें।',
    recommendedScriptureIds: ['nirvana_shatkam', 'kaivalya', 'shvetashvatara'],
    isMajor: true,
    sortOrder: 5,
  ),
  AtmaCalendarEvent(
    id: 'nepal_sambat_new_year',
    titleEn: 'Nepal Sambat New Year · Mha Puja',
    titleNe: 'नेपाल संवत् नयाँ वर्ष · म्हः पूजा',
    titleHi: 'नेपाल संवत् नववर्ष · म्हः पूजा',
    titleSanskrit: 'नेपालसंवत्सरारम्भः',
    subtitleEn: 'Nhu Daya Bhintuna · Honoring the Inner Self (Atman)',
    subtitleNe: 'न्हू दँया भिन्तुना · आत्म-पूजाको पावन पर्व',
    subtitleHi: 'न्हू दँया भिन्तुना · आत्म-पूजा का पावन पर्व',
    descriptionEn:
        'Kartika Shukla Pratipada (Kachhala Thwa 1) marks the Nepal Sambat New Year and Mha Puja — worship of the Self within.',
    descriptionNe:
        'कछला थ्व प्रतिपदाका दिन नेपाल संवत् नयाँ वर्ष तथा आफ्नै आत्मतत्त्वको पूजा (म्हः पूजा) मनाइन्छ। आत्मबोध र ईशावास्योपनिषद्को मनन यस दिन अत्यन्त सान्दर्भिक छ।',
    descriptionHi:
        'कार्तिक शुक्ल प्रतिपदा (कछला थ्व १) को नेपाल संवत् नववर्ष और आत्म-पूजा (म्हः पूजा) मनाई जाती है।',
    category: 'CULTURAL',
    region: 'NEPAL',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 8, // Kartika (Kachhala)
    lunarPaksha: 'SHUKLA',
    lunarTithi: 1,
    earlyReminderDays: 2,
    earlyReminderEn:
        'Nepal Sambat New Year & Mha Puja approach. Contemplate Atma Bodha — knowing the Self within.',
    earlyReminderNe:
        'नेपाल संवत् नयाँ वर्ष र म्हः पूजा नजिकिँदैछ। आत्मतत्त्व चिनाउने आत्मबोधको स्वाध्याय गर्नुहोस्।',
    earlyReminderHi:
        'नेपाल संवत् नववर्ष एवं म्हः पूजा निकट हैं। आत्मबोध का स्वाध्याय करें।',
    recommendedScriptureIds: ['atmabodha', 'isha'],
    isMajor: true,
    sortOrder: 6,
  ),
  AtmaCalendarEvent(
    id: 'deepavali_laxmi_puja',
    titleEn: 'Deepavali · Laxmi Puja (Tihar)',
    titleNe: 'दीपावली · लक्ष्मी पूजा (तिहार)',
    titleHi: 'दीपावली · लक्ष्मी पूजा',
    titleSanskrit: 'दीपावली',
    subtitleEn: 'Festival of inner and outer light',
    subtitleNe: 'अन्तर्ज्योति र प्रकाशको महापर्व',
    subtitleHi: 'अंतर्ज्योति और प्रकाश का महापर्व',
    descriptionEn:
        'As lamps illuminate homes on Kartika Amavasya, contemplate the self-luminous Atman in Isha & Brihadaranyaka Upanishads.',
    descriptionNe:
        'कार्तिक कृष्ण औँसीका दिन दीप प्रज्वलनसँगै आत्मज्योतिको बोध गराउने ईशावास्य र बृहदारण्यक उपनिषद्को अध्ययन गर्नुहोस्।',
    descriptionHi:
        'कार्तिक अमावस्या पर दीप प्रज्वलन के साथ आत्मज्योति का बोध कराने वाले ईशावास्य एवं बृहदारण्यक उपनिषद् का स्वाध्याय करें।',
    category: 'FESTIVAL',
    region: 'BOTH',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 7, // Ashwin Amanta Amavasya (= Kartika Krishna Amavasya in Purnimanta)
    lunarPaksha: 'KRISHNA',
    lunarTithi: 15,
    earlyReminderDays: 3,
    earlyReminderEn:
        'Deepavali & Tihar approach. Kindling the outer lamp mirrors the inner light of Isha Upanishad.',
    earlyReminderNe:
        'तिहार र लक्ष्मी पूजा नजिकिँदैछ। बाहिरी दीपसँगै ईशावास्योपनिषद्को आत्मज्योति स्मरण गर्नुहोस्।',
    earlyReminderHi:
        'दीपावली निकट है। बाहरी दीप के साथ ईशावास्योपनिषद् की अंतर्ज्योति का स्मरण करें।',
    recommendedScriptureIds: ['isha', 'brihadaranyaka'],
    isMajor: true,
    sortOrder: 7,
  ),
  AtmaCalendarEvent(
    id: 'guru_purnima',
    titleEn: 'Guru Purnima · Vyasa Purnima',
    titleNe: 'गुरु पूर्णिमा · व्यास पूर्णिमा',
    titleHi: 'गुरु पूर्णिमा · व्यास पूर्णिमा',
    titleSanskrit: 'गुरुपूर्णिमा',
    subtitleEn: 'Gratitude to Maharshi Vyasa and the Guru Parampara',
    subtitleNe: 'महर्षि व्यास र गुरु परम्पराप्रति कृतज्ञता',
    subtitleHi: 'महर्षि व्यास एवं गुरु परंपरा के प्रति कृतज्ञता',
    descriptionEn:
        'Ashadha Shukla Purnima honors Maharshi Vedavyasa, compiler of the Vedas and Brahma Sutras, and the unbroken lineage of Vedanta teachers.',
    descriptionNe:
        'आषाढ शुक्ल पूर्णिमाका दिन वेदान्तका आदि आचार्य महर्षि वेदव्यास र गुरु परम्पराको स्मरण गर्दै ब्रह्मसूत्र, मुण्डक र तैत्तिरीय उपनिषद्को अध्ययन गरिन्छ।',
    descriptionHi:
        'आषाढ़ शुक्ल पूर्णिमा पर महर्षि वेदव्यास और गुरु परंपरा का वंदन करते हुए ब्रह्मसूत्र, मुण्डक व तैत्तिरीय उपनिषद् का स्वाध्याय किया जाता है।',
    category: 'PURNIMA',
    region: 'BOTH',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 4, // Ashadha
    lunarPaksha: 'SHUKLA',
    lunarTithi: 15,
    earlyReminderDays: 3,
    earlyReminderEn:
        'Guru Purnima approaches. Offer gratitude through Taittiriya Upanishad and Brahma Sutras.',
    earlyReminderNe:
        'गुरु पूर्णिमा नजिकिँदैछ। तैत्तिरीय उपनिषद् र ब्रह्मसूत्रको स्वाध्यायद्वारा गुरुवन्दना गर्नुहोस्।',
    earlyReminderHi:
        'गुरु पूर्णिमा निकट है। तैत्तिरीय उपनिषद् और ब्रह्मसूत्र के स्वाध्याय से गुरुवंदना करें।',
    recommendedScriptureIds: ['brahma_sutras', 'taittiriya', 'mundaka'],
    isMajor: true,
    sortOrder: 8,
  ),
  AtmaCalendarEvent(
    id: 'shankara_jayanti',
    titleEn: 'Adi Shankaracharya Jayanti',
    titleNe: 'आदि शङ्कराचार्य जयन्ती',
    titleHi: 'आदि शंकराचार्य जयंती',
    titleSanskrit: 'आदिशङ्कराचार्यजयन्ती',
    subtitleEn: 'Vaishakha Shukla Panchami · Master of Advaita Vedanta',
    subtitleNe: 'वैशाख शुक्ल पञ्चमी · अद्वैत वेदान्तका भाष्यकार',
    subtitleHi: 'वैशाख शुक्ल पंचमी · अद्वैत वेदान्त के आचार्य',
    descriptionEn:
        'Honors Jagadguru Adi Shankaracharya, author of Vivekachudamani, Atma Bodha, Bhaja Govindam, and the Prasthanatrayi Bhashyas.',
    descriptionNe:
        'अद्वैत वेदान्तका प्रवर्तक जगद्गुरु आदि शङ्कराचार्यको प्राकट्य दिवस — विवेकचूडामणि, भज गोविन्दम् र तत्त्वबोधको स्वाध्यायको उत्तम दिन।',
    descriptionHi:
        'अद्वैत वेदान्त के आचार्य जगद्गुरु आदि शंकराचार्य की जयंती — विवेकचूडामणि, भज गोविन्दम् और तत्त्वबोध के स्वाध्याय का पावन दिवस।',
    category: 'JAYANTI',
    region: 'BOTH',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 2, // Vaishakha
    lunarPaksha: 'SHUKLA',
    lunarTithi: 5,
    earlyReminderDays: 3,
    earlyReminderEn:
        'Adi Shankaracharya Jayanti is near. Read Vivekachudamani or Bhaja Govindam in remembrance.',
    earlyReminderNe:
        'आदि शङ्कराचार्य जयन्ती नजिकिँदैछ। विवेकचूडामणि वा भज गोविन्दम् पढेर स्मरण गर्नुहोस्।',
    earlyReminderHi:
        'आदि शंकराचार्य जयंती निकट है। विवेकचूडामणि अथवा भज गोविन्दम् का स्वाध्याय करें।',
    recommendedScriptureIds: ['vivekachudamani', 'bhaja_govindam', 'tattvabodha'],
    isMajor: true,
    sortOrder: 9,
  ),
  AtmaCalendarEvent(
    id: 'krishna_janmashtami',
    titleEn: 'Shri Krishna Janmashtami',
    titleNe: 'श्रीकृष्ण जन्माष्टमी',
    titleHi: 'श्रीकृष्ण जन्माष्टमी',
    titleSanskrit: 'श्रीकृष्णजन्माष्टमी',
    subtitleEn: 'Appearance of Yogeshwara Shri Krishna',
    subtitleNe: 'योगेश्वर श्रीकृष्णको प्राकट्य महापर्व',
    subtitleHi: 'योगेश्वर श्रीकृष्ण का पावन जन्मोत्सव',
    descriptionEn:
        'Celebrated with devotion and midnight vigil across Nepal and India. Ideal day to reflect on Chapter 4 & 12 of the Bhagavad Gita.',
    descriptionNe:
        'नेपाल र भारतभर भक्ति र जागरणका साथ मनाइने श्रीकृष्ण जन्माष्टमी — श्रीमद्भगवद्गीताको अध्याय ४ र १२ मनन गर्ने विशेष अवसर।',
    descriptionHi:
        'भारत और नेपाल में भक्ति व जागरण के साथ मनाई जाने वाली श्रीकृष्ण जन्माष्टमी — भगवद्गीता अध्याय ४ एवं १२ के चिंतन का पावन दिवस।',
    category: 'JAYANTI',
    region: 'BOTH',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 5, // Shravana Amanta Krishna 8 (= Bhadra Krishna 8 in Purnimanta)
    lunarPaksha: 'KRISHNA',
    lunarTithi: 8,
    earlyReminderDays: 3,
    earlyReminderEn:
        'Shri Krishna Janmashtami approaches. Prepare to read Bhagavad Gita & Bhaja Govindam.',
    earlyReminderNe:
        'श्रीकृष्ण जन्माष्टमी नजिकिँदैछ। श्रीमद्भगवद्गीता र भज गोविन्दम् पाठको तयारी गर्नुहोस्।',
    earlyReminderHi:
        'श्रीकृष्ण जन्माष्टमी निकट है। श्रीमद्भगवद्गीता और भज गोविन्दम् के पाठ की तैयारी करें।',
    recommendedScriptureIds: ['gita', 'bhaja_govindam'],
    isMajor: true,
    sortOrder: 10,
  ),
  AtmaCalendarEvent(
    id: 'basanta_panchami',
    titleEn: 'Basanta Panchami · Saraswati Puja',
    titleNe: 'वसन्त पञ्चमी · श्रीपञ्चमी (सरस्वती पूजा)',
    titleHi: 'बसंत पंचमी · सरस्वती पूजा',
    titleSanskrit: 'वसन्तपञ्चमी',
    subtitleEn: 'Auspicious beginning of sacred learning (Vidyarambha)',
    subtitleNe: 'विद्यारम्भ र ज्ञान उपासनाको पावन दिवस',
    subtitleHi: 'विद्यारम्भ और ज्ञान उपासना का पावन दिवस',
    descriptionEn:
        'Magha Shukla Panchami honors Devi Saraswati and fresh scriptural study — ideal for starting Tattva Bodha or Kena Upanishad.',
    descriptionNe:
        'माघ शुक्ल पञ्चमीका दिन विद्याकी देवी सरस्वतीको पूजा गरी नयाँ ग्रन्थ अध्ययन (तत्त्वबोध वा केनोपनिषद्) सुरु गर्ने परम्परा छ।',
    descriptionHi:
        'माघ शुक्ल पंचमी पर माँ सरस्वती की वंदना के साथ नए शास्त्र अध्ययन (तत्त्वबोध या केनोपनिषद्) का शुभारम्भ किया जाता है।',
    category: 'FESTIVAL',
    region: 'BOTH',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 11, // Magha
    lunarPaksha: 'SHUKLA',
    lunarTithi: 5,
    earlyReminderDays: 2,
    earlyReminderEn:
        'Basanta Panchami (Saraswati Puja) is near. Begin a fresh scripture study with Tattva Bodha.',
    earlyReminderNe:
        'श्रीपञ्चमी (सरस्वती पूजा) नजिकिँदैछ। तत्त्वबोधबाट नयाँ स्वाध्याय सुरु गर्नुहोस्।',
    earlyReminderHi:
        'बसंत पंचमी निकट है। तत्त्वबोध के साथ नए स्वाध्याय का शुभारम्भ करें।',
    recommendedScriptureIds: ['tattvabodha', 'kena', 'mundaka'],
    isMajor: true,
    sortOrder: 11,
  ),
  AtmaCalendarEvent(
    id: 'nepali_new_year_baisakh',
    titleEn: 'Nepali New Year · Baisakh 1 (Bikram Sambat)',
    titleNe: 'नेपाली नयाँ वर्ष · वैशाख १ (वि.सं.)',
    titleHi: 'नव वर्ष · बैसाख संक्रांति (वि.सं.)',
    titleSanskrit: 'मेषसङ्क्रान्तिः',
    subtitleEn: 'Mesha Sankranti · A fresh solar year of clear sankalpa',
    subtitleNe: 'मेष सङ्क्रान्ति · नयाँ वर्षको पवित्र सङ्कल्प',
    subtitleHi: 'मेष संक्रांति · नववर्ष का पावन संकल्प',
    descriptionEn:
        'Marks Baisakh 1 of the Bikram Sambat calendar — a day of renewal, gratitude, and contemplating Isha Upanishad.',
    descriptionNe:
        'विक्रम संवत् नयाँ वर्षको प्रथम दिन — ईशावास्योपनिषद् र आत्मबोधका साथ नववर्षको शान्त आरम्भ गर्नुहोस्।',
    descriptionHi:
        'विक्रम संवत् के नववर्ष और मेष संक्रांति के पावन दिवस पर ईशावास्योपनिषद् का स्वाध्याय करें।',
    category: 'SANKRANTI',
    region: 'NEPAL',
    dateType: 'FIXED_BS',
    bsMonth: 1,
    bsDay: 1,
    earlyReminderDays: 2,
    earlyReminderEn:
        'Bikram Sambat New Year arrives soon. Set a gentle daily scripture sankalpa.',
    earlyReminderNe:
        'नेपाली नयाँ वर्ष नजिकिँदैछ। दैनिक स्वाध्यायको सुन्दर सङ्कल्प तय गर्नुहोस्।',
    earlyReminderHi:
        'नववर्ष निकट है। दैनिक स्वाध्याय का पावन संकल्प लें।',
    recommendedScriptureIds: ['isha', 'atmabodha'],
    isMajor: true,
    sortOrder: 12,
  ),
  AtmaCalendarEvent(
    id: 'maghe_makar_sankranti',
    titleEn: 'Maghe Sankranti · Makar Sankranti',
    titleNe: 'माघे सङ्क्रान्ति · उत्तरायण आरम्भ',
    titleHi: 'मकर संक्रांति · उत्तरायण आरम्भ',
    titleSanskrit: 'मकरसङ्क्रान्तिः',
    subtitleEn: 'Sun enters Uttarayana — the northward path of light',
    subtitleNe: 'सूर्यको उत्तरायण यात्राको पावन आरम्भ',
    subtitleHi: 'सूर्य के उत्तरायण गमन का पावन आरम्भ',
    descriptionEn:
        'Celebrated as Maghe Sankranti (Maghi) in Nepal and Makar Sankranti in India, symbolizing the turn toward light and contemplation.',
    descriptionNe:
        'नेपालमा माघे सङ्क्रान्ति (माघी) र भारतमा मकर संक्रान्तिका रूपमा मनाइने उत्तरायणको पावन दिन — कठोपनिषद् र श्री स्वस्थानी पाठको शुभ अवसर।',
    descriptionHi:
        'उत्तरायण के इस पावन पर्व पर कठोपनिषद् और श्रीमद्भगवद्गीता के अष्टम अध्याय का चिंतन विशेष शुभ माना जाता है।',
    category: 'SANKRANTI',
    region: 'BOTH',
    dateType: 'FIXED_BS',
    bsMonth: 10, // Magh
    bsDay: 1,
    earlyReminderDays: 2,
    earlyReminderEn:
        'Maghe / Makar Sankranti (Uttarayana) approaches. Contemplate Katha Upanishad & Gita Chapter 8.',
    earlyReminderNe:
        'माघे सङ्क्रान्ति नजिकिँदैछ। कठोपनिषद् र गीताको अध्ययन गर्नुहोस्।',
    earlyReminderHi:
        'मकर संक्रांति निकट है। कठोपनिषद् और गीता का स्वाध्याय करें।',
    recommendedScriptureIds: ['katha', 'gita', 'swasthani_brata_katha'],
    isMajor: true,
    sortOrder: 13,
  ),
  AtmaCalendarEvent(
    id: 'buddha_purnima',
    titleEn: 'Buddha Purnima · Vaishakha Purnima',
    titleNe: 'बुद्ध पूर्णिमा · वैशाख पूर्णिमा',
    titleHi: 'बुद्ध पूर्णिमा · वैशाख पूर्णिमा',
    titleSanskrit: 'वैशाखपूर्णिमा',
    subtitleEn: 'Silence, awakening, and witness consciousness',
    subtitleNe: 'करुणा, मौन र साक्षी चैतन्यको पावन पूर्णिमा',
    subtitleHi: 'करुणा, मौन और साक्षी चैतन्य की पावन पूर्णिमा',
    descriptionEn:
        'Honors the birth and awakening of Siddhartha Gautama in Lumbini, Nepal — a serene day for Mandukya Upanishad and Drik-Drishya Viveka.',
    descriptionNe:
        'नेपालको लुम्बिनीमा जन्मिनुभएका भगवान् बुद्धको पावन पूर्णिमा — माण्डूक्योपनिषद् र दृग्दृश्यविवेकको शान्त मननका लागि उत्तम दिन।',
    descriptionHi:
        'बुद्ध पूर्णिमा के शांत दिवस पर माण्डूक्योपनिषद् और दृग्दृश्यविवेक का मनन अत्यंत प्रेरणादायी है।',
    category: 'PURNIMA',
    region: 'BOTH',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 2, // Vaishakha
    lunarPaksha: 'SHUKLA',
    lunarTithi: 15,
    earlyReminderDays: 2,
    recommendedScriptureIds: ['mandukya', 'drik_drishya_viveka'],
    isMajor: true,
    sortOrder: 14,
  ),
  AtmaCalendarEvent(
    id: 'janai_purnima_raksha_bandhan',
    titleEn: 'Janai Purnima · Shravana Purnima (Upakarma)',
    titleNe: 'जनै पूर्णिमा · ऋषितर्पणी · रक्षाबन्धन',
    titleHi: 'श्रावणी पूर्णिमा · रक्षाबन्धन · उपाकर्म',
    titleSanskrit: 'श्रावणीपूर्णिमा',
    subtitleEn: 'Annual renewal of Vedic study (Upakarma) & Rishi Tarpana',
    subtitleNe: 'वेदाध्ययन नवीकरण र ऋषितर्पणीको पावन दिवस',
    subtitleHi: 'वेदाध्ययन (उपाकर्म) और ऋषि तर्पण का पावन दिवस',
    descriptionEn:
        'Shravana Shukla Purnima is traditionally the day of Upakarma — renewing one’s commitment to Upanishadic study and honoring the Rishis.',
    descriptionNe:
        'श्रावण शुक्ल पूर्णिमाका दिन ऋषिहरूको स्मरण गर्दै वेदाध्ययन (उपाकर्म) नवीकरण गरिन्छ — तैत्तिरीय र प्रश्नोपनिषद् पाठको पावन दिन।',
    descriptionHi:
        'श्रावण शुक्ल पूर्णिमा पर ऋषि तर्पण और वेदाध्ययन के नवीकरण (उपाकर्म) के साथ तैत्तिरीय व प्रश्नोपनिषद् का स्वाध्याय किया जाता है।',
    category: 'PURNIMA',
    region: 'BOTH',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 5, // Shravana
    lunarPaksha: 'SHUKLA',
    lunarTithi: 15,
    earlyReminderDays: 2,
    recommendedScriptureIds: ['taittiriya', 'prashna', 'aitareya'],
    isMajor: true,
    sortOrder: 15,
  ),
  AtmaCalendarEvent(
    id: 'haritalika_teej',
    titleEn: 'Haritalika Teej',
    titleNe: 'हरितालिका तीज',
    titleHi: 'हरतालिका तीज',
    titleSanskrit: 'हरितालिकातृतीया',
    subtitleEn: 'Devotion, steadfastness, and Shiva-Parvati grace',
    subtitleNe: 'भक्ति, निष्ठा र शिव-पार्वती उपासनाको पर्व',
    subtitleHi: 'भक्ति, निष्ठा और शिव-पार्वती उपासना का पर्व',
    descriptionEn:
        'Bhadrapada Shukla Tritiya celebrated widely across Nepal and North India with fasting and devotion to Shiva and Parvati.',
    descriptionNe:
        'भाद्रपद शुक्ल तृतीयाका दिन नेपाल र भारतमा शिव-पार्वतीको उपासना र निष्ठाका साथ मनाइने पावन पर्व।',
    descriptionHi:
        'भाद्रपद शुक्ल तृतीया पर शिव-पार्वती की उपासना और अखंड निष्ठा का पावन व्रत पर्व।',
    category: 'VRATA',
    region: 'BOTH',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 6, // Bhadrapada
    lunarPaksha: 'SHUKLA',
    lunarTithi: 3,
    earlyReminderDays: 2,
    recommendedScriptureIds: ['kaivalya', 'nirvana_shatkam'],
    isMajor: false,
    sortOrder: 16,
  ),
  AtmaCalendarEvent(
    id: 'ram_navami',
    titleEn: 'Shri Rama Navami',
    titleNe: 'श्रीराम नवमी',
    titleHi: 'श्रीराम नवमी',
    titleSanskrit: 'श्रीरामनवमी',
    subtitleEn: 'Dharma, equanimity, and the path of serene action',
    subtitleNe: 'धर्म, मर्यादा र समत्वको पावन दिवस',
    subtitleHi: 'धर्म, मर्यादा और समत्व का पावन दिवस',
    descriptionEn:
        'Chaitra Shukla Navami honors Shri Rama — ideal for contemplating dharma and inner stillness in Bhagavad Gita and Ashtavakra Gita.',
    descriptionNe:
        'चैत्र शुक्ल नवमीका दिन मर्यादा पुरुषोत्तम श्रीरामको स्मरण गर्दै भगवद्गीता र अष्टावक्र गीताको मनन गर्नुहोस्।',
    descriptionHi:
        'चैत्र शुक्ल नवमी पर मर्यादा पुरुषोत्तम श्रीराम का स्मरण करते हुए भगवद्गीता एवं अष्टावक्र गीता का स्वाध्याय करें।',
    category: 'JAYANTI',
    region: 'BOTH',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 1, // Chaitra
    lunarPaksha: 'SHUKLA',
    lunarTithi: 9,
    earlyReminderDays: 2,
    recommendedScriptureIds: ['gita', 'ashtavakra_gita'],
    isMajor: true,
    sortOrder: 17,
  ),
  AtmaCalendarEvent(
    id: 'ekadashi_vrata',
    titleEn: 'Ekadashi · Day of Stillness & Svadhyaya',
    titleNe: 'एकादशी व्रत · स्वाध्याय दिवस',
    titleHi: 'एकादशी व्रत · स्वाध्याय दिवस',
    titleSanskrit: 'एकादशी',
    subtitleEn: 'Twice-monthly lunar day for fasting, mantra, and Gita study',
    subtitleNe: 'प्रत्येक पक्षको एकादशी — व्रत, ध्यान र गीता स्वाध्याय',
    subtitleHi: 'प्रत्येक पक्ष की एकादशी — उपवास, ध्यान और गीता स्वाध्याय',
    descriptionEn:
        'The 11th lunar tithi of both Shukla and Krishna Paksha is revered across India and Nepal for lightening the body and deepening scriptural inquiry.',
    descriptionNe:
        'शुक्ल र कृष्ण दुवै पक्षको एकादशी तिथि उपवास, भजन र श्रीमद्भगवद्गीता तथा भज गोविन्दम् स्वाध्यायका लागि अत्यन्त उत्तम मानिन्छ।',
    descriptionHi:
        'शुक्ल व कृष्ण दोनों पक्षों की एकादशी उपवास, जप और श्रीमद्भगवद्गीता तथा भज गोविन्दम् के स्वाध्याय हेतु सर्वश्रेष्ठ मानी जाती है।',
    category: 'EKADASHI',
    region: 'BOTH',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 0, // Every lunar month
    lunarPaksha: 'ANY',
    lunarTithi: 11,
    earlyReminderDays: 1,
    earlyReminderEn:
        'Tomorrow is Ekadashi — set aside quiet time for Bhagavad Gita or Bhaja Govindam.',
    earlyReminderNe:
        'भोलि एकादशी हो — श्रीमद्भगवद्गीता वा भज गोविन्दम् स्वाध्यायका लागि शान्त समय छुट्याउनुहोस्।',
    earlyReminderHi:
        'कल एकादशी है — श्रीमद्भगवद्गीता या भज गोविन्दम् स्वाध्याय के लिए शांत समय निकालें।',
    recommendedScriptureIds: ['gita', 'bhaja_govindam'],
    isMajor: false,
    sortOrder: 20,
  ),
  AtmaCalendarEvent(
    id: 'purnima_contemplation',
    titleEn: 'Purnima · Full Moon Contemplation',
    titleNe: 'पूर्णिमा · पूर्णताको मनन',
    titleHi: 'पूर्णिमा · पूर्णता का चिंतन',
    titleSanskrit: 'पूर्णिमा',
    subtitleEn: 'Purnamadah Purnamidam — wholeness of the Self',
    subtitleNe: 'ॐ पूर्णमदः पूर्णमिदम् — आत्मपूर्णताको बोध',
    subtitleHi: 'ॐ पूर्णमदः पूर्णमिदम् — आत्मपूर्णता का बोध',
    descriptionEn:
        'Every full moon invites quiet contemplation of Isha Upanishad and Chandogya Upanishad.',
    descriptionNe:
        'प्रत्येक पूर्णिमाका दिन ईशावास्य र छान्दोग्य उपनिषद्को शान्त स्वाध्यायले मनमा पूर्णताको भाव जगाउँछ।',
    descriptionHi:
        'प्रत्येक पूर्णिमा पर ईशावास्य और छान्दोग्य उपनिषद् का शांत स्वाध्याय पूर्णता का बोध कराता है।',
    category: 'PURNIMA',
    region: 'BOTH',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 0,
    lunarPaksha: 'SHUKLA',
    lunarTithi: 15,
    earlyReminderDays: 1,
    recommendedScriptureIds: ['isha', 'chandogya'],
    isMajor: false,
    sortOrder: 21,
  ),
  AtmaCalendarEvent(
    id: 'amavasya_silence',
    titleEn: 'Amavasya · Inward Silence & Gratitude',
    titleNe: 'औँसी (अमावस्या) · अन्तर्मौन र कृतज्ञता',
    titleHi: 'अमावस्या · अंतर्मौन और कृतज्ञता',
    titleSanskrit: 'अमावस्या',
    subtitleEn: 'New moon reflection on stillness and ancestry',
    subtitleNe: 'पितृस्मरण र अन्तर्मौन साधनाको तिथि',
    subtitleHi: 'पितृस्मरण और अंतर्मौन साधना की तिथि',
    descriptionEn:
        'The new moon draws awareness inward — an ideal evening for Aparokshanubhuti or Avadhuta Gita.',
    descriptionNe:
        'औँसीको शान्त रातमा अपरोक्षानुभूति वा अवधूत गीताको स्वाध्यायले अन्तर्मुखी शान्ति दिन्छ।',
    descriptionHi:
        'अमावस्या के शांत समय में अपरोक्षानुभूति अथवा अवधूत गीता का चिंतन अंतर्मुखी शांति प्रदान करता है।',
    category: 'VRATA',
    region: 'BOTH',
    dateType: 'LUNAR_TITHI',
    lunarMonth: 0,
    lunarPaksha: 'KRISHNA',
    lunarTithi: 15,
    earlyReminderDays: 0,
    recommendedScriptureIds: ['aparokshanubhuti', 'avadhuta_gita'],
    isMajor: false,
    sortOrder: 22,
  ),
  AtmaCalendarEvent(
    id: 'international_yoga_day',
    titleEn: 'International Day of Yoga · Summer Solstice',
    titleNe: 'अन्तर्राष्ट्रिय योग दिवस',
    titleHi: 'अंतर्राष्ट्रीय योग दिवस',
    titleSanskrit: 'योगदिवसः',
    subtitleEn: 'Union of breath, mind, and non-dual awareness',
    subtitleNe: 'प्राण, मन र चेतनाको एकात्मता',
    subtitleHi: 'प्राण, मन और चेतना का एकात्म भाव',
    descriptionEn:
        'June 21 celebrates the global heritage of Yoga — explore Katha Upanishad (the Chariot of the Self) and Bhagavad Gita Chapter 6.',
    descriptionNe:
        'जुन २१ का दिन कठोपनिषद्को रथ-दृष्टान्त र श्रीमद्भगवद्गीताको ध्यानयोग (अध्याय ६) अध्ययन गर्नुहोस्।',
    descriptionHi:
        '२१ जून को कठोपनिषद् के रथ-दृष्टांत एवं श्रीमद्भगवद्गीता के ध्यानयोग (अध्याय ६) का स्वाध्याय करें।',
    category: 'CULTURAL',
    region: 'UNIVERSAL',
    dateType: 'FIXED_AD',
    adMonth: 6,
    adDay: 21,
    earlyReminderDays: 2,
    recommendedScriptureIds: ['katha', 'gita'],
    isMajor: false,
    sortOrder: 23,
  ),
];
