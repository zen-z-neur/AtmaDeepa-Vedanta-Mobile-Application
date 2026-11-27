import '../services/daily_streak.dart';
import '../services/practice_milestone.dart';

class SharedMilestone {
  const SharedMilestone(this.badge, this.date, {this.period = ''});
  final PracticeMilestone badge;
  final String date;
  final String period;
  String get key => period.isEmpty ? badge.id : period;
  Map<String, dynamic> get value => {'date': date, 'target': badge.target};

  static SharedMilestone? parse(String key, Object? value) {
    if (value is! Map) return null;
    final date = value['date'], target = value['target'];
    if (date is! String ||
        DateTime.tryParse(date) == null ||
        target is! int ||
        target < 1) {
      return null;
    }
    if (key == 'weekly' || key == 'monthly') {
      final base =
          PracticeMilestone.byId[key == 'weekly' ? 'streak_7' : 'streak_30']!;
      if (target % base.target != 0) return null;
      return SharedMilestone(
        PracticeMilestone(base.path, target, base.reward, base.name),
        date,
        period: key,
      );
    }
    final badge = PracticeMilestone.byId[key];
    return badge == null || badge.target != target
        ? null
        : SharedMilestone(badge, date);
  }
}

class CirclePractice {
  const CirclePractice(
    this.uid,
    this.lastDay,
    this.streak,
    this.best,
    this.badges,
    this.latest,
    this.shared,
  );
  final String uid, lastDay, latest;
  final int streak, best, badges;
  final List<SharedMilestone> shared;

  int current(DateTime now) {
    final last = DateTime.tryParse('${lastDay}T00:00:00Z');
    if (last == null || DailyStreak.civil(now).difference(last).inDays > 1) {
      return 0;
    }
    return streak;
  }

  factory CirclePractice.fromMap(String uid, Map<String, dynamic> data) {
    final shared = <SharedMilestone>[];
    for (final entry in (data['shared'] as Map? ?? {}).entries) {
      final card = SharedMilestone.parse(entry.key as String, entry.value);
      if (card != null) shared.add(card);
    }
    shared.sort((a, b) => b.date.compareTo(a.date));
    return CirclePractice(
      uid,
      data['lastDay'] as String,
      data['streak'] as int,
      data['best'] as int,
      data['badges'] as int,
      data['latest'] as String,
      shared,
    );
  }
}
