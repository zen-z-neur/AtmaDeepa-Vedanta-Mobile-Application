import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../services/auth_service.dart';
import '../services/connectivity_service.dart';
import 'sangha_models.dart';
import 'sangha_repository.dart';

class _OutboxEntry {
  _OutboxEntry({
    required this.chatKey,
    required this.targetId,
    required this.isRoom,
    required this.message,
    this.onSuccess,
  });
  final String chatKey;
  final String targetId;
  final bool isRoom;
  SanghaChatMessage message;
  final VoidCallback? onSuccess;
  int attempt = 0;
}

class SanghaService extends ChangeNotifier {
  SanghaService(this.auth, this.repository, {this.connectivity}) {
    auth.addListener(_identityChanged);
  }
  final AuthService auth;
  final SanghaRepository repository;
  final ConnectivityService? connectivity;
  final _outbox = <String, List<_OutboxEntry>>{};
  final _joinFutures = <String, Future<void>>{};

  static String circleChatKey(String circleId) => 'circle:$circleId';
  static String roomChatKey(String roomId) => 'room:$roomId';
  StreamSubscription<List<SanghaPrivateRoom>>? _roomSubscription;
  List<SanghaPrivateRoom> privateRooms = const [];
  String? privateRoomsError;
  List<SanghaPrivateRoom> get privateCircles =>
      privateRooms.where((r) => r.isCircle && !r.closed).toList();
  List<SanghaPrivateRoom> get friendRooms =>
      privateRooms.where((r) => r.isFriend && !r.closed).toList();
  Map<String, String> get practiceCircles => {
    for (final circle in SanghaCircle.all)
      if (member?.joined.contains(circle.id) == true) circle.id: circle.title,
    for (final room in privateCircles) room.id: room.name,
  };
  StreamSubscription<SanghaMember?>? _subscription;
  StreamSubscription<List<SanghaActivity>>? _activitySubscription;
  List<SanghaActivity> activity = const [];
  String? activityError;
  SanghaMember? member;
  String? error;
  bool loading = false, moderator = false;
  bool _started = false, _disposed = false;
  Future<void>? _provisionFuture;
  String? _owner;
  String? _publicSignature;
  Timer? _loadTimer;
  int _generation = 0;
  final _drafts = <String, SanghaDraft>{};
  SanghaDraft? draft(String key) => _drafts[key];
  void rememberDraft(String key, SanghaDraft draft) {
    if (uid == null) return;
    if (draft.text.isEmpty && draft.verseId.isEmpty && draft.replyTo == null) {
      _drafts.remove(key);
    } else {
      _drafts[key] = draft;
    }
  }

  void clearDraft(String key) => _drafts.remove(key);
  String? get uid => auth.isAuthenticated ? auth.currentUser!.id : null;
  bool get ready => member?.ready == true;
  int get unreadActivityCount =>
      activity.where((item) => !item.seen && visible(item.actorId)).length;

  void start() {
    if (!_started) {
      _started = true;
      _connect();
    }
  }

  void retry() {
    _connect();
  }

