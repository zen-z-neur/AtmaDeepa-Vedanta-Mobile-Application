import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../services/auth_service.dart';
import 'sangha_models.dart';
import 'sangha_repository.dart';

class SanghaService extends ChangeNotifier {
  SanghaService(this.auth, this.repository) {
    auth.addListener(_identityChanged);
  }
  final AuthService auth;
  final SanghaRepository repository;
  StreamSubscription<SanghaMember?>? _subscription;
  StreamSubscription<List<SanghaActivity>>? _activitySubscription;
  List<SanghaActivity> activity = const [];
  String? activityError;
  SanghaMember? member;
  String? error;
  bool loading = false, moderator = false;
  bool _started = false, _disposed = false;
  String? _owner;
  String? _publicSignature;
  Timer? _loadTimer;
  int _generation = 0;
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

  Future<void> saveNickname(String nickname) async {
    final owner = uid;
    if (owner == null) throw StateError('Sign in to join Sangha.');
    final user = auth.currentUser!;
    final usesProfileName = nickname.trim().isEmpty;
    final publicName = _publicName(user.displayName);
    final effectiveName = usesProfileName ? publicName : nickname.trim();
    final avatar = await _publicAvatar(user.avatarUrl);
    if (uid != owner) {
      throw StateError('Your session changed. Please reopen this draft.');
    }
    await repository.saveNickname(
      owner,
      effectiveName,
      publicName,
      avatar,
      usesProfileName: usesProfileName,
    );
    final confirmed = await repository.readMember(owner);
    if (!_disposed && uid == owner) {
      member = confirmed;
      error = null;
      _notify();
    }
  }

  static String _publicName(String name) =>
      String.fromCharCodes(name.trim().runes.take(100));
  Future<void> _syncIdentity() async {
    final user = auth.currentUser;
    if (!ready || user == null || uid != _owner) return;
    final signature = '${user.id}:${user.displayName}:${user.avatarUrl}';
    if (_publicSignature == signature) return;
    _publicSignature = signature;
    final generation = _generation;
    try {
      final avatar = await _publicAvatar(user.avatarUrl);
      if (_disposed || generation != _generation) return;
      if (member?.usesProfileName == true &&
          member?.nickname != _publicName(user.displayName)) {
        await repository.saveNickname(
          user.id,
          _publicName(user.displayName),
          _publicName(user.displayName),
          avatar,
          usesProfileName: true,
        );
        return;
      }
      await repository.syncPublicIdentity(
        user.id,
        _publicName(user.displayName),
        avatar,
      );
    } catch (e) {
      if (_disposed || generation != _generation) return;
      _publicSignature = null;
      error = message(e);
      _notify();
    }
  }

  /// Only a small public thumbnail is uploaded; local filesystem paths never
  /// enter a public profile. The original remains in the existing account flow.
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
    } catch (_) {
      /* An unavailable photo falls back to the seeker's initial. */
    }
    return '';
  }

  Future<void> changeList(String field, String value, bool add) async {
    final owner = uid;
    if (owner == null || !ready) {
      throw StateError('Choose your Sangha nickname first.');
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
    _subscription?.cancel();
    _activitySubscription?.cancel();
    super.dispose();
  }
}
