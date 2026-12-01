import 'package:atmadeepa/app_localizations.dart';
import 'package:atmadeepa/services/atma_calendar_repository.dart';
import 'package:atmadeepa/services/atma_calendar_service.dart';
import 'package:atmadeepa/services/notification_planner.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AtmaCalendarService (Authentic Kathmandu Sunrise & Nepali Patro Alignment)', () {
    test('matches Hamro Patro 2083 BS lunar tithi & Nepal Sambat 1147 milestones', () {
      // Kartik 24, 2083 BS (Nov 10, 2026) -> NS 1147 Kachhala Thwa 1 (Mha Puja / NS New Year)
      final nsNewYear = AtmaCalendarService.snapshotFor(DateTime(2026, 11, 10));
      expect(nsNewYear.bs.year, 2083);
      expect(nsNewYear.bs.month, 7);
      expect(nsNewYear.bs.day, 24);
      expect(nsNewYear.ns.year, 1147);
      expect(nsNewYear.ns.monthIndex, 1); // Kachhala
      expect(nsNewYear.ns.paksha, LunarPaksha.shukla);
      expect(nsNewYear.ns.tithi, 1);

      // Mangsir 8, 2083 BS (Nov 24, 2026) -> Kartik Purnima / Kachhala Thwa Punhi
      final kartikPurnima = AtmaCalendarService.snapshotFor(DateTime(2026, 11, 24));
      expect(kartikPurnima.ns.monthIndex, 1);
      expect(kartikPurnima.ns.paksha, LunarPaksha.shukla);
      expect(kartikPurnima.ns.tithi, 15);
      expect(kartikPurnima.ns.dayLabelEn, 'Punhi');

      // Mangsir 12, 2083 BS (Nov 28, 2026) -> Kachhala Ga 4 (Chaturthi)
      final nov28 = AtmaCalendarService.snapshotFor(DateTime(2026, 11, 28));
      expect(nov28.ns.paksha, LunarPaksha.krishna);
      expect(nov28.ns.tithi, 4);

      // Mangsir 13, 2083 BS (Nov 29, 2026) -> Kachhala Ga 5 (Margashirsha Krishna Panchami)
      final nov29 = AtmaCalendarService.snapshotFor(DateTime(2026, 11, 29));
      expect(nov29.ns.paksha, LunarPaksha.krishna);
      expect(nov29.ns.tithi, 5);
      expect(nov29.lunar.tithiNameEn, 'Panchami');

      // Mangsir 14, 2083 BS (Nov 30, 2026) -> Shashthi; Mangsir 15 (Dec 1) -> Ashtami (Saptami Kshaya)
      expect(AtmaCalendarService.snapshotFor(DateTime(2026, 11, 30)).lunar.tithi, 6);
      expect(AtmaCalendarService.snapshotFor(DateTime(2026, 12, 1)).lunar.tithi, 8);

      // Mangsir 4, 2083 BS (Nov 20, 2026) -> Hari Bodhini Ekadashi (Shukla 11)
      final nov20 = AtmaCalendarService.snapshotFor(DateTime(2026, 11, 20));
      expect(nov20.ns.paksha, LunarPaksha.shukla);
      expect(nov20.ns.tithi, 11);

      // Mangsir 18, 2083 BS (Dec 4, 2026) -> Utpanna Ekadashi (Kachhala Ga 11)
      final dec4 = AtmaCalendarService.snapshotFor(DateTime(2026, 12, 4));
      expect(dec4.ns.paksha, LunarPaksha.krishna);
      expect(dec4.ns.tithi, 11);

      // Mangsir 22, 2083 BS (Dec 8, 2026) -> Aunsi / Kachhala Ga Aamai
      final dec8 = AtmaCalendarService.snapshotFor(DateTime(2026, 12, 8));
      expect(dec8.ns.paksha, LunarPaksha.krishna);
      expect(dec8.ns.tithi, 15);
      expect(dec8.ns.dayLabelEn, 'Aamai');

      // Mangsir 23 & 24, 2083 BS (Dec 9 & 10, 2026) -> Thinla Thwa 1 (Pratipada Vriddhi!)
      final dec9 = AtmaCalendarService.snapshotFor(DateTime(2026, 12, 9));
      expect(dec9.ns.monthIndex, 2); // Thinla
      expect(dec9.ns.paksha, LunarPaksha.shukla);
      expect(dec9.ns.tithi, 1);
      final dec10 = AtmaCalendarService.snapshotFor(DateTime(2026, 12, 10));
      expect(dec10.ns.monthIndex, 2);
      expect(dec10.ns.paksha, LunarPaksha.shukla);
      expect(dec10.ns.tithi, 1);

      // Magh 8, 2083 BS (Jan 22, 2027) -> Poush Shukla Purnima (Shree Swasthani Brata Katha Aarambha)
      final swasthaniStart = AtmaCalendarService.snapshotFor(DateTime(2027, 1, 22));
      expect(swasthaniStart.ns.monthIndex, 3); // Pohela
      expect(swasthaniStart.ns.paksha, LunarPaksha.shukla);
      expect(swasthaniStart.ns.tithi, 15);
      final swasthaniEvents = AtmaCalendarRepository.instance.eventsOn(swasthaniStart);
      expect(swasthaniEvents.any((e) => e.id == 'swasthani_brata_arambha'), isTrue);
    });

    test('computes Baisakh 1 2083 BS on 2026-04-14 and matches Nepali New Year', () {
      final snap = AtmaCalendarService.snapshotFor(DateTime(2026, 4, 14));
      expect(snap.bs.year, 2083);
      expect(snap.bs.month, 1);
      expect(snap.bs.day, 1);

      final events = AtmaCalendarRepository.instance.eventsOn(snap);
      expect(events.any((e) => e.id == 'nepali_new_year_baisakh'), isTrue);
    });

    test('surfaces homepage spotlights & early reminders for Swasthani and Yoga Day', () {
      // 3 days before Swasthani Brata Katha (Jan 22, 2027) -> earlyReminderDays = 5
      final preSwasthani = AtmaCalendarRepository.instance.homepageSpotlights(
        date: DateTime(2027, 1, 19),
      );
      expect(
        preSwasthani.any(
          (o) =>
              o.event.id == 'swasthani_brata_arambha' &&
              o.isInEarlyReminderWindow,
        ),
        isTrue,
      );

      // During Swasthani month (Day 5 -> Jan 26, 2027)
      final duringSwasthani = AtmaCalendarRepository.instance.homepageSpotlights(
        date: DateTime(2027, 1, 26),
      );
      expect(
        duringSwasthani.any(
          (o) => o.event.id == 'swasthani_brata_arambha' && o.isOngoing,
        ),
        isTrue,
      );
      final dayIdx = duringSwasthani
          .firstWhere((o) => o.event.id == 'swasthani_brata_arambha')
          .event
          .activeDayIndexOn(AtmaCalendarService.snapshotFor(DateTime(2027, 1, 26)));
      expect(dayIdx, 5);
    });

    test('supports user 1-day and multi-day range personal events + notification triggers', () async {
      final repo = AtmaCalendarRepository.instance;
      const rangeEv = AtmaUserCalendarEvent(
        id: 'test_range_parayana',
        title: '7-Day Gita Parayana',
        notes: 'Read 2–3 chapters each morning',
        eventType: 'PARAYANA',
        startDate: '2026-12-10',
        endDate: '2026-12-16',
        linkedScriptureId: 'gita',
        reminderEnabled: true,
        earlyReminderDays: 2,
      );

      await repo.saveUserEvent(rangeEv, null);
      addTearDown(() => repo.deleteUserEvent(rangeEv.id, null));

      expect(rangeEv.isRange, isTrue);
      expect(rangeEv.totalDays, 7);
      expect(repo.userEventsOn(DateTime(2026, 12, 12)).length, 1);
      expect(rangeEv.activeDayIndexOn(DateTime(2026, 12, 12)), 3);
      expect(repo.userEventsOn(DateTime(2026, 12, 17)), isEmpty);

      // Notification planner recognizes the user event on Dec 12
      expect(
        NotificationPlanner.calendarOccasion(DateTime(2026, 12, 12)),
        isNotNull,
      );
    });

    test('daysInBsMonth, daysInAdMonth, and daysInNsMonthAround return valid contiguous spans', () {
      final bsDays = AtmaCalendarService.daysInBsMonth(2083, 8);
      expect(bsDays.length, inInclusiveRange(29, 32));
      expect(bsDays.first.bs.day, 1);

      final adDays = AtmaCalendarService.daysInAdMonth(2026, 11);
      expect(adDays.length, 30);

      final nsDays = AtmaCalendarService.daysInNsMonthAround(DateTime(2026, 11, 29));
      expect(nsDays.length, inInclusiveRange(28, 31));
      expect(
        nsDays.every((d) => d.ns.monthIndex == nsDays.first.ns.monthIndex),
        isTrue,
      );
    });

    test('distinguishes Solar vs Lunar governance and filters by CulturalRegion (India, Nepal, Universal)', () {
      final repo = AtmaCalendarRepository.instance;

      // Lunar events (Buddha Purnima, Ghatasthapana, Vijaya Dashami, Deepavali, Janai Purnima)
      for (final id in [
        'buddha_purnima',
        'sharad_navaratri_dashain',
        'vijaya_dashami_dussehra',
        'deepavali_laxmi_puja',
        'janai_purnima_raksha_bandhan',
      ]) {
        final ev = repo.events.firstWhere((e) => e.id == id);
        expect(ev.calendarSystem, 'LUNAR', reason: '$id must be LUNAR');
        expect(ev.dateType, 'LUNAR_TITHI');
        expect(ev.reminderMilestoneDays, [7, 3, 1]);
      }

      // Solar BS & Solar AD events
      final maghe = repo.events.firstWhere((e) => e.id == 'maghe_makar_sankranti');
      expect(maghe.calendarSystem, 'SOLAR');
      expect(maghe.dateType, 'FIXED_BS');
      expect(maghe.bsMonth, 10);
      expect(maghe.bsDay, 1);

      final yogaDay = repo.events.firstWhere((e) => e.id == 'international_yoga_day');
      expect(yogaDay.calendarSystem, 'SOLAR');
      expect(yogaDay.dateType, 'FIXED_AD');

      // CulturalRegion filtering
      final nepalIds = repo.eventsForRegion(CulturalRegion.nepal).map((e) => e.id).toSet();
      final indiaIds = repo.eventsForRegion(CulturalRegion.india).map((e) => e.id).toSet();
      final universalIds = repo.eventsForRegion(CulturalRegion.universal).map((e) => e.id).toSet();

      expect(nepalIds.contains('swasthani_brata_arambha'), isTrue);
      expect(nepalIds.contains('nepal_sambat_new_year'), isTrue);
      expect(nepalIds.contains('maghe_makar_sankranti'), isTrue);
      expect(nepalIds.contains('buddha_purnima'), isTrue);
      expect(nepalIds.contains('pongal_uttarayana'), isFalse);
      expect(nepalIds.contains('ganesh_chaturthi'), isFalse);

      expect(indiaIds.contains('pongal_uttarayana'), isTrue);
      expect(indiaIds.contains('ganesh_chaturthi'), isTrue);
      expect(indiaIds.contains('maghe_makar_sankranti'), isTrue);
      expect(indiaIds.contains('buddha_purnima'), isTrue);
      expect(indiaIds.contains('swasthani_brata_arambha'), isFalse);
      expect(indiaIds.contains('nepal_sambat_new_year'), isFalse);

      expect(universalIds.contains('guru_purnima'), isTrue);
      expect(universalIds.contains('gita_jayanti'), isTrue);
      expect(universalIds.contains('buddha_purnima'), isTrue);
      expect(universalIds.contains('ekadashi_vrata'), isTrue);
      expect(universalIds.contains('purnima_contemplation'), isTrue);
      expect(universalIds.contains('amavasya_silence'), isTrue);
      expect(universalIds.contains('international_yoga_day'), isTrue);
      expect(universalIds.contains('world_meditation_day'), isTrue);
      expect(universalIds.contains('swasthani_brata_arambha'), isFalse);
      expect(universalIds.contains('pongal_uttarayana'), isFalse);
    });

    test('triggers 7d, 3d, 1d notification milestones and natural Today / approaching announcements', () {
      final repo = AtmaCalendarRepository.instance;
      // Find Maghe Sankranti (Magh 1, 2083 BS = Jan 15, 2027)
      final magheDay = DateTime(2027, 1, 15);
      final magheSnap = AtmaCalendarService.snapshotFor(magheDay);
      expect(magheSnap.bs.month, 10);
      expect(magheSnap.bs.day, 1);

      final onDay = repo.eventsOn(magheSnap, region: CulturalRegion.nepal);
      expect(onDay.any((e) => e.id == 'maghe_makar_sankranti'), isTrue);
      final magheEv = onDay.firstWhere((e) => e.id == 'maghe_makar_sankranti');
      expect(
        magheEv.todayAnnouncementFor(AppLanguage.english, region: CulturalRegion.nepal),
        'Today is Maghe Sankranti',
      );
      expect(
        magheEv.todayAnnouncementFor(AppLanguage.english, region: CulturalRegion.india),
        'Today is Makar Sankranti',
      );
      expect(
        magheEv.approachingHeadlineFor(AppLanguage.english, region: CulturalRegion.nepal),
        'Maghe Sankranti is approaching',
      );

      // Notification milestones: 7d, 3d, 1d fire; 5d does NOT fire phone milestone (but DOES appear on Home!)
      expect(
        repo
            .notificationEarlyReminders(
              fromDate: magheDay.subtract(const Duration(days: 7)),
              region: CulturalRegion.nepal,
            )
            .any((o) => o.event.id == 'maghe_makar_sankranti' && o.daysUntil == 7),
        isTrue,
      );
      expect(
        repo
            .notificationEarlyReminders(
              fromDate: magheDay.subtract(const Duration(days: 3)),
              region: CulturalRegion.nepal,
            )
            .any((o) => o.event.id == 'maghe_makar_sankranti' && o.daysUntil == 3),
        isTrue,
      );
      expect(
        repo
            .notificationEarlyReminders(
              fromDate: magheDay.subtract(const Duration(days: 1)),
              region: CulturalRegion.nepal,
            )
            .any((o) => o.event.id == 'maghe_makar_sankranti' && o.daysUntil == 1),
        isTrue,
      );
      expect(
        repo
            .notificationEarlyReminders(
              fromDate: magheDay.subtract(const Duration(days: 5)),
              region: CulturalRegion.nepal,
            )
            .any((o) => o.event.id == 'maghe_makar_sankranti'),
        isFalse,
      );
      expect(
        repo
            .homepageSpotlights(
              date: magheDay.subtract(const Duration(days: 5)),
              region: CulturalRegion.nepal,
            )
            .any((o) => o.event.id == 'maghe_makar_sankranti' && o.daysUntil == 5),
        isTrue,
      );

      // Verify Vijaya Dashami, Ghatasthapana, Ekadashi, Purnima, Amavasya natural phrasing
      final vijaya = repo.events.firstWhere((e) => e.id == 'vijaya_dashami_dussehra');
      expect(vijaya.todayAnnouncementFor(AppLanguage.english), 'Today is Vijaya Dashami');
      final ghat = repo.events.firstWhere((e) => e.id == 'sharad_navaratri_dashain');
      expect(ghat.todayAnnouncementFor(AppLanguage.english), 'Today is Ghatasthapana');
      final ekadashi = repo.events.firstWhere((e) => e.id == 'ekadashi_vrata');
      expect(ekadashi.todayAnnouncementFor(AppLanguage.english), 'Today is Ekadashi');
      final purnima = repo.events.firstWhere((e) => e.id == 'purnima_contemplation');
      expect(purnima.todayAnnouncementFor(AppLanguage.english), 'Today is Purnima');
      final amavasya = repo.events.firstWhere((e) => e.id == 'amavasya_silence');
      expect(amavasya.todayAnnouncementFor(AppLanguage.english), 'Today is Amavasya');
    });
  });
}