  void _identityChanged() {
    if (!_started) return;
    if (uid != _owner) {
      _connect();
    } else {
      unawaited(_syncIdentity());
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void _connect() {
    final generation = ++_generation;
    if (_owner != uid) {
      _drafts.clear();
      _outbox.clear();
      _joinFutures.clear();
    }
    privateRooms = const [];
    privateRoomsError = null;
    _provisionFuture = null;
    _roomSubscription?.cancel();
    _roomSubscription = null;
    _subscription?.cancel();
    _subscription = null;
    _activitySubscription?.cancel();
    _activitySubscription = null;
    activity = const [];
    activityError = null;
    _owner = uid;
    _publicSignature = null;
    _loadTimer?.cancel();
    member = null;
    moderator = false;
    error = null;
    loading = uid != null;
    _notify();
    if (uid == null) return;
    _loadTimer = Timer(const Duration(seconds: 15), () {
      if (_disposed || generation != _generation || !loading) return;
      loading = false;
      error = 'Sangha could not connect. Check your connection and try again.';
      _notify();
    });
    try {
      _subscription = repository
          .watchMember(uid!)
          .listen(
            (value) {
              if (_disposed || generation != _generation) return;
              member = value;
              if (ready) {
                _ensureRoomsSubscribed(generation);
              } else if (_provisionFuture == null && auth.currentUser != null) {
                unawaited(_autoProvision(generation));
              }
              _loadTimer?.cancel();
              loading = false;
              error = null;
              _notify();
              unawaited(_syncIdentity());
            },
            onError: (Object e) {
              if (_disposed || generation != _generation) return;
              loading = false;
              _loadTimer?.cancel();
              error = message(e);
              _notify();
            },
          );
      unawaited(
        repository
            .isModerator()
            .then((value) {
              if (_disposed || generation != _generation) return;
              moderator = value;
              _notify();
            })
            .catchError((Object _) {}),
      );
      _activitySubscription = repository
          .watchActivity(uid!)
          .listen(
            (value) {
              if (_disposed || generation != _generation) return;
              activity = value;
              activityError = null;
              _notify();
            },
            onError: (Object e) {
              if (_disposed || generation != _generation) return;
              activityError = message(e);
              _notify();
            },
          );
    } catch (e) {
      _loadTimer?.cancel();
      loading = false;
      error = message(e);
      _notify();
    }
  }

  void _ensureRoomsSubscribed(int generation) {
    if (_disposed ||
        generation != _generation ||
        _roomSubscription != null ||
        uid == null ||
        !ready) {
      return;
    }
    _roomSubscription = repository
        .watchPrivateRooms(uid!)
        .listen(
          (rooms) {
            if (_disposed || generation != _generation) return;
            privateRooms = rooms;
            privateRoomsError = null;
            _notify();
          },
          onError: (Object e) {
            if (_disposed || generation != _generation) return;
            privateRoomsError = message(e);
            _notify();
          },
        );
  }

  Future<void> _autoProvision(int generation) async {
    try {
      await ensureMemberReady();
    } catch (_) {
      // Explicit actions surface errors via ensureMemberReady().
    }
    if (!_disposed && generation == _generation && ready) {
      _ensureRoomsSubscribed(generation);
    }
  }

  /// Ensures the signed-in user has an initialized Sangha member record.
  /// If not yet set up, provisions it using their profile name automatically.
  Future<void> ensureMemberReady() async {
    start();
    final owner = uid;
    if (owner == null) throw StateError('Sign in to join Sangha.');
    if (ready && member != null) {
      _ensureRoomsSubscribed(_generation);
      return;
    }
    if (_provisionFuture != null) {
      await _provisionFuture;
      return;
    }
    final generation = _generation;
    final future = () async {
      final existing = await repository.readMember(owner);
      if (existing != null && existing.ready) {
        if (!_disposed && uid == owner && generation == _generation) {
          member = existing;
          error = null;
          _ensureRoomsSubscribed(generation);
          _notify();
        }
        await _syncIdentity(force: true);
        return;
      }
      await _provisionMember();
    }();
    _provisionFuture = future;
    try {
      await future;
    } finally {
      if (identical(_provisionFuture, future)) {
        _provisionFuture = null;
      }
    }
  }

  Future<void> _provisionMember() async {
    final generation = _generation;
    final owner = uid;
    if (owner == null) throw StateError('Sign in to join Sangha.');
    final user = auth.currentUser!;
    final rawPublicName = _publicName(user.displayName);
    final publicName = validateSanghaProfileName(rawPublicName) == null
        ? rawPublicName
        : 'Sadhaka';
    final avatar = await _publicAvatar(user.avatarUrl);
    if (uid != owner) {
      throw StateError('Your session changed. Please reopen this draft.');
    }
    await repository.savePublicIdentity(owner, publicName, avatar);
    final confirmed = await repository.readMember(owner);
    if (!_disposed && uid == owner && generation == _generation) {
      member = confirmed;
      error = null;
      _ensureRoomsSubscribed(generation);
      _notify();
    }
  }

  static String _publicName(String name) {
    final cleaned = name.replaceAll(RegExp(r'[@\x00-\x1f\x7f]'), ' ').trim();
    return String.fromCharCodes(cleaned.runes.take(100));
  }

  Future<void> _syncIdentity({bool force = false}) async {
    final user = auth.currentUser;
    if (!ready || user == null || uid != _owner) return;
    final signature = '${user.id}:${user.displayName}:${user.avatarUrl}';
    if (!force && _publicSignature == signature) return;
    _publicSignature = signature;
    final generation = _generation;
    try {
      final avatar = await _publicAvatar(user.avatarUrl);
      if (_disposed || generation != _generation) return;
      final publicName = _publicName(user.displayName);
      final safeName = validateSanghaProfileName(publicName) == null
          ? publicName
          : 'Sadhaka';
      await repository.syncPublicIdentity(user.id, safeName, avatar);
    } catch (_) {
      if (_disposed || generation != _generation) return;
      _publicSignature = null;
    }
  }

  static Future<String> _publicAvatar(String? raw) async {
    if (raw == null || raw.isEmpty) return '';
    if (raw.startsWith('https://') && raw.length <= 2008) return raw;
    if (RegExp(r'^preset:[a-z_]+$').hasMatch(raw)) return raw;
    try {
      final bytes = raw.startsWith('data:image')
          ? base64Decode(raw.substring(raw.indexOf(',') + 1))
          : await File(raw).readAsBytes();
      final codec = await ui.instantiateImageCodec(
        bytes,
        targetWidth: 128,
        targetHeight: 128,
      );
      final frame = await codec.getNextFrame();
      final data = await frame.image.toByteData(format: ui.ImageByteFormat.png);
      frame.image.dispose();
      codec.dispose();
      if (data != null) {
        final encoded =
            'data:image/png;base64,${base64Encode(data.buffer.asUint8List())}';
        if (encoded.length <= 180000) return encoded;
      }
    } catch (_) {}
    return '';
  }

  Future<void> changeList(String field, String value, bool add) async {
    final owner = uid;
    if (owner == null || !ready) {
      throw StateError('Join Sangha before continuing.');
    }
    await repository.changeList(owner, field, value, add);
    final confirmed = await repository.readMember(owner);
    if (!_disposed && uid == owner) {
      member = confirmed;
      error = null;
      _notify();
    }
  }

  bool visible(String authorId) =>
      !(member?.blocked.contains(authorId) ?? false);

  String _fallbackSenderName() {
    final memberName = member?.nickname.trim();
    if (memberName != null && memberName.isNotEmpty) return memberName;
    final profileName = _publicName(auth.currentUser?.displayName ?? '');
    if (validateSanghaProfileName(profileName) == null) return profileName;
    return 'Sadhaka';
  }

  /// Immediately adds a circle chat message to the local outbox as `sending`
  /// and delivers it in the background regardless of internet connectivity.
  SanghaChatMessage sendCircleChatMessage(
    String circleId, {
    required String body,
    String quote = '',
    String verseId = '',
    String verseReference = '',
    String? draftId,
    VoidCallback? onSuccess,
  }) => _enqueueChatMessage(
    chatKey: circleChatKey(circleId),
    targetId: circleId,
    isRoom: false,
    body: body,
    quote: quote,
    verseId: verseId,
    verseReference: verseReference,
    draftId: draftId,
    onSuccess: onSuccess,
  );

  /// Immediately adds a private circle or 1:1 friend message to the local
  /// outbox as `sending` and delivers it in the background.
  SanghaChatMessage sendRoomChatMessage(
    String roomId, {
    required String body,
    String quote = '',
    String verseId = '',
    String verseReference = '',
    String? draftId,
    VoidCallback? onSuccess,
  }) => _enqueueChatMessage(
    chatKey: roomChatKey(roomId),
    targetId: roomId,
    isRoom: true,
    body: body,
    quote: quote,
    verseId: verseId,
    verseReference: verseReference,
    draftId: draftId,
    onSuccess: onSuccess,
  );

  SanghaChatMessage _enqueueChatMessage({
    required String chatKey,
    required String targetId,
    required bool isRoom,
    required String body,
    String quote = '',
    String verseId = '',
    String verseReference = '',
    String? draftId,
    VoidCallback? onSuccess,
  }) {
    final owner = uid;
    if (owner == null) throw StateError('Sign in to join Sangha.');
    final id = (draftId != null && draftId.isNotEmpty)
        ? draftId
        : newSanghaDraftId();
    final msg = SanghaChatMessage(
      id: id,
      uid: owner,
      nickname: _fallbackSenderName(),
      body: body.trim(),
      createdAt: DateTime.now(),
      quote: quote.trim(),
      verseId: verseId.trim(),
      verseReference: verseReference.trim(),
      pending: true,
      status: SanghaMessageStatus.sending,
    );
    final entries = _outbox.putIfAbsent(chatKey, () => <_OutboxEntry>[]);
    final existingIdx = entries.indexWhere((e) => e.message.id == id);
    if (existingIdx >= 0) {
      entries[existingIdx].message = msg;
    } else {
      entries.add(
        _OutboxEntry(
          chatKey: chatKey,
          targetId: targetId,
          isRoom: isRoom,
          message: msg,
          onSuccess: onSuccess,
        ),
      );
    }
    _notify();
    unawaited(_dispatchOutboxMessage(chatKey, id));
    return msg;
  }

  /// Retries sending a previously failed chat message using its original ID.
  void retryChatMessage(String chatKey, String messageId) {
    final entries = _outbox[chatKey];
    if (entries == null) return;
    final idx = entries.indexWhere((e) => e.message.id == messageId);
    if (idx < 0) return;
    final entry = entries[idx];
    if (entry.message.isSending) return;
    entry.message = entry.message.copyWith(
      status: SanghaMessageStatus.sending,
      pending: true,
      clearFailureReason: true,
    );
    _notify();
    unawaited(_dispatchOutboxMessage(chatKey, messageId));
  }

  /// Removes a local outbox entry (e.g. deleting an unsent/failed message).
  void removeOutboxMessage(String chatKey, String messageId) {
    final entries = _outbox[chatKey];
    if (entries == null) return;
    final idx = entries.indexWhere((e) => e.message.id == messageId);
    if (idx < 0) return;
    entries[idx].attempt++;
    entries.removeAt(idx);
    if (entries.isEmpty) _outbox.remove(chatKey);
    _notify();
  }

  /// True when [messageId] is currently a local unsent (sending or failed) entry.
  bool isLocalUnsentMessage(String chatKey, String messageId) {
    final entries = _outbox[chatKey];
    if (entries == null) return false;
    for (final entry in entries) {
      if (entry.message.id == messageId) return !entry.message.isSent;
    }
    return false;
  }

  /// Merges server/stream chat messages with local optimistic outbox entries.
  List<SanghaChatMessage> mergeChatMessages(
    String chatKey,
    List<SanghaChatMessage> remoteMessages,
  ) {
    final entries = _outbox[chatKey];
    if (entries == null || entries.isEmpty) return remoteMessages;

    final byId = <String, _OutboxEntry>{
      for (final entry in entries) entry.message.id: entry,
    };
    final matchedIds = <String>{};
    final confirmedIds = <String>[];
    final merged = <SanghaChatMessage>[];

    for (final remote in remoteMessages) {
      final local = byId[remote.id];
      if (local == null) {
        merged.add(remote);
        continue;
      }
      matchedIds.add(remote.id);
      if (!remote.pending) {
        confirmedIds.add(remote.id);
        merged.add(remote);
      } else {
        merged.add(local.message);
      }
    }

    for (final entry in entries) {
      if (!matchedIds.contains(entry.message.id)) {
        merged.add(entry.message);
      }
    }

    if (confirmedIds.isNotEmpty) {
      Future.microtask(() => _evictConfirmed(chatKey, confirmedIds));
    }
    return merged;
  }

  void _evictConfirmed(String chatKey, List<String> confirmedIds) {
    if (_disposed) return;
    final entries = _outbox[chatKey];
    if (entries == null) return;
    var resolvedFromPending = false;
    for (final id in confirmedIds) {
      final idx = entries.indexWhere((e) => e.message.id == id);
      if (idx < 0) continue;
      final entry = entries.removeAt(idx);
      if (!entry.message.isSent) {
        resolvedFromPending = true;
        entry.onSuccess?.call();
      }
    }
    if (entries.isEmpty) _outbox.remove(chatKey);
    if (resolvedFromPending) _notify();
  }

  Future<void> _ensureCircleJoined(String circleId, int generation) async {
    if (member?.joined.contains(circleId) == true) return;
    final existing = _joinFutures[circleId];
    if (existing != null) {
      await existing;
      return;
    }
    final future = changeList('joined', circleId, true);
    _joinFutures[circleId] = future;
    try {
      await future;
    } finally {
      if (identical(_joinFutures[circleId], future)) {
        _joinFutures.remove(circleId);
      }
    }
  }

  Future<void> _dispatchOutboxMessage(String chatKey, String messageId) async {
    final entries = _outbox[chatKey];
    if (entries == null || _disposed) return;
    final idx = entries.indexWhere((e) => e.message.id == messageId);
    if (idx < 0) return;
    final entry = entries[idx];
    final generation = _generation;
    final attempt = ++entry.attempt;
    final owner = uid;

    bool stale() =>
        _disposed ||
        generation != _generation ||
        entry.attempt != attempt ||
        !(_outbox[chatKey]?.contains(entry) ?? false);

    if (owner == null) {
      entry.message = entry.message.copyWith(
        status: SanghaMessageStatus.failed,
        pending: false,
        failureReason: 'Please sign in again to continue.',
      );
      _notify();
      return;
    }

    try {
      // Fast-fail when offline without polluting Firestore's offline write queue.
      if (connectivity != null && connectivity!.isOffline) {
        if (repository is FirestoreSanghaRepository) {
          final online = await connectivity!.checkConnection();
          if (stale()) return;
          if (!online) {
            throw StateError(
              'Sangha could not connect. Check your connection and try again.',
            );
          }
        } else {
          await Future<void>.delayed(Duration.zero);
          if (stale()) return;
          throw StateError(
            'Sangha could not connect. Check your connection and try again.',
          );
        }
      }

      Future<void> performSend() async {
        if (!ready) {
          await ensureMemberReady();
          if (stale()) return;
        }
        if (!entry.isRoom && member?.joined.contains(entry.targetId) != true) {
          await _ensureCircleJoined(entry.targetId, generation);
          if (stale()) return;
        }
        final nickname = member?.nickname.trim().isNotEmpty == true
            ? member!.nickname
            : entry.message.nickname;
        if (entry.isRoom) {
          await repository.sendRoomMessage(
            owner,
            entry.targetId,
            nickname: nickname,
            body: entry.message.body,
            quote: entry.message.quote,
            verseId: entry.message.verseId,
            verseReference: entry.message.verseReference,
            draftId: entry.message.id,
          );
        } else {
          await repository.sendCircleMessage(
            owner,
            entry.targetId,
            nickname: nickname,
            body: entry.message.body,
            quote: entry.message.quote,
            verseId: entry.message.verseId,
            verseReference: entry.message.verseReference,
            draftId: entry.message.id,
          );
        }
      }

      if (repository is FirestoreSanghaRepository && connectivity != null) {
        final done = Completer<void>();
        Timer? offlineProbe;
        offlineProbe = Timer(const Duration(seconds: 4), () async {
          if (done.isCompleted || stale()) return;
          final online = await connectivity!.checkConnection();
          if (!online && !done.isCompleted) {
            done.completeError(
              StateError(
                'Sangha could not connect. Check your connection and try again.',
              ),
            );
          }
        });
        unawaited(
          performSend().then(
            (_) {
              if (!done.isCompleted) done.complete();
            },
            onError: (Object e, StackTrace st) {
              if (!done.isCompleted) done.completeError(e, st);
            },
          ),
        );
        try {
          await done.future;
        } finally {
          offlineProbe.cancel();
        }
      } else {
        await performSend();
      }

      if (stale()) return;
      entry.message = entry.message.copyWith(
        nickname: member?.nickname.trim().isNotEmpty == true
            ? member!.nickname
            : entry.message.nickname,
        status: SanghaMessageStatus.sent,
        pending: false,
        clearFailureReason: true,
      );
      entry.onSuccess?.call();
      _notify();
    } catch (e) {
      if (stale()) return;
      entry.message = entry.message.copyWith(
        status: SanghaMessageStatus.failed,
        pending: false,
        failureReason: message(e),
      );
      _notify();
    }
  }

  static String message(Object error) {
    if (error is FirebaseException) {
      return switch (error.code) {
        'permission-denied' => 'This action is unavailable. Check your membership, or wait a moment before posting again.',
        'unavailable' || 'deadline-exceeded' =>
          'Sangha could not connect. Check your connection and try again.',
        'failed-precondition' =>
          'Sangha is being prepared. Please try again later.',
        'unauthenticated' => 'Please sign in again to continue.',
        _ => 'Sangha could not complete this action. Please try again.',
      };
    }
    if (error is TimeoutException) {
      return 'Sangha could not confirm this action. Reconnect and check before trying again.';
    }
    if (error is StateError) return error.message.toString();
    return 'Sangha could not complete this action. Please try again.';
  }

  @override
  void dispose() {
    _disposed = true;
    ++_generation;
    auth.removeListener(_identityChanged);
    _loadTimer?.cancel();
    _outbox.clear();
    _joinFutures.clear();
    privateRooms = const [];
    privateRoomsError = null;
    _provisionFuture = null;
    _roomSubscription?.cancel();
    _roomSubscription = null;
    _subscription?.cancel();
    _activitySubscription?.cancel();
    super.dispose();
  }
}
