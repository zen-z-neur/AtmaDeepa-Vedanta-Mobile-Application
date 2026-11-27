import 'dart:async';

import 'package:flutter/foundation.dart';

/// Foreground meditation clock. Deadline based, so delayed callbacks do not
/// lengthen a sitting. Backgrounding explicitly pauses instead of losing time.
class SadhanaTimer extends ChangeNotifier {
  SadhanaTimer({required int minutes, DateTime Function()? now})
    : _now = now ?? DateTime.now,
      selectedMinutes = minutes,
      remaining = Duration(minutes: minutes);

  final DateTime Function() _now;
  int selectedMinutes;
  Duration remaining;
  DateTime? _deadline;
  DateTime? _preparationDeadline;
  int preparationSeconds = 5;
  Timer? _ticker;
  bool finished = false;
  VoidCallback? onFinished;
  VoidCallback? onPrepared;
  bool get preparing => _preparationDeadline != null;
  bool get running => _deadline != null;
  int get seconds => (remaining.inMilliseconds / 1000).ceil();
  double get progress =>
      (1 - remaining.inMilliseconds / (selectedMinutes * 60000)).clamp(0, 1);

  void select(int minutes) {
    if (running || preparing || minutes <= 0) return;
    selectedMinutes = minutes;
    reset();
  }

  void start() {
    if (running || preparing) return;
    if (finished) reset();
    _deadline = _now().add(remaining);
    _ticker = Timer.periodic(const Duration(milliseconds: 250), (_) => tick());
    notifyListeners();
  }

  /// The settling interval is separate from the chosen meditation duration.
  /// Cancellation discards it; a later start gives the seeker a fresh five seconds.
  void prepare() {
    if (running || preparing) return;
    if (finished) reset();
    preparationSeconds = 5;
    _preparationDeadline = _now().add(const Duration(seconds: 5));
    _ticker = Timer.periodic(const Duration(milliseconds: 100), (_) => tick());
    notifyListeners();
  }

  @visibleForTesting
  void tick() {
    if (_preparationDeadline != null) {
      final left = _preparationDeadline!.difference(_now());
      preparationSeconds = (left.inMilliseconds / 1000).ceil().clamp(0, 5);
      if (preparationSeconds == 0) {
        _ticker?.cancel();
        _preparationDeadline = null;
        // Start from this foreground callback, not a stale deadline. A stalled
        // frame must not consume meditation time before the opening bell.
        start();
        onPrepared?.call();
      } else {
        notifyListeners();
      }
      return;
    }
    if (_deadline == null) return;
    final left = _deadline!.difference(_now());
    remaining = left.isNegative ? Duration.zero : left;
    if (remaining == Duration.zero) {
      _ticker?.cancel();
      _deadline = null;
      finished = true;
      onFinished?.call();
    }
    notifyListeners();
  }

  void pause() {
    if (preparing) {
      _ticker?.cancel();
      _preparationDeadline = null;
      preparationSeconds = 5;
      notifyListeners();
      return;
    }
    if (!running) return;
    tick();
    _ticker?.cancel();
    _deadline = null;
    notifyListeners();
  }

  void reset() {
    _ticker?.cancel();
    _deadline = null;
    _preparationDeadline = null;
    preparationSeconds = 5;
    finished = false;
    remaining = Duration(minutes: selectedMinutes);
    notifyListeners();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }
}
