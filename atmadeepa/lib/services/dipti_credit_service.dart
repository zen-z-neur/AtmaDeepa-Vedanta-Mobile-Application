import 'package:flutter/foundation.dart';

import '../quiz/daily_quiz_service.dart';
import 'daily_streak.dart';
export 'daily_streak.dart' show StreakMilestone;
import 'sankalpa_service.dart';
export 'sankalpa_service.dart'
    show
        SankalpaChallenge,
        SankalpaDifficulty,
        SankalpaMetricType,
        SankalpaProgress,
        SankalpaRequirement,
        SankalpaRequirementStatus,
        SankalpaState;

import 'acharya_service.dart' show CommentaryLength;

/// Categories of spiritual AI actions in AtmaDeepa with balanced Dipa (दीप) offering costs
/// derived from compute, token throughput, and contemplation depth.
enum DiptiAction {
  acharyaChat(
    cost: 20,
    label: 'Acharya Dialogue',
    devanagari: 'आचार्य संवाद',
    description: 'Inquire directly with AI Acharya on scripture and life.',
  ),
  shlokaRecitation(
    cost: 10,
    label: 'Divine AI Chanting',
    devanagari: 'मन्त्र गान',
    description: 'Synthesize high-fidelity Sanskrit recitation via Gemini TTS.',
  ),
  verseCommentary(
    cost: 5,
    label: 'Vedantic Commentary',
    devanagari: 'भाष्य विचार',
    description:
        'Generate structured Vedantic purport and philosophical insight.',
  ),
  verseCommentaryShort(
    cost: 3,
    label: 'Short Commentary',
    devanagari: 'संक्षिप्त भाष्य',
    description: 'One concise paragraph distilling the core non-dual truth.',
  ),
  verseCommentaryLong(
    cost: 10,
    label: 'In-Depth Commentary',
    devanagari: 'विस्तृत भाष्य',
    description: 'Detailed 3–4 paragraph philosophical study and inquiry.',
  ),
  nididhyasana(
    cost: 10,
    label: 'Contemplation Guide',
    devanagari: 'निदिध्यासनम्',
    description: 'Generate step-by-step meditation and self-inquiry methods.',
  ),
  quickBreakdown(
    cost: 3,
    label: 'Word Breakdown',
    devanagari: 'पदच्छेद',
    description: 'Concise grammatical analysis and semantic breakdown.',
  );

  const DiptiAction({
    required this.cost,
    required this.label,
    required this.devanagari,
    required this.description,
  });

  final int cost;
  final String label;
  final String devanagari;
  final String description;

  static DiptiAction forCommentaryLength(CommentaryLength length) =>
      switch (length) {
        CommentaryLength.short => DiptiAction.verseCommentaryShort,
        CommentaryLength.medium => DiptiAction.verseCommentary,
        CommentaryLength.long => DiptiAction.verseCommentaryLong,
      };
}

/// Alias for Dipa Offering action
typedef DipaAction = DiptiAction;

/// Standard spiritual packs for acquiring Dipa offerings to support continuous
/// contemplation, personalized Acharya guidance, and Vedic scripture preservation.
class DipaPack {
  const DipaPack({
    required this.id,
    required this.name,
    required this.devanagari,
    required this.dipaAmount,
    this.bonusDipas = 0,
    required this.priceInr,
    required this.priceUsd,
    required this.subtitle,
    this.isPopular = false,
  });

  final String id;
  final String name;
  final String devanagari;
  final int dipaAmount;
  final int bonusDipas;
  final String priceInr;
  final String priceUsd;
  final String subtitle;
  final bool isPopular;

  int get totalDipas => dipaAmount + bonusDipas;
  String get formattedPrice => '₹$priceInr / \$$priceUsd';

