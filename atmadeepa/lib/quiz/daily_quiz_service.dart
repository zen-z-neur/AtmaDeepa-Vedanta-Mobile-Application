import 'dart:math';

import 'package:flutter/foundation.dart';

import 'quiz_bank.dart';
import 'quiz_question.dart';

/// A daily, resumable first-answer-only attempt. No network or AI is needed.
/// It lives inside the existing account-partitioned Dipa snapshot so answers,
/// the reward receipt and the wallet are persisted together.
class DailyQuizService extends ChangeNotifier {
  DailyQuizService({DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  static const questionCount = 3;
  static const perfectReward = 15;
  final DateTime Function() _clock;
  final Map<String, Map<String, dynamic>> _attempts = {};
  String? _activeDay;

  String get today => dateKey(_clock());
  String? get activeDay => _activeDay;
  static String dateKey(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  Map<String, dynamic>? get _attempt => _attempts[_activeDay ?? today];
  bool get isExpired => _activeDay != null && _activeDay != today;
  bool get hasToday => _attempts.containsKey(today);
  int get completedDays => _attempts.values
      .where((day) => (day['answers'] as List).length == questionCount)
      .length;
  bool get todayComplete =>
      (_attempts[today]?['answers'] as List?)?.length == questionCount;
  bool get todayRewardClaimed => _attempts[today]?['rewardClaimed'] == true;
  bool get canClaimTodayReward => todayComplete && !todayRewardClaimed;
  int get todayAnswered => (_attempts[today]?['answers'] as List?)?.length ?? 0;
  int get score => answers.where((a) => a == 0).length;
  bool get complete => answers.length == questionCount;
  bool get rewardClaimed => _attempt?['rewardClaimed'] == true;
  bool get canClaimReward => !isExpired && complete && !rewardClaimed;
  bool get showingResult => _attempt?['showingResult'] == true;
  int get index => (_attempt?['index'] as int?) ?? 0;
  List<int> get answers =>
      List<int>.unmodifiable(_attempt?['answers'] as List? ?? []);
  List<QuizQuestion> get questions => List.unmodifiable(
    (_attempt?['ids'] as List? ?? []).map((id) => QuizBank.byId[id]!),
  );
  List<int> orderFor(int index) =>
      List<int>.unmodifiable((_attempt!['orders'] as List)[index] as List);

  /// Selection is deterministic for a calendar day and bank version. Reopening
  /// or reinstalling cannot reroll it. A seeded shuffled deck visits all 200
  /// questions before repeating; each day's three questions are unique.
  void startToday() {
    _activeDay = today;
    _attempts.putIfAbsent(today, () {
      final date = _clock();
      final day = DateTime.utc(
        date.year,
        date.month,
        date.day,
      ).difference(DateTime.utc(2026)).inDays;
      final selected = <QuizQuestion>[];
      final deck = List<QuizQuestion>.of(QuizBank.questions)
        ..shuffle(Random(6700417));
      for (var i = 0; i < questionCount; i++) {
        final position = day * questionCount + i;
        selected.add(deck[position % deck.length]);
      }
      return {
        'ids': selected.map((q) => q.id).toList(),
        'orders': List.generate(
          questionCount,
          (i) => [0, 1, 2, 3]..shuffle(Random(day * 31 + i + 9187)),
        ),
        'answers': <int>[],
        'index': 0,
        'showingResult': false,
        'rewardClaimed': false,
      };
    });
    notifyListeners();
  }

  bool answer(int option) {
    if (_attempt == null ||
        isExpired ||
        showingResult ||
        option < 0 ||
        option > 3 ||
        answers.length != index) {
      return false;
    }
    (_attempt!['answers'] as List).add(option);
    notifyListeners();
    return true;
  }

  void next() {
    if (_attempt == null || isExpired || answers.length <= index) return;
    if (index == questionCount - 1) {
      _attempt!['showingResult'] = true;
    } else {
      _attempt!['index'] = index + 1;
    }
    notifyListeners();
  }

  /// Called only by the wallet, before its single combined notification.
  bool takePerfectReward() {
    if (isExpired || !complete || score != questionCount || rewardClaimed) {
      return false;
    }
    _attempt!['rewardClaimed'] = true;
    return true;
  }

  /// Marks today's completed quiz reward as claimed when the user taps Claim.
  bool claimReward() {
    final target = _attempt ?? _attempts[today];
    if (target == null) return false;
    final ans = target['answers'] as List? ?? const [];
    if (isExpired ||
        ans.length != questionCount ||
        target['rewardClaimed'] == true) {
      return false;
    }
    target['rewardClaimed'] = true;
    return true;
  }

  Map<String, dynamic> toJson() => {
    // Round trip creates a detached snapshot; subsequent taps cannot change a
    // preference write or cloud payload already in flight.
    // Note: `orders` is serialized as a Map<String, List<int>> (`{'0': [...], ...}`)
    // instead of a nested List<List<int>> because Cloud Firestore rejects
    // directly nested arrays (`Nested arrays are not supported`).
    'attempts': _attempts.map(
      (day, a) => MapEntry(day, {
        ...a,
        'ids': List.of(a['ids'] as List),
        'answers': List.of(a['answers'] as List),
        'orders': {
          for (var i = 0; i < (a['orders'] as List).length; i++)
            '$i': List<int>.from((a['orders'] as List)[i] as List),
        },
      }),
    ),
  };

  static List<List<int>>? _parseOrders(Object? rawOrders) {
    if (rawOrders is List) {
      if (rawOrders.length != questionCount) return null;
      final parsed = <List<int>>[];
      for (final o in rawOrders) {
        if (o is! List ||
            o.length != 4 ||
            o.toSet().length != 4 ||
            o.any((n) => n is! int || n < 0 || n > 3)) {
          return null;
        }
        parsed.add(List<int>.of(o.cast<int>()));
      }
      return parsed;
    }
    if (rawOrders is Map) {
      if (rawOrders.length != questionCount) return null;
      final parsed = <List<int>>[];
      for (var i = 0; i < questionCount; i++) {
        final o = rawOrders['$i'] ?? rawOrders[i];
        if (o is! List ||
            o.length != 4 ||
            o.toSet().length != 4 ||
            o.any((n) => n is! int || n < 0 || n > 3)) {
          return null;
        }
        parsed.add(List<int>.of(o.cast<int>()));
      }
      return parsed;
    }
    return null;
  }

  void loadFromJson(Map<String, dynamic>? json) {
    _activeDay = null;
    _attempts.clear();
    final attempts = json?['attempts'];
    if (attempts is! Map) return;
    for (final entry in attempts.entries) {
      final raw = entry.value;
      if (entry.key is! String ||
          DateTime.tryParse(entry.key as String) == null ||
          raw is! Map) {
        continue;
      }
      final ids = raw['ids'], answers = raw['answers'];
      final parsedOrders = _parseOrders(raw['orders']);
      final index = raw['index'];
      if (ids is! List ||
          ids.length != questionCount ||
          ids.toSet().length != questionCount ||
          ids.any((id) => !QuizBank.byId.containsKey(id)) ||
          parsedOrders == null ||
          answers is! List ||
          answers.length > questionCount ||
          answers.any((n) => n is! int || n < 0 || n > 3) ||
          index is! int ||
          index < 0 ||
          index >= questionCount ||
          index > answers.length ||
          answers.length > index + 1 ||
          (raw['showingResult'] == true && answers.length != questionCount) ||
          (raw['rewardClaimed'] == true && answers.length != questionCount)) {
        continue;
      }
      _attempts[entry.key as String] = {
        'ids': List.of(ids),
        'orders': parsedOrders,
        'answers': List.of(answers),
        'index': index,
        'showingResult': raw['showingResult'] == true,
        'rewardClaimed': raw['rewardClaimed'] == true,
      };
    }
  }
}
