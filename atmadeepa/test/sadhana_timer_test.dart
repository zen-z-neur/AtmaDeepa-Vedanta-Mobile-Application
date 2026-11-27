import 'package:atmadeepa/services/sadhana_timer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('five-second preparation preserves the full sitting and rings only when ready', () {
    var now = DateTime(2026);
    var starts = 0;
    final timer = SadhanaTimer(minutes: 5, now: () => now)
      ..onPrepared = () => starts++;
    addTearDown(timer.dispose);
    timer.prepare();
    now = now.add(const Duration(milliseconds: 4999));
    timer.tick();
    expect(timer.preparationSeconds, 1);
    expect(timer.seconds, 300);
    expect(timer.running, isFalse);
    expect(starts, 0);
    now = now.add(const Duration(milliseconds: 1));
    timer.tick();
    timer.tick();
    expect(starts, 1);
    expect(timer.preparing, isFalse);
    expect(timer.running, isTrue);
    expect(timer.seconds, 300);
  });

  test(
    'cancelling, resetting or pausing preparation cannot emit a late bell',
    () {
      var now = DateTime(2026);
      var starts = 0;
      final timer = SadhanaTimer(minutes: 3, now: () => now)
        ..onPrepared = () => starts++;
      addTearDown(timer.dispose);
      for (final cancel in [timer.pause, timer.reset]) {
        timer.prepare();
        now = now.add(const Duration(seconds: 3));
        timer.tick();
        timer.select(10);
        expect(timer.selectedMinutes, 3);
        cancel();
        now = now.add(const Duration(minutes: 10));
        timer.tick();
        expect(starts, 0);
        expect(timer.running, isFalse);
        expect(timer.seconds, 180);
      }
      timer.prepare();
      expect(timer.preparationSeconds, 5);
    },
  );

  test(
    'deadline catches delayed ticks; pause preserves exact remaining time',
    () {
      var now = DateTime(2026);
      final timer = SadhanaTimer(minutes: 3, now: () => now);
      addTearDown(timer.dispose);
      timer.start();
      now = now.add(const Duration(seconds: 71, milliseconds: 250));
      timer.tick();
      expect(timer.seconds, 109);
      timer.pause();
      now = now.add(const Duration(hours: 1));
      timer.tick();
      expect(timer.seconds, 109);
      timer.start();
      now = now.add(const Duration(seconds: 8));
      timer.tick();
      expect(timer.seconds, 101);
    },
  );

  test(
    'finishes once, cannot change an active duration, reset cancels deadline',
    () {
      var now = DateTime(2026);
      var completions = 0;
      final timer = SadhanaTimer(minutes: 3, now: () => now)
        ..onFinished = () => completions++;
      addTearDown(timer.dispose);
      timer.start();
      timer.select(10);
      expect(timer.selectedMinutes, 3);
      now = now.add(const Duration(minutes: 4));
      timer.tick();
      timer.tick();
      expect(completions, 1);
      expect(timer.finished, isTrue);
      expect(timer.seconds, 0);
      timer.start();
      expect(timer.seconds, 180);
      timer.reset();
      now = now.add(const Duration(minutes: 9));
      timer.tick();
      expect(timer.seconds, 180);
      expect(timer.running, isFalse);
      expect(timer.finished, isFalse);
    },
  );
}