  static const List<DipaPack> standardPacks = [
    DipaPack(
      id: 'pack_pradipa',
      name: 'Pradīpa Offering',
      devanagari: 'प्रदीप अर्पण',
      dipaAmount: 50,
      bonusDipas: 0,
      priceInr: '49',
      priceUsd: '0.99',
      subtitle: 'Ideal for occasional questions & shloka contemplation',
    ),
    DipaPack(
      id: 'pack_sadhana',
      name: 'Sādhana Light',
      devanagari: 'साधना दीप',
      dipaAmount: 150,
      bonusDipas: 25,
      priceInr: '149',
      priceUsd: '2.49',
      subtitle: 'Daily contemplation, Nididhyāsana & Acharya inquiries',
      isPopular: true,
    ),
    DipaPack(
      id: 'pack_maha_jnana',
      name: 'Mahā Jñāna Jyoti',
      devanagari: 'महा ज्ञान ज्योति',
      dipaAmount: 400,
      bonusDipas: 100,
      priceInr: '399',
      priceUsd: '4.99',
      subtitle: 'Deep immersion across Upanishads, Gita, and Advaita texts',
    ),
    DipaPack(
      id: 'pack_akhanda',
      name: 'Akhaṇḍa Dīpa Patron',
      devanagari: 'अखण्ड दीप संरक्षक',
      dipaAmount: 1000,
      bonusDipas: 350,
      priceInr: '899',
      priceUsd: '9.99',
      subtitle: 'Unrestricted contemplation & supporting Vedic app development',
    ),
  ];
}

/// A recorded exchange or replenishment of Dipa (दीप) offerings.
class DiptiTransaction {
  const DiptiTransaction({
    required this.id,
    required this.actionName,
    required this.amount,
    required this.balanceAfter,
    required this.timestamp,
    this.note,
  });

  final String id;
  final String actionName;
  final int amount; // Negative for consumption, positive for awards/replenish
  final int balanceAfter;
  final DateTime timestamp;
  final String? note;

  Map<String, dynamic> toJson() => {
    'id': id,
    'actionName': actionName,
    'amount': amount,
    'balanceAfter': balanceAfter,
    'timestamp': timestamp.toIso8601String(),
    if (note != null) 'note': note,
  };

  factory DiptiTransaction.fromJson(
    Map<String, dynamic> json,
  ) => DiptiTransaction(
    id: json['id'] as String? ?? 'tx_${DateTime.now().millisecondsSinceEpoch}',
    actionName: json['actionName'] as String? ?? 'Dipa Offering',
    amount: json['amount'] as int? ?? 0,
    balanceAfter: json['balanceAfter'] as int? ?? 0,
    timestamp: json['timestamp'] != null
        ? DateTime.tryParse(json['timestamp'] as String) ?? DateTime.now()
        : DateTime.now(),
    note: json['note'] as String?,
  );
}

typedef DipaTransaction = DiptiTransaction;

/// Creative spiritual credit system embodying the light of the Self (आत्मदीपः).
///
/// In Advaita Vedanta, the sacred dialogue between Guru (Acharya) and Shishya (Sadhak)
/// is an exchange of reverent inquiry (Praśna) and divine light (Dipa - दीप).
/// Rather than commercial tokens, seekers offer and receive Dipa (दीप) offerings.
class DiptiCreditService with ChangeNotifier {
  DiptiCreditService({
    int initialBalance = defaultInitialBalance,
    this.quizRewardsEnabled = true,
    DateTime Function()? clock,
  }) : _balance = initialBalance,
       streak = DailyStreak(clock: clock),
       sankalpa = SankalpaState(clock: clock) {
    quiz.addListener(_onQuizChanged);
  }

  final DailyQuizService quiz = DailyQuizService();
  final SankalpaState sankalpa;
  bool quizRewardsEnabled;

  bool _loadingWallet = false;
  void _onQuizChanged() {
    if (_loadingWallet) return;
    notifyListeners();
  }

  /// Manually claims the Daily Quiz reward (+15 Dipas) after quiz completion.
  int claimQuizReward() {
    if (!quizRewardsEnabled) return 0;
    if (!quiz.claimReward()) return 0;
    const reward = DailyQuizService.perfectReward;
    _balance += reward;
    _record(
      actionName: 'Daily quiz',
      amount: reward,
      note: 'quiz:${quiz.activeDay ?? quiz.today}:${quiz.score}/3',
    );
    notifyListeners();
    return reward;
  }

  @override
  void dispose() {
    quiz.removeListener(_onQuizChanged);
    quiz.dispose();
    super.dispose();
  }

  static const int defaultInitialBalance = 48;

  final DailyStreak streak;
  static const int dailyGiftAmount = 15;
  static const int rewardedAdAmount = 20;
  int _balance;
  int get balance => _balance;
  // Transient reward feedback; never restored from wallet/cloud history.
  int _earnedSinceTaken = 0;
  int takeEarnedReward() {
    final amount = _earnedSinceTaken;
    _earnedSinceTaken = 0;
    return amount;
  }

