import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'auth_service.dart';
import 'practice_milestone.dart';

enum SyncStatus { idle, syncing, synced, offline, error }

class SyncResult {
  const SyncResult({
    required this.success,
    required this.status,
    this.message,
    this.syncedAt,
    this.itemsSynced = 0,
  });
  final bool success;
  final SyncStatus status;
  final String? message;
  final DateTime? syncedAt;
  final int itemsSynced;
  factory SyncResult.success({required int count, required DateTime at}) =>
      SyncResult(
        success: true,
        status: SyncStatus.synced,
        message: 'Cloud confirmed $count synchronized items.',
        syncedAt: at,
        itemsSynced: count,
      );
  factory SyncResult.guest() => const SyncResult(
    success: true,
    status: SyncStatus.offline,
    message: 'Guest mode: data stays on this device.',
  );
  factory SyncResult.error(String message) =>
      SyncResult(success: false, status: SyncStatus.error, message: message);
}

/// Applies local changes relative to the last acknowledged state. A stale device
/// cannot resurrect a bookmark that another device deleted unless it re-adds it.
Set<String> mergeBookmarks(
  Set<String> remote,
  Set<String> baseline,
  Set<String> local,
) =>
    {...remote, ...local.difference(baseline)}
      ..removeAll(baseline.difference(local));

/// Key-order-independent equality for decoded JSON-like structures.
bool _deepEquals(Object? a, Object? b) {
  if (identical(a, b)) return true;
  if (a is Map && b is Map) {
    if (a.length != b.length) return false;
    for (final key in a.keys) {
      if (!b.containsKey(key) || !_deepEquals(a[key], b[key])) return false;
    }
    return true;
  }
  if (a is List && b is List) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!_deepEquals(a[i], b[i])) return false;
    }
    return true;
  }
  return a == b;
}

/// Recursively sanitizes JSON-like structures before writing to Cloud Firestore,
/// converting any nested List-within-List into an indexed Map (`{'0': ...}`) so
/// Firestore never rejects a document with `Nested arrays are not supported`.
dynamic _sanitizeForFirestore(dynamic value) {
  if (value is Map) {
    return <String, dynamic>{
      for (final entry in value.entries)
        entry.key.toString(): _sanitizeForFirestore(entry.value),
    };
  }
  if (value is List) {
    return value.map((item) {
      if (item is List) {
        return <String, dynamic>{
          for (var i = 0; i < item.length; i++)
            '$i': _sanitizeForFirestore(item[i]),
        };
      }
      return _sanitizeForFirestore(item);
    }).toList();
  }
  return value;
}

