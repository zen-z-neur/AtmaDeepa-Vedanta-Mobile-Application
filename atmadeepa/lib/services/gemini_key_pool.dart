import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import 'atma_ai_config.dart';

/// Manages a round-robin pool of Gemini API keys with intelligent
/// rate-limit (HTTP 429) & server-spike (HTTP 503) detection, automated
/// cooldown tracking, and seamless failover to healthy keys.
class GeminiKeyPool {
  GeminiKeyPool({List<String>? initialKeys}) {
    if (initialKeys != null && initialKeys.isNotEmpty) {
      _keys = List<String>.from(initialKeys);
    } else {
      _keys = List<String>.from(AtmaAiConfig.managedKeyPool);
    }
  }

  static final GeminiKeyPool instance = GeminiKeyPool();

  List<String> _keys = [];
  int _currentIndex = 0;
  final Map<String, DateTime> _cooldowns = {};
  final Map<String, int> _requests = {};
  final Map<String, int> _rateLimits = {};
  final Map<String, int> _successes = {};

  /// Asynchronously fetches active keys from Firestore config (system_config/ai_keys)
  /// so that no API keys are hardcoded in source code or exposed on GitHub.
  Future<void> syncFromFirestore([FirebaseFirestore? firestore]) async {
    try {
      final db = firestore ?? FirebaseFirestore.instance;
      final doc = await db
          .collection('system_config')
          .doc('ai_keys')
          .get()
          .timeout(const Duration(seconds: 4));
      if (doc.exists) {
        final data = doc.data();
        final rawKeys = data?['keys'] as List?;
        if (rawKeys != null && rawKeys.isNotEmpty) {
          final loadedKeys = rawKeys
              .map((k) => k.toString().trim())
              .where((k) => k.isNotEmpty)
              .toList();
          if (loadedKeys.isNotEmpty) {
            setKeys(loadedKeys);
            debugPrint(
              '[GeminiKeyPool] Synchronized ${loadedKeys.length} managed keys from Cloud Firestore.',
            );
          }
        }
      }
    } catch (e) {
      debugPrint('[GeminiKeyPool] Firestore key sync notice: $e');
    }
  }

  /// Total number of keys registered in the pool.
  int get keyCount => _keys.length;

  /// Whether any managed keys are configured.
  bool get hasKeys => _keys.isNotEmpty;

  /// Update or replace the key pool at runtime.
  void setKeys(List<String> newKeys) {
    _keys = newKeys.map((k) => k.trim()).where((k) => k.isNotEmpty).toList();
    _currentIndex = 0;
    _cooldowns.clear();
  }

  /// Adds a key to the pool if not already present.
  void addKey(String key) {
    final clean = key.trim();
    if (clean.isNotEmpty && !_keys.contains(clean)) {
      _keys.add(clean);
    }
  }

  /// Returns the next available key that is not currently in a cooldown window.
  /// If all keys are in cooldown, returns the one whose cooldown expires soonest.
  String? getNextKey() {
    if (_keys.isEmpty) return null;

    final now = DateTime.now();

    // 1. Try to find the next active key without cooldown
    for (var i = 0; i < _keys.length; i++) {
      final index = (_currentIndex + i) % _keys.length;
      final candidate = _keys[index];
      final coolUntil = _cooldowns[candidate];

      if (coolUntil == null || now.isAfter(coolUntil)) {
        _currentIndex = (index + 1) % _keys.length;
        _requests[candidate] = (_requests[candidate] ?? 0) + 1;
        return candidate;
      }
    }

    // 2. All keys are in cooldown: pick the one closest to expiry
    String? earliestKey;
    DateTime? earliestTime;
    for (final key in _keys) {
      final cool = _cooldowns[key];
      if (cool != null &&
          (earliestTime == null || cool.isBefore(earliestTime))) {
        earliestTime = cool;
        earliestKey = key;
      }
    }

    if (earliestKey != null) {
      _requests[earliestKey] = (_requests[earliestKey] ?? 0) + 1;
      return earliestKey;
    }

    return _keys[_currentIndex % _keys.length];
  }

  /// Marks a key as rate-limited (HTTP 429) or high-demand (HTTP 503)
  /// and puts it on cooldown for [duration] (defaults to 60 seconds).
  void markRateLimited(
    String key, [
    Duration duration = const Duration(seconds: 60),
  ]) {
    final clean = key.trim();
    if (clean.isEmpty) return;

    _cooldowns[clean] = DateTime.now().add(duration);
    _rateLimits[clean] = (_rateLimits[clean] ?? 0) + 1;
  }

  /// Marks a key request as successful, clearing any expired cooldown records.
  void markSuccess(String key) {
    final clean = key.trim();
    if (clean.isEmpty) return;

    _cooldowns.remove(clean);
    _successes[clean] = (_successes[clean] ?? 0) + 1;
  }

  /// Checks if a specific key is currently in cooldown.
  bool isInCooldown(String key) {
    final coolUntil = _cooldowns[key.trim()];
    if (coolUntil == null) return false;
    return DateTime.now().isBefore(coolUntil);
  }

  /// Returns remaining cooldown seconds for a key, or 0 if active.
  int cooldownRemainingSeconds(String key) {
    final coolUntil = _cooldowns[key.trim()];
    if (coolUntil == null) return 0;
    final diff = coolUntil.difference(DateTime.now()).inSeconds;
    return diff > 0 ? diff : 0;
  }

  /// Resets all active cooldowns.
  void resetCooldowns() {
    _cooldowns.clear();
  }
}