  final List<DiptiTransaction> _history = [];
  List<DiptiTransaction> get history => List.unmodifiable(_history);
  DateTime? get lastCheckInDate => streak.lastVisit;
  int get checkInStreak => streak.count;

  final Set<String> _completedChallenges = {};
  Set<String> get completedChallenges => Set.unmodifiable(_completedChallenges);

  Set<String> get claimedDates => streak.dates;
  static String dateKey(DateTime dt) => DailyStreak.key(dt);
  bool hasEnough(DiptiAction action) => _balance >= action.cost;
  bool isDateClaimed(DateTime dt) => streak.claimedDates.contains(dateKey(dt));
  bool get canClaimDailyCheckIn => !streak.claimedToday;
  int claimDailyGift() => claimDailyCheckIn();

  /// Counts today towards the streak because the seeker opened the app online.
  /// Independent of whether the daily Dipa reward is ever collected.
  bool recordStreakPresence() {
    if (!quizRewardsEnabled) return false;
    if (!streak.recordPresence()) return false;
    notifyListeners();
    return true;
  }

  /// Collects the daily check-in reward (and any pending streak milestones).
  int claimDailyCheckIn() {
    if (!quizRewardsEnabled) return 0;
    final result = streak.visit();
    if (result.daily == 0) return 0;
    _balance += result.daily;
    _record(
      actionName: 'Daily Check-in',
      amount: result.daily,
      note: 'Day ${streak.count} · ${dateKey(streak.now)}',
    );
    for (final award in result.awards) {
      _balance += award.reward;
      _record(
        actionName: award.isMonthly
            ? 'Monthly streak milestone'
            : 'Weekly streak milestone',
        amount: award.reward,
        note: '${award.days} consecutive days · ${award.id}',
      );
    }
    notifyListeners();
    return result.daily +
        result.awards.fold<int>(0, (total, award) => total + award.reward);
  }

  /// Completes a Sankalpa challenge and awards Dipas.
  bool completeChallenge(String challengeId, {int? customReward}) {
    if (!quizRewardsEnabled) return false;
    if (_completedChallenges.contains(challengeId)) return false;
    final challenge =
        SankalpaChallenge.byId(challengeId) ??
        SankalpaChallenge(
          id: challengeId,
          title: 'Sankalpa Challenge',
          devanagari: 'सङ्कल्प',
          description: 'Spiritual discipline challenge',
          reward: customReward ?? 25,
          iconName: 'stars',
        );
    final reward = customReward ?? challenge.reward;
    _completedChallenges.add(challengeId);
    _balance += reward;
    _record(
      actionName: 'Sankalpa: ${challenge.title}',
      amount: reward,
      note: 'Sankalpa challenge accomplished',
    );
    notifyListeners();
    return true;
  }

  /// Claims or auto-awards today's 3-challenge Sankalpa Triad once all 3 are completed,
  /// placing today's challenges on cooldown until tomorrow.
  int claimDailySankalpaTriad() {
    if (!quizRewardsEnabled) return 0;
    if (sankalpa.isOnCooldownToday) return 0;
    if (!sankalpa.allTodayCompleted(_completedChallenges)) return 0;
    final reward = sankalpa.todayTriadReward;
    final day = sankalpa.todayKey;
    for (final c in sankalpa.todayChallenges) {
      _completedChallenges.add('$day:${c.id}');
    }
    sankalpa.markTodayCooldown();
    _balance += reward;
    _record(
      actionName: 'Daily Sankalpa Triad',
      amount: reward,
      note: 'Completed all 3 daily Sankalpas · $day',
    );
    notifyListeners();
    return reward;
  }

