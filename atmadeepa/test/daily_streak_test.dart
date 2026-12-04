import 'package:atmadeepa/services/dipti_credit_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'first week increases by one, awards twenty, then resets daily ramp',
    () {
      var day = DateTime(2026, 1, 28, 23, 59);
      final wallet = DiptiCreditService(initialBalance: 0, clock: () => day);
      addTearDown(wallet.dispose);
      for (var i = 0; i < 8; i++) {
        final reward = wallet.claimDailyGift();
        expect(reward, [4, 5, 6, 7, 8, 9, 10, 2][i]);
        expect(wallet.claimDailyGift(), 0);
        day = DateTime(day.year, day.month, day.day + 1, 23, 59);
      }
      expect(wallet.balance, 51);
      expect(wallet.claimMilestone('streak_7'), 20);
      expect(wallet.balance, 71);
      expect(wallet.streak.count, 8);
      expect(wallet.streak.milestones.single.days, 7);
      expect(wallet.streak.nextReward, 3);
    },
  );

  test('monthly award and every weekly award persist without replay', () {
    var day = DateTime(2026, 2, 1);
    final wallet = DiptiCreditService(initialBalance: 0, clock: () => day);
    addTearDown(wallet.dispose);
    for (var i = 0; i < 30; i++) {
      wallet.claimDailyGift();
      if (i < 29) day = DateTime(day.year, day.month, day.day + 1);
    }
    expect(wallet.streak.count, 30);
    expect(wallet.streak.milestones.length, 5);
    expect(wallet.streak.milestones.first.reward, 60);
    final restored = DiptiCreditService(clock: () => day)
      ..loadFromJson(wallet.toJson());
    addTearDown(restored.dispose);
    expect(restored.claimDailyGift(), 0);
    expect(restored.balance, wallet.balance);
    expect(restored.claimedDates.length, 30);
    day = DateTime(day.year, day.month, day.day + 2);
    expect(restored.streak.count, 0);
    expect(restored.claimDailyGift(), 2);
    expect(restored.streak.count, 1);
    expect(restored.streak.best, 30);
    expect(restored.streak.milestones.length, 5);
  });

  test(
    'calendar day boundaries, leap day, and backward clock do not double pay',
    () {
      var day = DateTime(2028, 2, 28, 23, 59);
      final wallet = DiptiCreditService(initialBalance: 0, clock: () => day);
      addTearDown(wallet.dispose);
      expect(wallet.claimDailyGift(), 4);
      day = DateTime(2028, 2, 29, 0, 1);
      expect(wallet.claimDailyGift(), 5);
      day = DateTime(2028, 2, 28, 12);
      expect(wallet.claimDailyGift(), 0);
      day = DateTime(2028, 3, 1);
      expect(wallet.claimDailyGift(), 6);
      expect(wallet.streak.count, 3);
    },
  );

  test(
    'legacy dates migrate without retrospective rewards or losing balance',
    () {
      final wallet = DiptiCreditService(clock: () => DateTime(2026, 11, 3));
      addTearDown(wallet.dispose);
      wallet.loadFromJson({
        'balance': 541,
        'lastCheckInDate': '2026-11-03T08:00:00',
        'claimedDates': ['2026-11-01', '2026-11-02'],
        'checkInStreak': 3,
      });
      expect(wallet.streak.count, 3);
      expect(wallet.claimDailyGift(), 0);
      expect(wallet.balance, 541);
      expect(wallet.streak.milestones, isEmpty);
      wallet.loadFromJson({'balance': 0});
      expect(wallet.claimedDates, isEmpty);
      expect(wallet.streak.count, 0);
      expect(wallet.streak.best, 0);
      expect(wallet.streak.nextReward, 4);
    },
  );

  test('streak grows from showing up and never depends on claiming Dipa', () {
    var day = DateTime(2026, 3, 1);
    final wallet = DiptiCreditService(initialBalance: 0, clock: () => day);
    addTearDown(wallet.dispose);
    for (var i = 0; i < 7; i++) {
      expect(wallet.recordStreakPresence(), isTrue);
      expect(wallet.recordStreakPresence(), isFalse);
      day = DateTime(2026, 3, 2 + i);
    }
    day = DateTime(2026, 3, 7);
    expect(wallet.streak.count, 7);
    expect(wallet.balance, 0);
    expect(wallet.canClaimDailyCheckIn, isTrue);
    expect(wallet.claimDailyCheckIn(), 10);
    expect(wallet.balance, 10);
    expect(wallet.claimMilestone('streak_7'), 20);
    expect(wallet.balance, 30);
    expect(wallet.claimDailyCheckIn(), 0);
    expect(wallet.canClaimDailyCheckIn, isFalse);
    final restored = DiptiCreditService(clock: () => day)
      ..loadFromJson(wallet.toJson());
    addTearDown(restored.dispose);
    expect(restored.streak.claimedToday, isTrue);
    expect(restored.streak.count, 7);
  });

  test('overlapping weekly and monthly milestones both pay on day 210', () {
    var day = DateTime(2026, 1, 1);
    final wallet = DiptiCreditService(initialBalance: 0, clock: () => day);
    addTearDown(wallet.dispose);
    for (var i = 0; i < 210; i++) {
      wallet.claimDailyGift();
      if (i < 209) day = DateTime(day.year, day.month, day.day + 1);
    }
    expect(
      wallet.streak.milestones
          .where((award) => award.days == 210)
          .map((award) => award.reward),
      containsAll([20, 60]),
    );
    expect(wallet.streak.milestones.length, 37);
    expect(wallet.history.take(3).map((tx) => tx.amount), [60, 20, 8]);
  });
}
