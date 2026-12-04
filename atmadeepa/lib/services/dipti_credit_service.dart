import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../quiz/daily_quiz_service.dart';
import 'daily_streak.dart';
import 'practice_milestone.dart';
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
/// calibrated for 200-user Gemini API capacity, token/audio cost, user importance, and demand.
enum DiptiAction {
  acharyaChat(
    cost: 10,
    label: 'Acharya Dialogue',
    devanagari: 'आचार्य संवाद',
    description:
        'Full RAG Satsang dialogue with Acharya on scripture and life.',
  ),
  innerGuidance(
    cost: 8,
    label: 'Inner-State Guidance',
    devanagari: 'अन्तःस्थिति मार्गदर्शन',
    description:
        'Personal contemplative counseling for inner states and emotions.',
  ),
  shlokaRecitation(
    cost: 12,
    label: 'Divine AI Chanting',
    devanagari: 'मन्त्र गान',
    description:
        'Synthesize high-fidelity Sanskrit recitation via Gemini TTS (Device TTS is free).',
  ),
  verseCommentary(
    cost: 4,
    label: 'Vedantic Commentary',
    devanagari: 'भाष्य विचार',
    description:
        'Generate structured Vedantic purport and philosophical insight.',
  ),
  verseCommentaryShort(
    cost: 2,
    label: 'Short Commentary',
    devanagari: 'संक्षिप्त भाष्य',
    description: 'One concise paragraph distilling the core non-dual truth.',
  ),
  verseCommentaryLong(
    cost: 7,
    label: 'In-Depth Commentary',
    devanagari: 'विस्तृत भाष्य',
    description: 'Detailed 3–4 paragraph philosophical study and inquiry.',
  ),
  conceptDissection(
    cost: 5,
    label: 'Concept Dissection',
    devanagari: 'तत्त्व विवेचन',
    description:
        'Sharp Advaitic dissection of a Vedantic concept and common doubt.',
  ),
  nididhyasana(
    cost: 4,
    label: 'Guided Nididhyasana',
    devanagari: 'निदिध्यासनम्',
    description: 'Generate step-by-step meditation and self-inquiry methods.',
  ),
  quizFollowUp(
    cost: 4,
    label: 'Quiz AI Explanation',
    devanagari: 'प्रश्नोत्तरी विवेचन',
    description:
        'Ask Acharya-AI to clarify a Daily Quiz question and its verse.',
  ),
  quickBreakdown(
    cost: 2,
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

  final _badgeDates = <String, String>{};
  Map<String, String> get badgeDates => Map.unmodifiable(_badgeDates);
  final _claimedBadges = <String>{};
  bool isMilestoneClaimed(String id) => _claimedBadges.contains(id);
  int get unclaimedMilestoneCount =>
      _badgeDates.keys.where((id) => !_claimedBadges.contains(id)).length;
  int get unclaimedMilestoneDipas => _badgeDates.keys
      .where((id) => !_claimedBadges.contains(id))
      .fold<int>(
        0,
        (sum, id) => sum + (PracticeMilestone.byId[id]?.reward ?? 0),
      );

  int claimMilestone(String id) {
    final badge = PracticeMilestone.byId[id];
    if (!quizRewardsEnabled ||
        badge == null ||
        !_badgeDates.containsKey(id) ||
        !_claimedBadges.add(id)) {
      return 0;
    }
    if (badge.challengeId != null) _completedChallenges.add(badge.challengeId!);
    _balance += badge.reward;
    _record(
      actionName: badge.name,
      amount: badge.reward,
      note: badge.id,
      id: 'milestone_${badge.id}',
    );
    notifyListeners();
    return badge.reward;
  }

  String? _latestBadgeId;
  String? get latestBadgeId => _latestBadgeId;
  void _saveBadgeDate(String id, String day) {
    _badgeDates[id] = day;
    final previous = _badgeDates[_latestBadgeId];
    if (previous == null || day.compareTo(previous) >= 0) _latestBadgeId = id;
  }

  int _reflectionCount = 0;
  int _chantsListened = 0;
  int _acharyaExchanges = 0;
  int _innerGuidanceExchanges = 0;
  int _sadhanaCompletions = 0;
  int _deepestAcharyaDialogue = 0;
  final Set<String> _completedInnerGuidancePractices = {};

  int practiceProgress(PracticeMilestone badge) => switch (badge.metric) {
    PracticeMetric.acharyaDialogueDepth => _deepestAcharyaDialogue,
    PracticeMetric.innerGuidancePractices =>
      _completedInnerGuidancePractices.length,
    PracticeMetric.pathTotal => switch (badge.path) {
      PracticePath.parayana => sankalpa.readVersesCountForScripture(
        badge.scriptureId!,
      ),
      PracticePath.shloka => sankalpa.distinctVerses,
      PracticePath.scripture => sankalpa.exploredScriptures,
      PracticePath.reflection => _reflectionCount,
      PracticePath.quiz => quiz.completedDays,
      PracticePath.sankalpa => sankalpa.completedTriads,
      PracticePath.chanting => _chantsListened,
      PracticePath.acharya => _acharyaExchanges,
      PracticePath.innerGuidance => _innerGuidanceExchanges,
      PracticePath.sadhana => _sadhanaCompletions,
      PracticePath.streak => streak.best,
    },
  };

  void recordReflectionCount(int count) {
    if (_reflectionCount == count) return;
    _reflectionCount = count;
    _awardPracticeMilestones();
    notifyListeners();
  }

  void _awardPracticeMilestones() {
    if (!quizRewardsEnabled) return;

    for (final badge in PracticeMilestone.all) {
      if (_badgeDates.containsKey(badge.id) ||
          practiceProgress(badge) < badge.target) {
        continue;
      }
      _saveBadgeDate(badge.id, dateKey(streak.now));
    }
  }

  bool _loadingWallet = false;
  void _onQuizChanged() {
    if (_loadingWallet) return;
    if (quiz.todayComplete && sankalpa.recordDailyQuizCompleted()) {
      _evaluateAutoSankalpaAwards();
    }
    _awardPracticeMilestones();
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

  static const int defaultInitialBalance = 30;

  final DailyStreak streak;
  static const int dailyGiftAmount = 4;
  static const int rewardedAdAmount = 12;
  static const int referralRewardAmount = 25;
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

  final Set<String> _processedPurchaseIds = {};
  Set<String> get processedPurchaseIds =>
      Set.unmodifiable(_processedPurchaseIds);
  bool hasProcessedPurchase(String transactionId) =>
      _processedPurchaseIds.contains(transactionId);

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
    _awardPracticeMilestones();
    notifyListeners();
    return true;
  }

  /// Collects the daily check-in reward (and any pending streak milestones).
  int claimDailyCheckIn() {
    if (!quizRewardsEnabled) return 0;
    final result = streak.visit();
    if (result.daily == 0) return 0;
    _awardPracticeMilestones();
    _balance += result.daily;
    _record(
      actionName: 'Daily Check-in',
      amount: result.daily,
      note: 'Day ${streak.count} · ${dateKey(streak.now)}',
    );
    for (final award in result.awards.where(
      (award) => award.days != 7 && award.days != 30,
    )) {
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
        result.awards
            .where((award) => award.days != 7 && award.days != 30)
            .fold<int>(0, (total, award) => total + award.reward);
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

  /// Claims an individual completed challenge from today's Sankalpa triad.
  int claimDailyChallenge(String challengeId) {
    if (!quizRewardsEnabled) return 0;
    final day = sankalpa.todayKey;
    final challenge = sankalpa.todayChallenges
        .where((c) => c.id == challengeId)
        .firstOrNull;
    if (challenge == null) return 0;
    final key = '$day:${challenge.id}';
    if (_completedChallenges.contains(key) || sankalpa.isOnCooldownToday) {
      return 0;
    }
    final progress = sankalpa.progressFor(
      challenge,
      completedChallengeIds: _completedChallenges,
    );
    if (!progress.isCompleted) return 0;
    _completedChallenges.add(key);
    _balance += challenge.reward;
    _record(
      actionName: 'Sankalpa: ${challenge.title}',
      amount: challenge.reward,
      note: 'Daily Sankalpa completed · $day',
    );
    _evaluateAutoSankalpaAwards();
    _awardPracticeMilestones();
    notifyListeners();
    return challenge.reward;
  }

  /// Claims or auto-awards today's 3-challenge Sankalpa Triad + completion bonus
  /// once all 3 are completed, placing today's challenges on cooldown until tomorrow.
  int claimDailySankalpaTriad() {
    if (!quizRewardsEnabled) return 0;
    if (sankalpa.isOnCooldownToday) return 0;
    if (!sankalpa.allTodayCompleted(_completedChallenges)) return 0;
    final awarded = _grantTriadCompletionAwards();
    if (awarded > 0) {
      _awardPracticeMilestones();
      notifyListeners();
    }
    return awarded;
  }

  int _grantTriadCompletionAwards() {
    final day = sankalpa.todayKey;
    var awarded = 0;
    for (final c in sankalpa.todayChallenges) {
      if (_completedChallenges.add('$day:${c.id}')) {
        _balance += c.reward;
        _record(
          actionName: 'Sankalpa: ${c.title}',
          amount: c.reward,
          note: 'Daily Sankalpa completed · $day',
        );
        awarded += c.reward;
      }
    }
    if (sankalpa.markTodayCooldown()) {
      const bonus = SankalpaState.triadCompletionBonus;
      _balance += bonus;
      _record(
        actionName: 'Daily Sankalpa Triad',
        amount: bonus,
        note: 'Completed all 3 daily Sankalpas + bonus · $day',
      );
      awarded += bonus;
    }
    return awarded;
  }

  int _evaluateAutoSankalpaAwards() {
    if (!quizRewardsEnabled || _loadingWallet) return 0;
    var awarded = 0;

    // Auto-award full triad + bonus when all 3 daily Sankalpas are completed
    if (!sankalpa.isOnCooldownToday &&
        sankalpa.allTodayCompleted(_completedChallenges)) {
      awarded += _grantTriadCompletionAwards();
    }

    // Full-scripture achievements are collected from their milestone sheet.
    _awardPracticeMilestones();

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
    _awardPracticeMilestones();
    notifyListeners();
  }

  void recordAiChantPlayed() {
    sankalpa.recordAiChantPlayed();
    _chantsListened++;
    _evaluateAutoSankalpaAwards();
    _awardPracticeMilestones();
    notifyListeners();
  }

  void recordNididhyasana() {
    sankalpa.recordNididhyasana();
    _evaluateAutoSankalpaAwards();
    _awardPracticeMilestones();
    notifyListeners();
  }

  void recordAcharyaStudy({bool innerGuidance = false, int dialogueDepth = 1}) {
    sankalpa.recordAcharyaStudy();
    if (innerGuidance) {
      _innerGuidanceExchanges++;
      sankalpa.recordInnerGuidanceCompleted();
    } else {
      _acharyaExchanges++;
      _deepestAcharyaDialogue = math.max(
        _deepestAcharyaDialogue,
        dialogueDepth,
      );
    }
    _evaluateAutoSankalpaAwards();
    _awardPracticeMilestones();
    notifyListeners();
  }

  void recordInnerGuidancePractice(String stateId) {
    if (stateId.isEmpty) return;
    _completedInnerGuidancePractices.add(stateId);
    sankalpa.recordInnerGuidanceCompleted();
    _evaluateAutoSankalpaAwards();
    _awardPracticeMilestones();
    notifyListeners();
  }

  void recordSadhanaCompleted() {
    _sadhanaCompletions++;
    sankalpa.recordSadhanaCompleted();
    _evaluateAutoSankalpaAwards();
    _awardPracticeMilestones();
    notifyListeners();
  }

  void recordReflectionWritten(String verseId) {
    if (sankalpa.recordReflectionWritten(verseId)) {
      _evaluateAutoSankalpaAwards();
      _awardPracticeMilestones();
      notifyListeners();
    }
  }

  void syncSadhanaCompletions(int totalFromLog) {
    if (totalFromLog <= _sadhanaCompletions) return;
    _sadhanaCompletions = totalFromLog;
    _awardPracticeMilestones();
    notifyListeners();
  }

  void recordSanghaDiscussionCreated() {
    sankalpa.recordSanghaDiscussionCreated();
    _evaluateAutoSankalpaAwards();
    _awardPracticeMilestones();
    notifyListeners();
  }

  void recordSanghaReplyCreated() {
    sankalpa.recordSanghaReplyCreated();
    _evaluateAutoSankalpaAwards();
    _awardPracticeMilestones();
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
    const reward = referralRewardAmount;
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

  /// Credits a verified Google Pay (or Test GPay) Dipa pack purchase once per [transactionId].
  ///
  /// Returns `false` if rewards are disabled or [transactionId] was already processed.
  bool purchasePackWithReceipt({
    required DipaPack pack,
    required String transactionId,
    required String paymentSummary,
    bool isTestMode = false,
  }) {
    if (!quizRewardsEnabled) return false;
    final cleanId = transactionId.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    if (cleanId.isEmpty ||
        !_processedPurchaseIds.add(cleanId) ||
        _history.any((tx) => tx.id == cleanId)) {
      return false;
    }
    final total = pack.totalDipas;
    _balance += total;
    final prefix = isTestMode ? 'GPay Test' : 'Google Pay';
    final cleanSummary = paymentSummary.trim();
    _record(
      id: cleanId,
      actionName: 'Offering: ${pack.name}',
      amount: total,
      note: cleanSummary.isEmpty ? prefix : '$prefix · $cleanSummary',
    );
    notifyListeners();
    return true;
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
      replenish(
        delta,
        reason: reason ?? 'Developer Dipa +$delta',
        forceDeveloper: true,
      );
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
    String? id,
  }) {
    if (earned && amount > 0) _earnedSinceTaken += amount;
    _history.insert(
      0,
      DiptiTransaction(
        id: id ?? 'tx_${DateTime.now().microsecondsSinceEpoch}',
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
    'practiceBadges': Map.of(_badgeDates),
    'claimedMilestones': _claimedBadges.toList()..sort(),
    if (_latestBadgeId != null) 'latestBadgeId': _latestBadgeId,
    'reflectionCount': _reflectionCount,
    'practiceActivity': {
      'chantsListened': _chantsListened,
      'acharyaExchanges': _acharyaExchanges,
      'innerGuidanceExchanges': _innerGuidanceExchanges,
      'sadhanaCompletions': _sadhanaCompletions,
      'deepestAcharyaDialogue': _deepestAcharyaDialogue,
      'completedInnerGuidancePractices':
          _completedInnerGuidancePractices.toList()..sort(),
    },
    'history': _history.map((tx) => tx.toJson()).toList(),
    'streakV2': streak.toJson(),
    'sankalpaV2': sankalpa.toJson(),
    if (lastCheckInDate != null)
      'lastCheckInDate': lastCheckInDate!.toIso8601String(),
    'checkInStreak': checkInStreak,
    'completedChallenges': _completedChallenges.toList(),
    'processedPurchaseIds': _processedPurchaseIds.toList()..sort(),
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
    _processedPurchaseIds
      ..clear()
      ..addAll(
        (json['processedPurchaseIds'] as List? ?? []).whereType<String>(),
      )
      ..addAll(
        _history.map((tx) => tx.id).where((id) => id.startsWith('gpay_')),
      );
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
    _badgeDates.clear();
    _latestBadgeId = null;
    final savedBadges = json['practiceBadges'];
    if (savedBadges is Map) {
      for (final e in savedBadges.entries) {
        if (PracticeMilestone.byId.containsKey(e.key) &&
            e.value is String &&
            DateTime.tryParse(e.value) != null) {
          _saveBadgeDate(e.key as String, e.value as String);
        }
      }
    }
    _claimedBadges
      ..clear()
      ..addAll(
        json['claimedMilestones'] is List
            ? (json['claimedMilestones'] as List).whereType<String>().where(
                _badgeDates.containsKey,
              )
            : _badgeDates.keys,
      );
    if (_badgeDates.containsKey(json['latestBadgeId'])) {
      _latestBadgeId = json['latestBadgeId'] as String;
    }
    _reflectionCount = json['reflectionCount'] as int? ?? 0;
    final activity = json['practiceActivity'];
    if (activity is Map) {
      _chantsListened = (activity['chantsListened'] as num?)?.toInt() ?? 0;
      _acharyaExchanges = (activity['acharyaExchanges'] as num?)?.toInt() ?? 0;
      _innerGuidanceExchanges =
          (activity['innerGuidanceExchanges'] as num?)?.toInt() ?? 0;
      _sadhanaCompletions =
          (activity['sadhanaCompletions'] as num?)?.toInt() ?? 0;
      _deepestAcharyaDialogue =
          (activity['deepestAcharyaDialogue'] as num?)?.toInt() ?? 0;
      _completedInnerGuidancePractices
        ..clear()
        ..addAll(
          (activity['completedInnerGuidancePractices'] as List? ?? [])
              .whereType<String>(),
        );
    } else {
      _chantsListened = 0;
      _acharyaExchanges = 0;
      _innerGuidanceExchanges = 0;
      _sadhanaCompletions = 0;
      _deepestAcharyaDialogue = 0;
      _completedInnerGuidancePractices.clear();
    }
    _awardPracticeMilestones();
    _loadingWallet = false;
    _earnedSinceTaken = 0;
    notifyListeners();
  }
}

/// Alias for DipaOfferingService
typedef DipaOfferingService = DiptiCreditService;