  int _evaluateAutoSankalpaAwards() {
    if (!quizRewardsEnabled || _loadingWallet) return 0;
    var awarded = 0;

    // 1. Check if all 3 of today's daily challenges are now complete
    if (!sankalpa.isOnCooldownToday &&
        sankalpa.allTodayCompleted(_completedChallenges)) {
      final triadReward = sankalpa.todayTriadReward;
      final day = sankalpa.todayKey;
      for (final c in sankalpa.todayChallenges) {
        _completedChallenges.add('$day:${c.id}');
      }
      sankalpa.markTodayCooldown();
      _balance += triadReward;
      _record(
        actionName: 'Daily Sankalpa Triad',
        amount: triadReward,
        note: 'Completed all 3 daily Sankalpas · $day',
      );
      awarded += triadReward;
    }

    // 2. Check if any whole-scripture Pārāyaṇa challenge was just completed
    for (final parayana in SankalpaChallenge.parayanaPool) {
      if (_completedChallenges.contains(parayana.id)) continue;
      final progress = sankalpa.progressFor(
        parayana,
        completedChallengeIds: _completedChallenges,
      );
      if (progress.isCompleted) {
        _completedChallenges.add(parayana.id);
        _balance += parayana.reward;
        _record(
          actionName: 'Pārāyaṇa: ${parayana.title}',
          amount: parayana.reward,
          note: 'Completed whole scripture · ${parayana.id}',
        );
        awarded += parayana.reward;
      }
    }
    return awarded;
  }

  void recordVerseRead({
    required String verseId,
    required String scriptureId,
    String? categoryName,
    int? totalScriptureVerses,
  }) {
    sankalpa.recordVerseRead(
      verseId: verseId,
      scriptureId: scriptureId,
      categoryName: categoryName,
      totalScriptureVerses: totalScriptureVerses,
    );
    _evaluateAutoSankalpaAwards();
    notifyListeners();
  }

  void recordAiChantPlayed() {
    sankalpa.recordAiChantPlayed();
    _evaluateAutoSankalpaAwards();
    notifyListeners();
  }

  void recordNididhyasana() {
    sankalpa.recordNididhyasana();
    _evaluateAutoSankalpaAwards();
    notifyListeners();
  }

  void recordAcharyaStudy() {
    sankalpa.recordAcharyaStudy();
    _evaluateAutoSankalpaAwards();
    notifyListeners();
  }

  void recordSanghaDiscussionCreated() {
    sankalpa.recordSanghaDiscussionCreated();
    _evaluateAutoSankalpaAwards();
    notifyListeners();
  }

  void recordSanghaReplyCreated() {
    sankalpa.recordSanghaReplyCreated();
    _evaluateAutoSankalpaAwards();
    notifyListeners();
  }

  /// Claims a spiritual referral / invite code.
  bool redeemInviteCode(String code) {
    if (!quizRewardsEnabled) return false;
    final clean = code.trim().toUpperCase();
    if (clean.isEmpty || clean.length < 3) return false;
    final id = 'referral_$clean';
    if (_completedChallenges.contains(id)) return false;
    _completedChallenges.add(id);
    const reward = 50;
    _balance += reward;
    _record(
      actionName: 'Satsanga Seeker Invite',
      amount: reward,
      note: 'Claimed friend invite code: $clean',
    );
    notifyListeners();
    return true;
  }

  /// Purchases/Offers a sacred Dipa pack to replenish balance.
  void purchasePack(DipaPack pack) {
    if (!quizRewardsEnabled) return;
    final total = pack.totalDipas;
    _balance += total;
    _record(
      actionName: 'Offering: ${pack.name}',
      amount: total,
      note: 'Acquired ${pack.formattedPrice}',
    );
    notifyListeners();
  }

  /// Alias for [hasEnough]
  bool canAfford(DiptiAction action) => _balance >= action.cost;

  /// Consumes Dipa for a completed spiritual action.
  /// Returns `true` if consumed successfully, `false` if balance was insufficient.
  bool consume(DiptiAction action, {String? note}) {
    if (!quizRewardsEnabled) return false;
    if (_balance < action.cost) return false;
    _balance -= action.cost;
    _record(actionName: action.label, amount: -action.cost, note: note);
    notifyListeners();
    return true;
  }

  /// Replenishes Dipa offerings (e.g. initial gift, testing top-up, daily streak, milestones).
  void replenish(int amount, {String? reason, bool forceDeveloper = false}) {
    if (!quizRewardsEnabled && !forceDeveloper) return;
    if (amount <= 0) return;
    _balance += amount;
    _record(
      actionName: reason ?? 'Prasāda Replenishment',
      amount: amount,
      note: reason,
    );
    notifyListeners();
  }

