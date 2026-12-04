/// Calendar-day streaks use civil dates, so daylight-saving changes do not
/// accidentally break a consecutive day. A month milestone means 30 days.
class StreakMilestone {
  const StreakMilestone({
    required this.id,
    required this.days,
    required this.reward,
    required this.date,
  });
  final String id;
  final int days;
  final int reward;
  final String date;
  bool get isMonthly => reward == DailyStreak.monthlyMilestoneReward;
  Map<String, dynamic> toJson() => {
    'id': id,
    'days': days,
    'reward': reward,
    'date': date,
  };
  factory StreakMilestone.fromJson(Map<String, dynamic> json) =>
      StreakMilestone(
        id: json['id'] as String,
        days: json['days'] as int,
        reward: json['reward'] as int,
        date: json['date'] as String,
      );
}

class DailyStreak {
  DailyStreak({DateTime Function()? clock}) : _clock = clock ?? DateTime.now;
  static const int firstWeekStartReward = 4;
  static const int repeatWeekStartReward = 2;
  static const int dailyStepReward = 1;
  static const int weeklyMilestoneReward = 20;
  static const int monthlyMilestoneReward = 60;

  final DateTime Function() _clock;
  final Set<String> _dates = {};
  final Set<String> _claimed = {};
  final Set<String> _paidMilestones = {};
  final List<StreakMilestone> _milestones = [];
  int _count = 0;
  int _best = 0;
  int _cycleStart = firstWeekStartReward;
  String? _last;
  int _lastReward = 0;
  DateTime get now => _clock();
  static String key(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  static DateTime civil(DateTime date) =>
      DateTime.utc(date.year, date.month, date.day);
  int get _gap => _last == null
      ? 0
      : civil(now).difference(DateTime.parse('${_last}T00:00:00Z')).inDays;

  /// Whether the seeker has shown up (online) today.
  bool get visitedToday => _last == key(now);
  bool get canVisit => _last == null || _gap > 0;

  /// Whether today's daily reward was collected. The streak never depends on
  /// this; it only depends on showing up online.
  bool get claimedToday => _claimed.contains(key(now));
  Set<String> get claimedDates => Set.unmodifiable(_claimed);
  int get count => _gap > 1 ? 0 : _count;
  int get best => _best;
  int get lastReward => _lastReward;
  Set<String> get dates => Set.unmodifiable(_dates);
  List<StreakMilestone> get milestones =>
      List.unmodifiable(_milestones.reversed);
  DateTime? get lastVisit => _last == null ? null : DateTime.parse(_last!);
  int get nextReward {
    if (_last == null) return firstWeekStartReward;
    if (_gap > 1 || _count % 7 == 0) return repeatWeekStartReward;
    return _cycleStart + (_count % 7) * dailyStepReward;
  }

  int get todayReward => visitedToday ? _lastReward : nextReward;

  /// Records that the seeker showed up today. This extends the streak and
  /// registers milestones but pays nothing; rewards are collected via [claim].
  /// Returns true when today was newly recorded.
  bool recordPresence() {
    if (!canVisit) return false;
    final reward = nextReward;
    if (_last != null && _gap != 1) {
      _count = 0;
      _cycleStart = repeatWeekStartReward;
    } else if (_count > 0 && _count % 7 == 0) {
      _cycleStart = repeatWeekStartReward;
    }
    _count++;
    if (_count > _best) _best = _count;
    _last = key(now);
    _dates.add(_last!);
    _lastReward = reward;
    for (final period in [7, 30]) {
      if (_count % period != 0) continue;
      final id = '$_last:$period';
      if (_milestones.any((award) => award.id == id)) continue;
      _milestones.add(
        StreakMilestone(
          id: id,
          days: _count,
          reward: period == 7 ? weeklyMilestoneReward : monthlyMilestoneReward,
          date: _last!,
        ),
      );
    }
    return true;
  }

  /// Collects today's daily reward and any milestone bonuses not yet paid,
  /// exactly once per day. Today must already be recorded.
  ({int daily, List<StreakMilestone> awards}) claim() {
    if (!visitedToday || claimedToday) {
      return (daily: 0, awards: <StreakMilestone>[]);
    }
    _claimed.add(_last!);
    final awards = _milestones
        .where((award) => !_paidMilestones.contains(award.id))
        .toList();
    _paidMilestones.addAll(awards.map((award) => award.id));
    return (daily: _lastReward, awards: awards);
  }

  /// Records presence and claims in one step.
  ({int daily, List<StreakMilestone> awards}) visit() {
    recordPresence();
    return claim();
  }

  Map<String, dynamic> toJson() => {
    'dates': _dates.toList()..sort(),
    'count': _count,
    'best': _best,
    'cycleStart': _cycleStart,
    'last': _last,
    'lastReward': _lastReward,
    'claimed': _claimed.toList()..sort(),
    'paidMilestones': _paidMilestones.toList()..sort(),
    'milestones': _milestones.map((award) => award.toJson()).toList(),
  };

  void load(
    Map<String, dynamic>? json, {
    Iterable<String> legacyDates = const [],
  }) {
    _dates
      ..clear()
      ..addAll(
        (json?['dates'] as Iterable? ?? legacyDates).whereType<String>().where(
          (value) => RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value),
        ),
      );
    final sorted = _dates.toList()..sort();
    _last = json?['last'] as String? ?? (sorted.isEmpty ? null : sorted.last);
    var run = 0;
    var best = 0;
    DateTime? previous;
    for (final date in sorted) {
      final current = DateTime.parse('${date}T00:00:00Z');
      run = previous != null && current.difference(previous).inDays == 1
          ? run + 1
          : 1;
      if (run > best) best = run;
      previous = current;
    }
    _count = json?['count'] as int? ?? run;
    _best = json?['best'] as int? ?? best;
    _cycleStart = json?['cycleStart'] as int? ??
        (sorted.isEmpty ? firstWeekStartReward : repeatWeekStartReward);
    _lastReward = json?['lastReward'] as int? ?? (sorted.isEmpty ? 0 : firstWeekStartReward);
    _milestones
      ..clear()
      ..addAll(
        (json?['milestones'] as List? ?? []).whereType<Map>().map(
          (value) => StreakMilestone.fromJson(Map<String, dynamic>.from(value)),
        ),
      );
    // Data saved before presence and rewards were separated treats every
    // recorded day and milestone as already collected.
    _claimed
      ..clear()
      ..addAll(
        json?['claimed'] is Iterable
            ? (json!['claimed'] as Iterable).whereType<String>()
            : _dates,
      );
    _paidMilestones
      ..clear()
      ..addAll(
        json?['paidMilestones'] is Iterable
            ? (json!['paidMilestones'] as Iterable).whereType<String>()
            : _milestones.map((award) => award.id),
      );
  }
}