/// Merge note edits individually, including deletions, across devices.
Map<String, dynamic> mergePrivateSettings(
  Map<String, dynamic> remote,
  Map<String, dynamic> changes,
  bool firstSync,
) {
  final result = <String, dynamic>{...remote};
  for (final entry in changes.entries) {
    if (entry.key == '_walletBaseline') continue;
    if (entry.key == 'verseNotes') {
      final notes = Map<String, dynamic>.from(
        remote['verseNotes'] as Map? ?? {},
      );
      for (final edit in (entry.value as Map).entries) {
        if (edit.value == null) {
          notes.remove(edit.key);
        } else {
          notes[edit.key as String] = edit.value;
        }
      }
      if (notes.length > 500) {
        throw StateError('Note storage limit reached.');
      }
      result['verseNotes'] = notes;
    } else if (entry.key == 'userCalendarEvents') {
      final events = Map<String, dynamic>.from(
        remote['userCalendarEvents'] as Map? ?? {},
      );
      if (entry.value is Map) {
        for (final edit in (entry.value as Map).entries) {
          final eventId = edit.key.toString();
          if (edit.value == null) {
            events.remove(eventId);
          } else if (edit.value is Map) {
            events[eventId] = Map<String, dynamic>.from(edit.value as Map);
          }
        }
      }
      if (events.length > 200) {
        throw StateError('Calendar event storage limit reached.');
      }
      result['userCalendarEvents'] = events;
    } else if (entry.key == 'sadhanaLog') {
      final mergedLog = Map<String, dynamic>.from(
        remote['sadhanaLog'] as Map? ?? {},
      );
      if (entry.value is Map) {
        for (final item in (entry.value as Map).entries) {
          final id = item.key.toString();
          if (item.value is! Map) continue;
          final localEntry = item.value as Map;
          final remoteEntry = mergedLog[id] is Map ? mergedLog[id] as Map : {};
          final localCount = (localEntry['count'] as num?)?.toInt() ?? 0;
          final remoteCount = (remoteEntry['count'] as num?)?.toInt() ?? 0;
          final localDay = localEntry['lastDay'] as String? ?? '';
          final remoteDay = remoteEntry['lastDay'] as String? ?? '';
          mergedLog[id] = {
            'count': localCount > remoteCount ? localCount : remoteCount,
            'lastDay': localDay.compareTo(remoteDay) >= 0
                ? localDay
                : remoteDay,
          };
        }
      }
      result['sadhanaLog'] = mergedLog;
    } else if (entry.key == 'chatHistory') {
      final items = <String, dynamic>{};
      for (final record in [
        ...(remote['chatHistory'] as List? ?? []),
        ...(entry.value as List),
      ]) {
        if (record is Map && record['id'] is String) {
          items[record['id'] as String] = record;
        }
      }
      final records = items.values.toList()
        ..sort(
          (a, b) => (b['timestamp']?.toString() ?? '').compareTo(
            a['timestamp']?.toString() ?? '',
          ),
        );
      result['chatHistory'] = records.take(100).toList();
    } else if (entry.key == 'preferences') {
      if (firstSync && remote['preferences'] is Map) {
        continue;
      }
      if (entry.value is Map) {
        final mergedPrefs = Map<String, dynamic>.from(
          remote['preferences'] as Map? ?? {},
        );
        for (final pref in (entry.value as Map).entries) {
          final prefKey = pref.key.toString();
          if (prefKey == 'positionTimestamps' && pref.value is Map) {
            final mergedTs = Map<String, dynamic>.from(
              mergedPrefs['positionTimestamps'] as Map? ?? {},
            );
            for (final ts in (pref.value as Map).entries) {
              final k = ts.key.toString();
              final localVal = (ts.value as num?)?.toInt() ?? 0;
              final remoteVal = (mergedTs[k] as num?)?.toInt() ?? 0;
              if (localVal >= remoteVal) {
                mergedTs[k] = localVal;
              }
            }
            mergedPrefs['positionTimestamps'] = mergedTs;
          } else {
            mergedPrefs[prefKey] = pref.value;
          }
        }
        result['preferences'] = mergedPrefs;
      }
    } else if (!firstSync || !remote.containsKey(entry.key)) {
      if (entry.key == 'dipa' &&
          remote.containsKey('dipa') &&
          changes['_walletBaseline'] == null) {
        continue;
      }
      if (entry.key == 'dipa' &&
          remote.containsKey('dipa') &&
          !_deepEquals(remote['dipa'], changes['_walletBaseline'])) {
        throw StateError(
          'Wallet changed on another device. Sync conflict; local data retained.',
        );
      }
      result[entry.key] = entry.value;
    }
  }
  return result;
}

abstract interface class PrivateDataStore {
  Future<Map<String, dynamic>> merge(
    String uid,
    Set<String> baseline,
    Set<String> local,
    Map<String, String> positions,
    Map<String, dynamic> settings, {
    bool firstSync = false,
  });
}

class FirestorePrivateDataStore implements PrivateDataStore {
  FirestorePrivateDataStore([this._firestore, this._auth]);
  final FirebaseFirestore? _firestore;
  final FirebaseAuth? _auth;