  /// Decreases Dipa offerings (useful for developer testing of low/empty balances).
  void decrease(int amount, {String? reason}) {
    if (amount <= 0) return;
    final actualDeduction = amount > _balance ? _balance : amount;
    _balance -= actualDeduction;
    _record(
      actionName: reason ?? 'Developer Dipa Decrease',
      amount: -actualDeduction,
      note: reason,
      earned: false,
    );
    notifyListeners();
  }

  /// Adjusts Dipa balance by a positive or negative delta for developer testing.
  void adjustBalance(int delta, {String? reason}) {
    if (delta == 0) return;
    if (delta > 0) {
      replenish(delta, reason: reason ?? 'Developer Dipa +$delta', forceDeveloper: true);
    } else {
      decrease(-delta, reason: reason ?? 'Developer Dipa $delta');
    }
  }

  /// Resets today's daily check-in, daily quiz, and daily Sankalpa progress for developer testing.
  void resetDailyPracticeForDeveloper() {
    streak.claimedDates.remove(dateKey(streak.now));
    quiz.loadFromJson(null);
    final todayPrefix = '${sankalpa.todayKey}:';
    _completedChallenges.removeWhere((id) => id.startsWith(todayPrefix));
    sankalpa.loadFromJson(null);
    notifyListeners();
  }

  /// Resets balance to a set amount (useful for testing phase).
  void resetTo(int amount, {String? reason, bool celebrate = false}) {
    final diff = amount - _balance;
    _balance = amount;
    _record(
      actionName: reason ?? 'Test Balance Reset',
      earned: celebrate,
      amount: diff,
      note: reason,
    );
    notifyListeners();
  }

  void _record({
    required String actionName,
    required int amount,
    String? note,
    bool earned = true,
  }) {
    if (earned && amount > 0) _earnedSinceTaken += amount;
    _history.insert(
      0,
      DiptiTransaction(
        id: 'tx_${DateTime.now().microsecondsSinceEpoch}',
        actionName: actionName,
        amount: amount,
        balanceAfter: _balance,
        timestamp: DateTime.now(),
        note: note,
      ),
    );
    // Keep reasonable history size
    if (_history.length > 50) {
      _history.removeRange(50, _history.length);
    }
  }

  Map<String, dynamic> toJson() => {
    'balance': _balance,
    'dailyQuiz': quiz.toJson(),
    'history': _history.map((tx) => tx.toJson()).toList(),
    'streakV2': streak.toJson(),
    'sankalpaV2': sankalpa.toJson(),
    if (lastCheckInDate != null)
      'lastCheckInDate': lastCheckInDate!.toIso8601String(),
    'checkInStreak': checkInStreak,
    'completedChallenges': _completedChallenges.toList(),
    'claimedDates': claimedDates.toList(),
  };

  void loadFromJson(Map<String, dynamic>? json) {
    json ??= {'balance': defaultInitialBalance};
    _loadingWallet = true;
    quiz.loadFromJson(
      json['dailyQuiz'] is Map
          ? Map<String, dynamic>.from(json['dailyQuiz'] as Map)
          : null,
    );
    _balance = json['balance'] as int? ?? defaultInitialBalance;
    _history.clear();
    final rawHistory = json['history'] as List? ?? [];
    for (final raw in rawHistory) {
      if (raw is Map<String, dynamic>) {
        _history.add(DiptiTransaction.fromJson(raw));
      } else if (raw is Map) {
        _history.add(DiptiTransaction.fromJson(Map<String, dynamic>.from(raw)));
      }
    }
    _completedChallenges.clear();
    final rawChallenges = json['completedChallenges'] as List? ?? [];
    for (final c in rawChallenges) {
      if (c is String) _completedChallenges.add(c);
    }
    final legacy = (json['claimedDates'] as List? ?? [])
        .whereType<String>()
        .toSet();
    final last = DateTime.tryParse(json['lastCheckInDate'] as String? ?? '');
    if (last != null) legacy.add(dateKey(last));
    streak.load(
      json['streakV2'] is Map
          ? Map<String, dynamic>.from(json['streakV2'] as Map)
          : null,
      legacyDates: legacy,
    );
    sankalpa.loadFromJson(
      json['sankalpaV2'] is Map
          ? Map<String, dynamic>.from(json['sankalpaV2'] as Map)
          : null,
    );
    _loadingWallet = false;
    _earnedSinceTaken = 0;
    notifyListeners();
  }
}

/// Alias for DipaOfferingService
typedef DipaOfferingService = DiptiCreditService;
