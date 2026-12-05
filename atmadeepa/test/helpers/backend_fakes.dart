import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:atmadeepa/services/auth_service.dart';
import 'package:atmadeepa/services/cloud_sync_service.dart';

// Explicit test doubles only. Production never imports this file.
AuthService signedInTestAuth({
  String id = 'test_seeker',
  String email = 'seeker@example.com',
  String displayName = 'Seeker',
}) {
  final identity = TestIdentity()
    ..currentUser = UserModel(
      id: id,
      email: email,
      displayName: displayName,
      createdAt: DateTime.utc(2026),
    );
  return AuthService(identity: identity);
}

class TestIdentity implements IdentityProvider {
  final users = <String, ({String password, UserModel user})>{};
  @override
  UserModel? currentUser;
  @override
  Stream<UserModel?> get changes => const Stream.empty();
  @override
  Future<UserModel> signIn(String email, String password) async {
    final found = users[email];
    if (found == null || found.password != password) {
      throw FirebaseAuthException(code: 'invalid-credential');
    }
    return currentUser = found.user;
  }

  @override
  Future<UserModel> signUp(
    String email,
    String password,
    String displayName, {
    String? avatarUrl,
    String? seekerTitle,
    String? spiritualIntent,
    String? gender,
    String? age,
    String? occupation,
  }) async {
    if (users.containsKey(email)) {
      throw FirebaseAuthException(code: 'email-already-in-use');
    }
    final user = UserModel(
      id: 'test_${users.length}',
      email: email,
      displayName: displayName,
      createdAt: DateTime.utc(2026),
      avatarUrl: avatarUrl,
      seekerTitle: seekerTitle,
      spiritualIntent: spiritualIntent,
      gender: gender,
      age: age,
      occupation: occupation,
    );
    users[email] = (password: password, user: user);
    return currentUser = user;
  }

  @override
  Future<UserModel> google() async => currentUser = UserModel(
    id: 'google-uid',
    email: 'seeker@gmail.com',
    displayName: 'Google Seeker',
    createdAt: DateTime.utc(2026),
  );
  @override
  Future<UserModel> facebook() async => currentUser = UserModel(
    id: 'facebook-uid',
    email: 'seeker@facebook.com',
    displayName: 'Facebook Seeker',
    createdAt: DateTime.utc(2026),
  );
  @override
  Future<void> signOut() async {
    currentUser = null;
  }

  @override
  Future<void> deleteAccount({String? password}) async {
    final email = currentUser?.email;
    if (email != null) {
      users.remove(email);
    }
    currentUser = null;
  }

  @override
  Future<void> updateName(String name) async {
    currentUser = currentUser?.copyWith(displayName: name);
  }

  @override
  Future<void> updateProfile({
    String? displayName,
    String? avatarUrl,
    String? seekerTitle,
    String? spiritualIntent,
    String? gender,
    String? age,
    String? occupation,
  }) async {
    final next = currentUser?.copyWith(
      displayName: displayName,
      avatarUrl: avatarUrl,
      seekerTitle: seekerTitle,
      spiritualIntent: spiritualIntent,
      gender: gender,
      age: age,
      occupation: occupation,
    );
    currentUser = next;
    if (next != null && users.containsKey(next.email)) {
      users[next.email] = (password: users[next.email]!.password, user: next);
    }
  }
}

class TestStore implements PrivateDataStore {
  bool fail = false;
  final records = <String, Map<String, dynamic>>{};
  Completer<void>? gate;
  @override
  Future<Map<String, dynamic>> merge(
    String uid,
    Set<String> baseline,
    Set<String> local,
    Map<String, String> positions,
    Map<String, dynamic> settings, {
    bool firstSync = false,
  }) async {
    await gate?.future;
    if (fail) throw StateError('network unavailable');
    final before = records[uid] ?? {};
    return records[uid] = {
      'bookmarks': mergeBookmarks(
        Set<String>.from(before['bookmarks'] as List? ?? []),
        baseline,
        local,
      ).toList(),
      'positions': {
        ...Map<String, dynamic>.from(before['positions'] as Map? ?? {}),
        ...positions,
      },
      'settings': mergePrivateSettings(
        Map<String, dynamic>.from(before['settings'] as Map? ?? {}),
        settings,
        firstSync,
      ),
    };
  }
}