  @override
  Future<Map<String, dynamic>> merge(
    String uid,
    Set<String> baseline,
    Set<String> local,
    Map<String, String> positions,
    Map<String, dynamic> settings, {
    bool firstSync = false,
  }) async {
    final db = _firestore ?? FirebaseFirestore.instance;
    if ((_auth ?? FirebaseAuth.instance).currentUser?.uid != uid) {
      throw StateError('Authentication changed. Sign in again.');
    }
    final ref = db
        .collection('users')
        .doc(uid)
        .collection('userData')
        .doc('sync');

    // On first sync from a fresh install, check if the cloud wallet in
    // userData/sync is missing or looks reset to default (48 Dipas, no badges,
    // no history) while immutable receipts exist in milestones/dipaTransactions.
    Map<String, dynamic>? recoveredDipa;
    if (firstSync) {
      try {
        final preSnap = await ref.get();
        final preDipa =
            (preSnap.data()?['settings'] as Map?)?['dipa'] as Map?;
        final preBal = (preDipa?['balance'] as num?)?.toInt();
        final preBadges = preDipa?['practiceBadges'] as Map?;
        final preHistory = preDipa?['history'] as List?;
        final looksWiped =
            preDipa == null ||
            ((preBal == null || preBal == 48) &&
                (preBadges == null || preBadges.isEmpty) &&
                (preHistory == null || preHistory.isEmpty));
        if (looksWiped) {
          final txPage = await db
              .collection('users')
              .doc(uid)
              .collection('dipaTransactions')
              .orderBy('timestamp', descending: true)
              .limit(50)
              .get();
          final milestonePage = await db
              .collection('users')
              .doc(uid)
              .collection('milestones')
              .get();
          if (txPage.docs.isNotEmpty || milestonePage.docs.isNotEmpty) {
            final recoveredHistory = txPage.docs
                .map((d) => Map<String, dynamic>.from(d.data()))
                .toList();
            final recoveredBal = recoveredHistory.isNotEmpty
                ? (recoveredHistory.first['balanceAfter'] as num?)?.toInt()
                : null;
            final recoveredBadges = <String, String>{};
            for (final m in milestonePage.docs) {
              final data = m.data();
              final id = data['badgeId'] as String? ?? m.id;
              final day = data['earnedDay'] as String?;
              if (day != null && day.isNotEmpty) {
                recoveredBadges[id] = day;
              }
            }
            final txIds = recoveredHistory
                .map((t) => t['id'])
                .whereType<String>()
                .toSet();
            final claimed = recoveredBadges.keys
                .where((id) => txIds.contains('milestone_$id') || preDipa == null)
                .toList()
              ..sort();
            final purchasedIds = recoveredHistory
                .map((t) => t['id'])
                .whereType<String>()
                .where((id) => id.startsWith('gpay_'))
                .toList()
              ..sort();
            recoveredDipa = <String, dynamic>{
              if (preDipa != null) ...Map<String, dynamic>.from(preDipa),
              'balance': ?recoveredBal,
              if (recoveredBadges.isNotEmpty) 'practiceBadges': recoveredBadges,
              if (claimed.isNotEmpty) 'claimedMilestones': claimed,
              if (recoveredHistory.isNotEmpty) 'history': recoveredHistory,
              if (purchasedIds.isNotEmpty) 'processedPurchaseIds': purchasedIds,
            };
          }
        }
      } catch (e) {
        debugPrint('CloudSyncService receipt recovery check: $e');
      }
    }

    return db.runTransaction((tx) async {
      final snapshot = await tx.get(ref);
      final remote = snapshot.data() ?? <String, dynamic>{};
      if (recoveredDipa != null) {
        final existingSettings = Map<String, dynamic>.from(
          remote['settings'] as Map? ?? {},
        );
        final existingDipa = existingSettings['dipa'] as Map?;
        final existingBadges = existingDipa?['practiceBadges'] as Map?;
        final existingHistory = existingDipa?['history'] as List?;
        if (existingDipa == null ||
            ((existingBadges == null || existingBadges.isEmpty) &&
                (existingHistory == null || existingHistory.isEmpty))) {
          existingSettings['dipa'] = recoveredDipa;
          remote['settings'] = existingSettings;
        }
      }
      if ((remote['settings'] as Map? ?? {})['dipa'] == null) {
        final legacy = await tx.get(db.collection('users').doc(uid));
        final data = legacy.data();
        final wallet = data?['dipaData'];
        if (wallet is Map) {
          remote['settings'] = {
            ...Map<String, dynamic>.from(remote['settings'] as Map? ?? {}),
            'dipa': Map<String, dynamic>.from(wallet),
          };
        } else if (data?['dipaBalance'] is int) {
          remote['settings'] = {
            ...Map<String, dynamic>.from(remote['settings'] as Map? ?? {}),
            'dipa': {'balance': data!['dipaBalance']},
          };
        }
      }
      final bookmarks = mergeBookmarks(
        Set<String>.from(remote['bookmarks'] as List? ?? []),
        baseline,
        local,
      );
      if (bookmarks.length > 5000 || positions.length > 500) {
        throw StateError('Private data exceeds the sync limits.');
      }
      final payload = <String, dynamic>{
        'schemaVersion': 1,
        'userId': uid,
        'bookmarks': bookmarks.toList()..sort(),
        'positions': {
          ...Map<String, dynamic>.from(remote['positions'] as Map? ?? {}),
          ...positions,
        },
        'settings': _sanitizeForFirestore(
          mergePrivateSettings(
            Map<String, dynamic>.from(remote['settings'] as Map? ?? {}),
            settings,
            firstSync,
          ),
        ),
        'revision': (remote['revision'] as int? ?? 0) + 1,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      final wallet = (payload['settings'] as Map)['dipa'];
      final milestoneWrites =
          <({
            DocumentReference<Map<String, dynamic>> ref,
            Map<String, dynamic> data,
          })>[];
      final txWrites =
          <({
            DocumentReference<Map<String, dynamic>> ref,
            Map<String, dynamic> data,
          })>[];
      if (wallet is Map) {
        final previousWallet =
            (snapshot.data()?['settings'] as Map?)?['dipa'] as Map?;
        final previousBadges = previousWallet?['practiceBadges'] as Map? ?? {};
        final badges = wallet['practiceBadges'] as Map? ?? {};
        for (final earned in badges.entries) {
          final badge = PracticeMilestone.byId[earned.key];
          if (badge == null || previousBadges.containsKey(earned.key)) continue;
          milestoneWrites.add((
            ref: ref.parent.parent!.collection('milestones').doc(badge.id),
            data: {
              'badgeId': badge.id,
              'earnedDay': earned.value,
              'path': badge.path.name,
              'target': badge.target,
              'reward': badge.reward,
            },
          ));
        }
        final previous =
            ((snapshot.data()?['settings'] as Map?)?['dipa']
                    as Map?)?['history']
                as List? ??
            [];
        final known = previous
            .whereType<Map>()
            .map((item) => item['id'])
            .toSet();
        final seenTxIds = <String>{};
        for (final entry
            in (wallet['history'] as List? ?? []).whereType<Map>()) {
          final id = entry['id'];
          if (id is String &&
              RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(id) &&
              !known.contains(id) &&
              seenTxIds.add(id)) {
            txWrites.add((
              ref: db
                  .collection('users')
                  .doc(uid)
                  .collection('dipaTransactions')
                  .doc(id),
              data: Map<String, dynamic>.from(entry),
            ));
          }
        }
      }
      // Firestore transactions require all reads before any writes; check
      // existing immutable receipt docs first so we never issue an update.
      final existingMilestones = await Future.wait(
        milestoneWrites.map((item) => tx.get(item.ref)),
      );
      final existingTxs = await Future.wait(
        txWrites.map((item) => tx.get(item.ref)),
      );
      for (var i = 0; i < milestoneWrites.length; i++) {
        if (!existingMilestones[i].exists) {
          tx.set(milestoneWrites[i].ref, milestoneWrites[i].data);
        }
      }
      for (var i = 0; i < txWrites.length; i++) {
        if (!existingTxs[i].exists) {
          tx.set(txWrites[i].ref, txWrites[i].data);
        }
      }
      tx.set(ref, payload);
      return payload;
    });
  }
}

class CloudSyncService extends ChangeNotifier {
  CloudSyncService({this.prefs, this.store});
  final SharedPreferencesAsync? prefs;
  final PrivateDataStore? store;
  final Map<String, Set<String>> _baselines = {};
  final Map<String, Map<String, String>> _positionBaselines = {};
  final Map<String, Map<String, dynamic>> _settingBaselines = {};
  final Set<String> _confirmedOwners = {};
  final Map<String, String> _memory = {};
  Future<void> _queue = Future.value();
  int _generation = 0;
  SyncStatus _status = SyncStatus.idle;
  DateTime? _lastSyncedAt;
  String? _lastMessage;
  SyncStatus get status => _status;
  DateTime? get lastSyncedAt => _lastSyncedAt;
  String? get lastMessage => _lastMessage;
  bool get isSyncing => _status == SyncStatus.syncing;
  bool hasConfirmedOwner(String uid) => _confirmedOwners.contains(uid);
  Future<void> init() async {}
  Future<SyncResult> syncUserData({
    required AuthService auth,
    required Set<String> savedIds,
    required Map<String, String> positions,
    required Map<String, dynamic> settingsSnapshot,
    ({
      Set<String> savedIds,
      Map<String, String> positions,
      Map<String, dynamic> settingsSnapshot,
    })
    Function()?
    captureLatest,
    void Function(Set<String>)? onMergeCloudBookmarks,
    void Function(Map<String, String>)? onMergeCloudPositions,
    void Function(Map<String, dynamic>)? onMergeCloudSettings,
  }) {
    final completer = Completer<SyncResult>();
    final requestedUid = auth.currentUser?.id;
    final requestedGeneration = _generation;
    _queue = _queue
        .then((_) async {
          if (requestedGeneration != _generation ||
              requestedUid != auth.currentUser?.id) {
            completer.complete(
              SyncResult.error('Account changed before synchronization.'),
            );
            return;
          }
          final latest = captureLatest?.call();
          completer.complete(
            await _sync(
              auth,
              latest?.savedIds ?? savedIds,
              latest?.positions ?? positions,
              latest?.settingsSnapshot ?? settingsSnapshot,
              onMergeCloudBookmarks,
              onMergeCloudPositions,
              onMergeCloudSettings,
            ),
          );
        })
        .catchError((Object error) {
          if (!completer.isCompleted) {
            completer.complete(
              SyncResult.error('Sync failed. Please try again.'),
            );
          }
        });
    return completer.future;
  }

