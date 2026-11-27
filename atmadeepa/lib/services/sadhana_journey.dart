import '../app_controller.dart';
import 'sadhana_practices_data.dart';

/// Small, transparent choices based only on the existing local practice log.
/// The log records days, not timestamps, so this never claims an exact recency.
abstract final class SadhanaJourney {
  static SadhanaPractice? familiarPractice(
    AppController app, {
    bool todayOnly = false,
  }) {
    if (app.isLimitedAccessMode) return null;
    final practiced = SadhanaPracticesData.all
        .where(
          (practice) =>
              app.sadhanaCountFor(practice.id) > 0 &&
              (!todayOnly || app.isSadhanaDoneToday(practice.id)),
        )
        .toList();
    practiced.sort((a, b) {
      final byDay = (app.sadhanaLastPracticedDay[b.id] ?? '').compareTo(
        app.sadhanaLastPracticedDay[a.id] ?? '',
      );
      if (byDay != 0) return byDay;
      final byCount = app
          .sadhanaCountFor(b.id)
          .compareTo(app.sadhanaCountFor(a.id));
      return byCount != 0 ? byCount : a.id.compareTo(b.id);
    });
    return practiced.firstOrNull;
  }

  static SadhanaPractice todayPractice(AppController app) =>
      familiarPractice(app, todayOnly: true) ??
      SadhanaPracticesData.dailyPracticeFor();
}

extension SadhanaDailyLife on SadhanaCategory {
  String get invitation => switch (this) {
    SadhanaCategory.vichara => 'Notice what knows your experience.',
    SadhanaCategory.dhyana => 'Make room for an unhurried pause.',
    SadhanaCategory.mahavakya => 'Let a teaching become a living inquiry.',
    SadhanaCategory.karma => 'Bring care and freedom into ordinary action.',
    SadhanaCategory.viveka => 'See what changes, and loosen your hold.',
  };

  String get carryIntoDay => switch (this) {
    SadhanaCategory.vichara => 'Before your next reply, pause and notice the awareness in which the words arise.',
    SadhanaCategory.dhyana =>
      'Before your next activity, leave room for one natural breath.',
    SadhanaCategory.mahavakya => 'Recall one phrase from the teaching. Notice what it reveals in an ordinary moment.',
    SadhanaCategory.karma =>
      'Give your next simple task your full care. Let its result unfold.',
    SadhanaCategory.viveka => 'When the next impulse appears, notice it before deciding whether to follow it.',
  };
}

enum SadhanaTimeFilter {
  any('Any length'),
  short('Up to 5 min'),
  longer('6 min or more');

  const SadhanaTimeFilter(this.label);
  final String label;
  bool includes(SadhanaPractice practice) => switch (this) {
    any => true,
    short => practice.durationMinutes <= 5,
    longer => practice.durationMinutes > 5,
  };
}