  Future<SyncResult> _sync(
    AuthService auth,
    Set<String> savedIds,
    Map<String, String> positions,
    Map<String, dynamic> settings,
    void Function(Set<String>)? merge,
    void Function(Map<String, String>)? mergePositions,
    void Function(Map<String, dynamic>)? mergeSettings,
  ) async {
    if (!auth.isAuthenticated) {
      _status = SyncStatus.offline;
      _lastMessage = 'Guest mode: stored locally.';
      notifyListeners();
      return SyncResult.guest();
    }
    final uid = auth.currentUser!.id, generation = _generation;
    final local = Set<String>.from(savedIds);
    final key = 'atmadipa_sync_baseline_v2_$uid';
    _status = SyncStatus.syncing;
    _lastMessage = 'Synchronizing…';
    notifyListeners();
    try {
      final activeStore =
          store ??
          (Firebase.apps.isNotEmpty ? FirestorePrivateDataStore() : null);
      if (activeStore == null) {
        throw StateError('Cloud synchronization is unavailable.');
      }
      if (!_baselines.containsKey(uid)) {
        String? raw;
        if (prefs != null) {
          try {
            raw = await prefs!.getString(key);
          } catch (e) {
            debugPrint('CloudSyncService baseline read fallback: $e');
            raw = _memory[key];
          }
        } else {
          raw = _memory[key];
        }
        final decoded = raw == null ? <String, dynamic>{} : jsonDecode(raw);
        final state = decoded is List ? {'bookmarks': decoded} : decoded as Map;
        _baselines[uid] = Set<String>.from(state['bookmarks'] as List? ?? []);
        _positionBaselines[uid] = Map<String, String>.from(
          state['positions'] as Map? ?? {},
        );
        _settingBaselines[uid] = Map<String, dynamic>.from(
          state['settings'] as Map? ?? {},
        )..remove('verseNotes');
        if (raw != null) _confirmedOwners.add(uid);
      }
      final dirtyPositions = Map<String, String>.fromEntries(
        positions.entries.where(
          (entry) => _positionBaselines[uid]![entry.key] != entry.value,
        ),
      );
      final dirtySettings = Map<String, dynamic>.fromEntries(
        settings.entries.where(
          (entry) =>
              !_deepEquals(_settingBaselines[uid]![entry.key], entry.value),
        ),
      );
      final localNotes = Map<String, dynamic>.from(
        settings['verseNotes'] as Map? ?? {},
      );
      final baselineNotes = Map<String, dynamic>.from(
        _settingBaselines[uid]!['verseNotes'] as Map? ?? {},
      );
      if (settings.containsKey('verseNotes') ||
          _settingBaselines[uid]!.containsKey('verseNotes')) {
        final noteEdits = <String, dynamic>{
          for (final id in {...localNotes.keys, ...baselineNotes.keys})
            if (localNotes[id] != baselineNotes[id]) id: localNotes[id],
        };
        if (noteEdits.isNotEmpty) {
          dirtySettings['verseNotes'] = noteEdits;
        } else {
          dirtySettings.remove('verseNotes');
        }
      }
      final localEvents = Map<String, dynamic>.from(
        settings['userCalendarEvents'] as Map? ?? {},
      );
      final baselineEvents = Map<String, dynamic>.from(
        _settingBaselines[uid]!['userCalendarEvents'] as Map? ?? {},
      );
      if (settings.containsKey('userCalendarEvents') ||
          _settingBaselines[uid]!.containsKey('userCalendarEvents')) {
        final eventEdits = <String, dynamic>{
          for (final id in {...localEvents.keys, ...baselineEvents.keys})
            if (!_deepEquals(localEvents[id], baselineEvents[id]))
              id: localEvents[id],
        };
        if (eventEdits.isNotEmpty) {
          dirtySettings['userCalendarEvents'] = eventEdits;
        } else {
          dirtySettings.remove('userCalendarEvents');
        }
      }
      if (dirtySettings.containsKey('dipa')) {
        dirtySettings['_walletBaseline'] = _settingBaselines[uid]!['dipa'];
      }
      final payload = await activeStore.merge(
        uid,
        _baselines[uid]!,
        local,
        dirtyPositions,
        dirtySettings,
        firstSync: !_confirmedOwners.contains(uid),
      );
      if (generation != _generation || auth.currentUser?.id != uid) {
        return SyncResult.error('Account changed during synchronization.');
      }
      final merged = Set<String>.from(payload['bookmarks'] as List);
      // Save the acknowledged baseline, including deletions, only after server
      // confirmation. Failed network/auth writes never count as cloud success.
      _baselines[uid] = merged;
      _positionBaselines[uid] = Map<String, String>.from(
        payload['positions'] as Map,
      );
      _settingBaselines[uid] = Map<String, dynamic>.from(
        payload['settings'] as Map,
      );
      _confirmedOwners.add(uid);
      final persistedSettings = Map<String, dynamic>.from(
        _settingBaselines[uid]!,
      )..remove('verseNotes');
      final raw = jsonEncode({
        'bookmarks': merged.toList(),
        'positions': _positionBaselines[uid],
        'settings': persistedSettings,
      });
      _memory[key] = raw;
      if (prefs != null) {
        try {
          await prefs!.setString(key, raw);
        } catch (e) {
          debugPrint('CloudSyncService baseline write fallback: $e');
        }
      }
      if (generation != _generation || auth.currentUser?.id != uid) {
        return SyncResult.error('Account changed during synchronization.');
      }
      merge?.call(merged);
      mergePositions?.call(
        Map<String, String>.from(payload['positions'] as Map),
      );
      mergeSettings?.call(
        Map<String, dynamic>.from(payload['settings'] as Map),
      );
      _lastSyncedAt = DateTime.now();
      _status = SyncStatus.synced;
      final count = merged.length + (payload['positions'] as Map).length;
      _lastMessage = 'Cloud confirmed $count synchronized items.';
      notifyListeners();
      return SyncResult.success(count: count, at: _lastSyncedAt!);
    } catch (e) {
      debugPrint('CloudSyncService._sync error: $e');
      if (generation == _generation) {
        final isOffline =
            e is SocketException ||
            e is TimeoutException ||
            e.toString().contains('network-request-failed') ||
            (e is FirebaseException &&
                (e.code == 'unavailable' || e.code == 'deadline-exceeded'));
        _status = isOffline ? SyncStatus.offline : SyncStatus.error;
        final errorDetail = isOffline
            ? 'Offline: your data is safely preserved on this device.'
            : e is StateError
            ? e.message
            : e is FirebaseException
            ? 'Cloud sync failed (${e.code}). Your local data is retained; try again when connected.'
            : 'Cloud sync failed. Your local data is retained; try again when connected.';
        _lastMessage = errorDetail;
        notifyListeners();
        return SyncResult.error(errorDetail);
      }
      return SyncResult.error(
        'Cloud sync failed. Your local data is retained; try again when connected.',
      );
    }
  }

  Future<List<Map<String, dynamic>>> loadDipaTransactions(String uid) async {
    if (Firebase.apps.isEmpty) {
      return [];
    }
    if (FirebaseAuth.instance.currentUser?.uid != uid) {
      throw StateError('Sign in required.');
    }
    final page = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('dipaTransactions')
        .orderBy('timestamp', descending: true)
        .limit(200)
        .get(const GetOptions(source: Source.server));
    if (FirebaseAuth.instance.currentUser?.uid != uid) {
      throw StateError('Account changed.');
    }
    return page.docs.map((doc) => doc.data()).toList();
  }

  void reset() {
    _generation++;
    _baselines.clear();
    _positionBaselines.clear();
    _settingBaselines.clear();
    _confirmedOwners.clear();
    _status = SyncStatus.idle;
    _lastSyncedAt = null;
    _lastMessage = null;
    notifyListeners();
  }
}
