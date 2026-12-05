import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SacredAvatar {
  const SacredAvatar({
    required this.id,
    required this.symbol,
    required this.name,
    required this.meaning,
  });

  final String id;
  final String symbol;
  final String name;
  final String meaning;

  static const List<SacredAvatar> presets = [
    SacredAvatar(
      id: 'preset:om',
      symbol: 'ॐ',
      name: 'Praṇava (Om)',
      meaning: 'Pure Consciousness',
    ),
    SacredAvatar(
      id: 'preset:dipa',
      symbol: '🪔',
      name: 'Ātma Dīpa',
      meaning: 'Lamp of the Inner Self',
    ),
    SacredAvatar(
      id: 'preset:lotus',
      symbol: '🪷',
      name: 'Padma',
      meaning: 'Purity & Detachment',
    ),
    SacredAvatar(
      id: 'preset:yogi',
      symbol: '🧘',
      name: 'Dhyāna Yogi',
      meaning: 'Meditative Stillness',
    ),
    SacredAvatar(
      id: 'preset:meditation_male',
      symbol: '🧘‍♂️',
      name: 'Sādhaka (Meditator)',
      meaning: 'Inner Stillness & Vigilance',
    ),
    SacredAvatar(
      id: 'preset:meditation_female',
      symbol: '🧘‍♀️',
      name: 'Sādhikā (Meditator)',
      meaning: 'Serene Contemplation & Devotion',
    ),
    SacredAvatar(
      id: 'preset:sun',
      symbol: '☀️',
      name: 'Sūrya Jyoti',
      meaning: 'Self-Luminous Truth',
    ),
    SacredAvatar(
      id: 'preset:tree',
      symbol: '🌳',
      name: 'Aśvattha',
      meaning: 'Tree of Eternal Wisdom',
    ),
    SacredAvatar(
      id: 'preset:shankha',
      symbol: '🐚',
      name: 'Śaṅkha',
      meaning: 'Call to Awakening',
    ),
    SacredAvatar(
      id: 'preset:mandir',
      symbol: '🏛️',
      name: 'Mandira',
      meaning: 'Sanctuary of Peace',
    ),
  ];
}

class UserModel {
  const UserModel({
    required this.id,
    required this.email,
    required this.displayName,
    this.isAnonymous = false,
    required this.createdAt,
    this.avatarUrl,
    this.seekerTitle,
    this.spiritualIntent,
    this.gender,
    this.age,
    this.occupation,
  });
  final String id, email, displayName;
  final bool isAnonymous;
  final DateTime createdAt;
  final String? avatarUrl;
  final String? seekerTitle;
  final String? spiritualIntent;
  final String? gender;
  final String? age;
  final String? occupation;

  Map<String, dynamic> toJson() => {
    'id': id,
    'email': email,
    'displayName': displayName,
    'isAnonymous': isAnonymous,
    'createdAt': createdAt.toIso8601String(),
    'avatarUrl': avatarUrl,
    'seekerTitle': seekerTitle,
    'spiritualIntent': spiritualIntent,
    'gender': gender,
    'age': age,
    'occupation': occupation,
  };

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
    id: json['id'] as String,
    email: json['email'] as String? ?? '',
    displayName: json['displayName'] as String? ?? 'Seeker',
    isAnonymous: json['isAnonymous'] as bool? ?? false,
    createdAt: json['createdAt'] != null
        ? DateTime.parse(json['createdAt'] as String)
        : DateTime.now(),
    avatarUrl: json['avatarUrl'] as String?,
    seekerTitle: json['seekerTitle'] as String?,
    spiritualIntent: json['spiritualIntent'] as String?,
    gender: json['gender'] as String?,
    age: json['age'] as String?,
    occupation: json['occupation'] as String?,
  );

  factory UserModel.guest() => UserModel(
    id: 'guest',
    email: '',
    displayName: 'Guest Seeker',
    isAnonymous: true,
    createdAt: DateTime.now(),
    avatarUrl: null,
    seekerTitle: 'Seeker of Truth (Mumukshu)',
    spiritualIntent: 'Contemplative study of Vedanta',
    gender: null,
    age: null,
    occupation: null,
  );

  UserModel copyWith({
    String? displayName,
    String? email,
    String? avatarUrl,
    String? seekerTitle,
    String? spiritualIntent,
    String? gender,
    String? age,
    String? occupation,
  }) => UserModel(
    id: id,
    email: email ?? this.email,
    displayName: displayName ?? this.displayName,
    isAnonymous: isAnonymous,
    createdAt: createdAt,
    avatarUrl: avatarUrl ?? this.avatarUrl,
    seekerTitle: seekerTitle ?? this.seekerTitle,
    spiritualIntent: spiritualIntent ?? this.spiritualIntent,
    gender: gender ?? this.gender,
    age: age ?? this.age,
    occupation: occupation ?? this.occupation,
  );
}

class FacebookAuthCanceledException implements Exception {
  const FacebookAuthCanceledException([
    this.message = 'Facebook sign-in was canceled.',
  ]);
  final String message;
  @override
  String toString() => message;
}

class AuthResult {
  const AuthResult._({
    this.user,
    this.errorMessage,
    required this.success,
    this.isCanceled = false,
  });
  final UserModel? user;
  final String? errorMessage;
  final bool success;
  final bool isCanceled;
  factory AuthResult.success(UserModel user) =>
      AuthResult._(user: user, success: true);
  factory AuthResult.failure(String message) =>
      AuthResult._(errorMessage: message, success: false);
  factory AuthResult.canceled([String? message]) => AuthResult._(
    success: false,
    isCanceled: true,
    errorMessage: message ?? 'Sign-in was canceled.',
  );
}

/// Injectable identity boundary. Only the Firebase implementation is used by
/// the application; tests explicitly supply a fake. No local account database.
abstract interface class IdentityProvider {
  UserModel? get currentUser;
  Stream<UserModel?> get changes;
  Future<UserModel> signIn(String email, String password);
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
  });
  Future<UserModel> google();
  Future<UserModel> facebook();
  Future<void> signOut();
  Future<void> deleteAccount({String? password});
  Future<void> updateName(String name);
  Future<void> updateProfile({
    String? displayName,
    String? avatarUrl,
    String? seekerTitle,
    String? spiritualIntent,
    String? gender,
    String? age,
    String? occupation,
  });
}

class FirebaseIdentityProvider implements IdentityProvider {
  FirebaseIdentityProvider(this.auth);
  final FirebaseAuth auth;
  static Future<void>? _googleInitialization;

  static String? _resolvePhotoUrl(User user, [String? explicitUrl]) {
    String? raw;
    if (explicitUrl != null && explicitUrl.trim().isNotEmpty) {
      raw = explicitUrl.trim();
    } else if (user.photoURL != null && user.photoURL!.trim().isNotEmpty) {
      raw = user.photoURL!.trim();
    } else {
      for (final info in user.providerData) {
        if (info.photoURL != null && info.photoURL!.trim().isNotEmpty) {
          raw = info.photoURL!.trim();
          break;
        }
      }
    }
    if (raw != null && raw.contains('=s96-c')) {
      raw = raw.replaceAll('=s96-c', '=s400-c');
    }
    return raw;
  }

  static String _resolveDisplayName(User user, [String? explicitName]) {
    if (explicitName != null && explicitName.trim().isNotEmpty) {
      return explicitName.trim();
    }
    if (user.displayName != null && user.displayName!.trim().isNotEmpty) {
      return user.displayName!.trim();
    }
    for (final info in user.providerData) {
      if (info.displayName != null && info.displayName!.trim().isNotEmpty) {
        return info.displayName!.trim();
      }
    }
    return 'Seeker';
  }

  static String _resolveEmail(User user, [String? explicitEmail]) {
    if (explicitEmail != null && explicitEmail.trim().isNotEmpty) {
      return explicitEmail.trim();
    }
    if (user.email != null && user.email!.trim().isNotEmpty) {
      return user.email!.trim();
    }
    for (final info in user.providerData) {
      if (info.email != null && info.email!.trim().isNotEmpty) {
        return info.email!.trim();
      }
    }
    return '';
  }

  static UserModel? model(
    User? user, {
    String? avatarUrl,
    String? displayName,
    String? email,
    String? seekerTitle,
    String? spiritualIntent,
    String? gender,
    String? age,
    String? occupation,
  }) => user == null
      ? null
      : UserModel(
          id: user.uid,
          email: _resolveEmail(user, email),
          displayName: _resolveDisplayName(user, displayName),
          isAnonymous: user.isAnonymous,
          createdAt: user.metadata.creationTime ?? DateTime.now(),
          avatarUrl: _resolvePhotoUrl(user, avatarUrl),
          seekerTitle: seekerTitle,
          spiritualIntent: spiritualIntent,
          gender: gender,
          age: age,
          occupation: occupation,
        );
  @override
  UserModel? get currentUser => model(auth.currentUser);
  @override
  Stream<UserModel?> get changes => auth.userChanges().map(model);
  @override
  Future<UserModel> signIn(String email, String password) async => model(
    (await auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    )).user,
  )!;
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
    final credential = await auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    final user = credential.user!;
    await user.updateDisplayName(displayName);
    if (avatarUrl != null &&
        avatarUrl.isNotEmpty &&
        avatarUrl.startsWith('http')) {
      try {
        await user.updatePhotoURL(avatarUrl);
      } catch (_) {}
    }
    if (Firebase.apps.isNotEmpty) {
      try {
        await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
          'displayName': displayName,
          'email': email,
          'avatarUrl': ?avatarUrl,
          'seekerTitle': ?seekerTitle,
          'spiritualIntent': ?spiritualIntent,
          'gender': ?gender,
          'age': ?age,
          'occupation': ?occupation,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (e) {
        debugPrint('Firestore write error in signUp: $e');
      }
    }
    return model(
      auth.currentUser,
      avatarUrl: avatarUrl,
      seekerTitle: seekerTitle,
      spiritualIntent: spiritualIntent,
      gender: gender,
      age: age,
      occupation: occupation,
    )!;
  }

  static const String serverClientId =
      '157617432813-h925ke0dgp6vvpkdq17jl567aijm52lt.apps.googleusercontent.com';

  @override
  Future<UserModel> google() async {
    // Firebase's provider flow obtains a real OAuth credential; caller-supplied
    // email/name values never establish identity.
    final provider = GoogleAuthProvider();
    provider.addScope('email');
    provider.addScope('profile');
    final UserCredential credential;
    String? googlePhotoUrl;
    String? googleDisplayName;
    String? googleEmail;
    if (kIsWeb) {
      credential = await auth.signInWithPopup(provider);
    } else {
      debugPrint(
        '[AuthService] Initializing GoogleSignIn (serverClientId: $serverClientId)...',
      );
      await (_googleInitialization ??= GoogleSignIn.instance.initialize(
        serverClientId: serverClientId,
      ));
      debugPrint(
        '[AuthService] Requesting GoogleSignIn.instance.authenticate()...',
      );
      final account = await GoogleSignIn.instance.authenticate(
        scopeHint: const ['email', 'profile'],
      );
      googlePhotoUrl = account.photoUrl;
      if (googlePhotoUrl != null && googlePhotoUrl.contains('=s96-c')) {
        googlePhotoUrl = googlePhotoUrl.replaceAll('=s96-c', '=s400-c');
      }
      googleDisplayName = account.displayName;
      googleEmail = account.email;
      debugPrint(
        '[AuthService] Account authenticated: email=${account.email}, id=${account.id}, name=${account.displayName}, photo=${account.photoUrl}',
      );
      final idToken = account.authentication.idToken;
      debugPrint(
        '[AuthService] idToken received: ${idToken != null && idToken.isNotEmpty} (length: ${idToken?.length ?? 0})',
      );
      if (idToken == null || idToken.isEmpty) {
        throw StateError(
          'Google authentication completed, but no ID token was returned by Google. '
          'Please ensure the debug SHA-1 fingerprint (EB:B3:59:2A:1D:B2:6D:E7:AE:8F:A6:FB:EF:8E:BF:28:C9:A8:53:E7) '
          'is added to the Android app in Firebase Console.',
        );
      }
      debugPrint('[AuthService] Signing into Firebase with Google ID token...');
      credential = await auth.signInWithCredential(
        GoogleAuthProvider.credential(idToken: idToken),
      );
      debugPrint(
        '[AuthService] Firebase credential sign-in success: uid=${credential.user?.uid}',
      );
    }
    final user = credential.user!;
    final resolvedPhoto = _resolvePhotoUrl(user, googlePhotoUrl);
    final resolvedName = _resolveDisplayName(user, googleDisplayName);
    final resolvedEmail = _resolveEmail(user, googleEmail);

    if ((user.photoURL == null || user.photoURL!.isEmpty) &&
        resolvedPhoto != null &&
        resolvedPhoto.isNotEmpty) {
      try {
        await user.updatePhotoURL(resolvedPhoto);
      } catch (_) {}
    }
    if ((user.displayName == null || user.displayName!.isEmpty) &&
        resolvedName.isNotEmpty &&
        resolvedName != 'Seeker') {
      try {
        await user.updateDisplayName(resolvedName);
      } catch (_) {}
    }

    String? existingDisplayName;
    String? existingAvatarUrl;
    String? existingSeekerTitle;
    String? existingSpiritualIntent;
    String? existingGender;
    String? existingAge;
    String? existingOccupation;

    if (Firebase.apps.isNotEmpty) {
      try {
        final docRef = FirebaseFirestore.instance.collection('users').doc(user.uid);
        final existingDoc = await docRef.get();
        final existing = existingDoc.data();
        if (existing != null) {
          String? nonEmpty(String k) {
            final v = existing[k]?.toString().trim();
            return (v != null && v.isNotEmpty) ? v : null;
          }

          existingDisplayName = nonEmpty('displayName');
          existingAvatarUrl = nonEmpty('avatarUrl');
          existingSeekerTitle = nonEmpty('seekerTitle');
          existingSpiritualIntent = nonEmpty('spiritualIntent');
          existingGender = nonEmpty('gender');
          existingAge = nonEmpty('age');
          existingOccupation = nonEmpty('occupation');
        }
        await docRef.set({
          if (existingDisplayName == null) 'displayName': resolvedName,
          'email': resolvedEmail,
          if (existingAvatarUrl == null &&
              resolvedPhoto != null &&
              resolvedPhoto.isNotEmpty)
            'avatarUrl': resolvedPhoto,
          'isGoogleLinked': true,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (e) {
        debugPrint('Firestore sync error in google sign-in: $e');
      }
    }
    return model(
      user,
      avatarUrl: existingAvatarUrl ?? resolvedPhoto,
      displayName: existingDisplayName ?? resolvedName,
      email: resolvedEmail,
      seekerTitle: existingSeekerTitle,
      spiritualIntent: existingSpiritualIntent,
      gender: existingGender,
      age: existingAge,
      occupation: existingOccupation,
    )!;
  }

  @override
  Future<UserModel> facebook() async {
    final UserCredential credential;
    String? facebookPhotoUrl;
    String? facebookDisplayName;
    String? facebookEmail;

    if (kIsWeb) {
      final provider = FacebookAuthProvider();
      provider.addScope('email');
      provider.addScope('public_profile');
      credential = await auth.signInWithPopup(provider);
      facebookPhotoUrl = credential.user?.photoURL;
      facebookDisplayName = credential.user?.displayName;
      facebookEmail = credential.user?.email;
    } else {
      debugPrint('[AuthService] Requesting FacebookAuth.instance.login()...');
      final LoginResult loginResult = await FacebookAuth.instance.login(
        permissions: const ['email', 'public_profile'],
      );

      if (loginResult.status == LoginStatus.cancelled) {
        throw const FacebookAuthCanceledException(
          'Facebook sign-in was canceled.',
        );
      }

      if (loginResult.status != LoginStatus.success ||
          loginResult.accessToken == null) {
        throw StateError(
          loginResult.message ??
              'Facebook sign-in failed (status: ${loginResult.status.name}).',
        );
      }

      final AccessToken accessToken = loginResult.accessToken!;
      final AuthCredential authCredential;
      if (accessToken is LimitedToken) {
        authCredential = OAuthProvider('facebook.com')
            .credential(idToken: accessToken.tokenString);
      } else {
        authCredential = FacebookAuthProvider.credential(
          accessToken.tokenString,
        );
      }

      debugPrint(
        '[AuthService] Signing into Firebase with Facebook credential...',
      );
      credential = await auth.signInWithCredential(authCredential);
      debugPrint(
        '[AuthService] Firebase credential sign-in success: uid=${credential.user?.uid}',
      );

      try {
        final userData = await FacebookAuth.instance.getUserData(
          fields: 'name,email,picture.width(400).height(400)',
        );
        facebookDisplayName = userData['name'] as String?;
        facebookEmail = userData['email'] as String?;
        final picture = userData['picture'];
        if (picture is Map) {
          final data = picture['data'];
          if (data is Map && data['url'] != null) {
            facebookPhotoUrl = data['url'] as String?;
          }
        }
      } catch (e) {
        debugPrint('[AuthService] Facebook graph user data notice: $e');
      }
    }

    final user = credential.user!;
    final resolvedPhoto = _resolvePhotoUrl(user, facebookPhotoUrl);
    final resolvedName = _resolveDisplayName(user, facebookDisplayName);
    final resolvedEmail = _resolveEmail(user, facebookEmail);

    if ((user.photoURL == null || user.photoURL!.isEmpty) &&
        resolvedPhoto != null &&
        resolvedPhoto.isNotEmpty) {
      try {
        await user.updatePhotoURL(resolvedPhoto);
      } catch (_) {}
    }
    if ((user.displayName == null || user.displayName!.isEmpty) &&
        resolvedName.isNotEmpty &&
        resolvedName != 'Seeker') {
      try {
        await user.updateDisplayName(resolvedName);
      } catch (_) {}
    }

    String? existingDisplayName;
    String? existingAvatarUrl;
    String? existingSeekerTitle;
    String? existingSpiritualIntent;
    String? existingGender;
    String? existingAge;
    String? existingOccupation;

    if (Firebase.apps.isNotEmpty) {
      try {
        final docRef = FirebaseFirestore.instance.collection('users').doc(user.uid);
        final existingDoc = await docRef.get();
        final existing = existingDoc.data();
        if (existing != null) {
          String? nonEmpty(String k) {
            final v = existing[k]?.toString().trim();
            return (v != null && v.isNotEmpty) ? v : null;
          }

          existingDisplayName = nonEmpty('displayName');
          existingAvatarUrl = nonEmpty('avatarUrl');
          existingSeekerTitle = nonEmpty('seekerTitle');
          existingSpiritualIntent = nonEmpty('spiritualIntent');
          existingGender = nonEmpty('gender');
          existingAge = nonEmpty('age');
          existingOccupation = nonEmpty('occupation');
        }
        await docRef.set({
          if (existingDisplayName == null) 'displayName': resolvedName,
          'email': resolvedEmail,
          if (existingAvatarUrl == null &&
              resolvedPhoto != null &&
              resolvedPhoto.isNotEmpty)
            'avatarUrl': resolvedPhoto,
          'isFacebookLinked': true,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (e) {
        debugPrint('Firestore sync error in facebook sign-in: $e');
      }
    }
    return model(
      user,
      avatarUrl: existingAvatarUrl ?? resolvedPhoto,
      displayName: existingDisplayName ?? resolvedName,
      email: resolvedEmail,
      seekerTitle: existingSeekerTitle,
      spiritualIntent: existingSpiritualIntent,
      gender: existingGender,
      age: existingAge,
      occupation: existingOccupation,
    )!;
  }

  @override
  Future<void> signOut() async {
    try {
      if (!kIsWeb) {
        await GoogleSignIn.instance.signOut();
      }
    } catch (_) {}
    try {
      await FacebookAuth.instance.logOut();
    } catch (_) {}
    await auth.signOut();
  }

  Future<void> _purgeCloudUserData(String uid) async {
    if (Firebase.apps.isEmpty) return;
    final db = FirebaseFirestore.instance;
    final refs = <DocumentReference<Map<String, dynamic>>>[
      db.collection('users').doc(uid).collection('userData').doc('sync'),
      db.collection('users').doc(uid),
      db.collection('sanghaMembers').doc(uid),
      db.collection('sanghaProfiles').doc(uid),
    ];
    for (final ref in refs) {
      try {
        await ref.delete().timeout(const Duration(seconds: 6));
      } catch (e) {
        debugPrint('[AuthService] Account purge notice for ${ref.path}: $e');
      }
    }
  }

  @override
  Future<void> deleteAccount({String? password}) async {
    final user = auth.currentUser;
    if (user == null) return;
    final cleanPassword = password?.trim() ?? '';
    if (cleanPassword.isNotEmpty && user.email != null) {
      await user.reauthenticateWithCredential(
        EmailAuthProvider.credential(
          email: user.email!,
          password: cleanPassword,
        ),
      );
    } else {
      final lastSignIn = user.metadata.lastSignInTime;
      final isRecent =
          lastSignIn != null &&
          DateTime.now().toUtc().difference(lastSignIn.toUtc()) <
              const Duration(minutes: 4);
      if (!isRecent) {
        final hasGoogle = user.providerData.any(
          (p) => p.providerId == 'google.com',
        );
        if (hasGoogle && !kIsWeb) {
          await (_googleInitialization ??= GoogleSignIn.instance.initialize(
            serverClientId: serverClientId,
          ));
          final account = await GoogleSignIn.instance.authenticate();
          final gAuth = account.authentication;
          await user.reauthenticateWithCredential(
            GoogleAuthProvider.credential(idToken: gAuth.idToken),
          );
        } else {
          throw FirebaseAuthException(
            code: 'requires-recent-login',
            message:
                'Please confirm your password or sign in again before permanently deleting your account.',
          );
        }
      }
    }
    await _purgeCloudUserData(user.uid);
    await user.delete();
    try {
      if (!kIsWeb) {
        await GoogleSignIn.instance.signOut();
      }
    } catch (_) {}
    try {
      await FacebookAuth.instance.logOut();
    } catch (_) {}
  }

  @override
  Future<void> updateName(String name) async {
    await auth.currentUser?.updateDisplayName(name);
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
    final user = auth.currentUser;
    if (user != null) {
      if (displayName != null && displayName.trim().isNotEmpty) {
        await user.updateDisplayName(displayName.trim());
      }
      if (avatarUrl != null && avatarUrl.startsWith('http')) {
        try {
          await user.updatePhotoURL(avatarUrl);
        } catch (_) {}
      }
      if (Firebase.apps.isNotEmpty) {
        try {
          final Map<String, dynamic> data = {
            if (displayName != null) 'displayName': displayName.trim(),
            'avatarUrl': ?avatarUrl,
            if (seekerTitle != null) 'seekerTitle': seekerTitle.trim(),
            if (spiritualIntent != null)
              'spiritualIntent': spiritualIntent.trim(),
            'gender': ?gender,
            if (age != null) 'age': age.trim(),
            if (occupation != null) 'occupation': occupation.trim(),
            'updatedAt': FieldValue.serverTimestamp(),
          };
          if (data.isNotEmpty) {
            await FirebaseFirestore.instance
                .collection('users')
                .doc(user.uid)
                .set(data, SetOptions(merge: true));
          }
        } catch (e) {
          debugPrint('Firestore updateProfile error: $e');
        }
      }
    }
  }
}

class AuthService extends ChangeNotifier {
  AuthService({this.prefs, this.identity});
  final SharedPreferencesAsync? prefs;
  IdentityProvider? identity;
  StreamSubscription<UserModel?>? _subscription;
  UserModel? _currentUser;
  UserModel? _cachedAuthenticatedUser;
  bool _initialized = false;
  Map<String, String> _localProfileMeta = {};

  static const String _kCachedUserKey =
      'atmadipa_last_authenticated_user_profile';

  static bool isPictureData(String? url) {
    if (url == null || url.trim().isEmpty) return false;
    final u = url.trim();
    if (u.startsWith('http://') || u.startsWith('https://')) return true;
    if (u.startsWith('data:image')) return true;
    if (!u.startsWith('preset:')) {
      return File(u).existsSync() || u.contains('/') || u.contains('\\');
    }
    return false;
  }

  UserModel? get currentUser {
    final base =
        identity?.currentUser ??
        (_currentUser?.isAnonymous == true ? _currentUser : null) ??
        _cachedAuthenticatedUser;
    if (base == null) return null;

    final metaAvatar = _localProfileMeta['avatarUrl'];
    final baseAvatar = base.avatarUrl;
    final cachedData = _localProfileMeta['cachedAvatarData'];
    final cachedPath = _localProfileMeta['cachedAvatarPath'];

    String? effectiveAvatar;
    if (metaAvatar != null && metaAvatar.startsWith('preset:')) {
      effectiveAvatar = metaAvatar;
    } else if (isPictureData(metaAvatar)) {
      effectiveAvatar = metaAvatar;
    } else if (isPictureData(baseAvatar)) {
      effectiveAvatar = baseAvatar;
    } else if (cachedPath != null &&
        cachedPath.isNotEmpty &&
        File(cachedPath).existsSync()) {
      effectiveAvatar = cachedPath;
    } else if (cachedData != null && cachedData.startsWith('data:image')) {
      effectiveAvatar = cachedData;
    } else if (metaAvatar != null && metaAvatar.isNotEmpty) {
      effectiveAvatar = metaAvatar;
    } else {
      effectiveAvatar = baseAvatar;
    }

    if (effectiveAvatar != null && effectiveAvatar.startsWith('http')) {
      if (cachedPath != null &&
          cachedPath.isNotEmpty &&
          File(cachedPath).existsSync()) {
        effectiveAvatar = cachedPath;
      } else if (cachedData != null && cachedData.startsWith('data:image')) {
        effectiveAvatar = cachedData;
      }
    }

    return base.copyWith(
      displayName: _localProfileMeta['displayName']?.isNotEmpty == true
          ? _localProfileMeta['displayName']
          : base.displayName,
      email: _localProfileMeta['email']?.isNotEmpty == true
          ? _localProfileMeta['email']
          : base.email,
      avatarUrl: effectiveAvatar,
      seekerTitle: _localProfileMeta['seekerTitle'] ?? base.seekerTitle,
      spiritualIntent:
          _localProfileMeta['spiritualIntent'] ?? base.spiritualIntent,
      gender: _localProfileMeta['gender'] ?? base.gender,
      age: _localProfileMeta['age'] ?? base.age,
      occupation: _localProfileMeta['occupation'] ?? base.occupation,
    );
  }

  /// Returns the Google/network photo URL if the signed-in account has one.
  String? get googlePhotoUrl {
    final netPhoto = identity?.currentUser?.avatarUrl;
    if (netPhoto != null && netPhoto.startsWith('http')) return netPhoto;
    final cachedSource = _localProfileMeta['cachedAvatarSource'];
    if (cachedSource != null && cachedSource.startsWith('http')) {
      return cachedSource;
    }
    return null;
  }

  /// Returns the Facebook/network photo URL if the signed-in account has one.
  String? get facebookPhotoUrl {
    if (!isFacebookLinked) return null;
    final netPhoto = identity?.currentUser?.avatarUrl;
    if (netPhoto != null && netPhoto.startsWith('http')) return netPhoto;
    final cachedSource = _localProfileMeta['cachedAvatarSource'];
    if (cachedSource != null && cachedSource.startsWith('http')) {
      return cachedSource;
    }
    return null;
  }

  bool get isGoogleLinked =>
      _localProfileMeta['isGoogleLinked'] == 'true' ||
      (identity?.currentUser?.email.endsWith('@gmail.com') ?? false);

  bool get isFacebookLinked =>
      _localProfileMeta['isFacebookLinked'] == 'true' ||
      (_localProfileMeta['cachedAvatarSource']?.contains('facebook.com') ??
          false) ||
      (identity?.currentUser?.avatarUrl?.contains('facebook.com') ?? false);

  bool get isInitialized => _initialized;
  bool get isAuthenticated =>
      (identity?.currentUser != null && !identity!.currentUser!.isAnonymous) ||
      (_currentUser != null && !_currentUser!.isAnonymous) ||
      (_cachedAuthenticatedUser != null &&
          !_cachedAuthenticatedUser!.isAnonymous);
  bool get isGuest => !isAuthenticated;

  Future<void> _saveCachedUser(UserModel user) async {
    if (user.isAnonymous) return;
    try {
      _cachedAuthenticatedUser = user;
      await prefs?.setString(_kCachedUserKey, jsonEncode(user.toJson()));
    } catch (_) {}
  }

  Future<UserModel?> _loadCachedUser() async {
    try {
      final raw = await prefs?.getString(_kCachedUserKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          return UserModel.fromJson(decoded);
        } else if (decoded is Map) {
          return UserModel.fromJson(Map<String, dynamic>.from(decoded));
        }
      }
    } catch (_) {}
    return null;
  }

  Future<void> _clearCachedUser() async {
    try {
      _cachedAuthenticatedUser = null;
      await prefs?.remove(_kCachedUserKey);
    } catch (_) {}
  }

  Future<void> _cacheNetworkAvatar(String uid, String url) async {
    if (!url.startsWith('http')) return;
    if (_localProfileMeta['cachedAvatarSource'] == url &&
        ((_localProfileMeta['cachedAvatarPath'] != null &&
                File(_localProfileMeta['cachedAvatarPath']!).existsSync()) ||
            (_localProfileMeta['cachedAvatarData']?.startsWith('data:image') ??
                false))) {
      return;
    }
    try {
      final response = await http
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 8));
      if (response.statusCode == 200 && response.bodyBytes.isNotEmpty) {
        final contentType =
            response.headers['content-type']?.split(';').first.trim() ??
            'image/jpeg';
        final mime = contentType.startsWith('image/')
            ? contentType
            : 'image/jpeg';
        final dataUri = 'data:$mime;base64,${base64Encode(response.bodyBytes)}';
        _localProfileMeta['cachedAvatarSource'] = url;
        _localProfileMeta['cachedAvatarData'] = dataUri;

        try {
          final dir = await getApplicationDocumentsDirectory();
          final file = File('${dir.path}/avatar_cached_$uid.jpg');
          await file.writeAsBytes(response.bodyBytes);
          _localProfileMeta['cachedAvatarPath'] = file.path;
        } catch (_) {}

        await _saveProfileMeta(uid);
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Offline avatar cache notice: $e');
    }
  }

  Future<void> _loadProfileMeta(String uid) async {
    final existingInMemory = Map<String, String>.from(_localProfileMeta);
    _localProfileMeta = {};
    try {
      final raw = await prefs?.getString('atmadipa_profile_meta_$uid');
      if (raw != null) {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          _localProfileMeta = decoded.map(
            (k, v) => MapEntry(k.toString(), v?.toString() ?? ''),
          );
        }
      } else {
        _localProfileMeta = existingInMemory;
      }
    } catch (_) {
      _localProfileMeta = existingInMemory;
    }

    bool updated = false;
    final idUser = identity?.currentUser;
    if (idUser != null && !idUser.isAnonymous) {
      if (idUser.displayName.isNotEmpty &&
          idUser.displayName != 'Seeker' &&
          (_localProfileMeta['displayName'] == null ||
              _localProfileMeta['displayName']!.isEmpty ||
              _localProfileMeta['displayName'] == 'Guest Seeker' ||
              _localProfileMeta['displayName'] == 'Seeker')) {
        _localProfileMeta['displayName'] = idUser.displayName;
        updated = true;
      }
      if (idUser.email.isNotEmpty &&
          (_localProfileMeta['email'] == null ||
              _localProfileMeta['email']!.isEmpty)) {
        _localProfileMeta['email'] = idUser.email;
        updated = true;
      }
      if (idUser.seekerTitle != null &&
          idUser.seekerTitle!.isNotEmpty &&
          (_localProfileMeta['seekerTitle'] == null ||
              _localProfileMeta['seekerTitle']!.isEmpty)) {
        _localProfileMeta['seekerTitle'] = idUser.seekerTitle!;
        updated = true;
      }
      if (idUser.spiritualIntent != null &&
          idUser.spiritualIntent!.isNotEmpty &&
          (_localProfileMeta['spiritualIntent'] == null ||
              _localProfileMeta['spiritualIntent']!.isEmpty)) {
        _localProfileMeta['spiritualIntent'] = idUser.spiritualIntent!;
        updated = true;
      }
      if (idUser.gender != null &&
          idUser.gender!.isNotEmpty &&
          (_localProfileMeta['gender'] == null ||
              _localProfileMeta['gender']!.isEmpty)) {
        _localProfileMeta['gender'] = idUser.gender!;
        updated = true;
      }
      if (idUser.age != null &&
          idUser.age!.isNotEmpty &&
          (_localProfileMeta['age'] == null ||
              _localProfileMeta['age']!.isEmpty)) {
        _localProfileMeta['age'] = idUser.age!;
        updated = true;
      }
      if (idUser.occupation != null &&
          idUser.occupation!.isNotEmpty &&
          (_localProfileMeta['occupation'] == null ||
              _localProfileMeta['occupation']!.isEmpty)) {
        _localProfileMeta['occupation'] = idUser.occupation!;
        updated = true;
      }
    }

    if (uid != 'guest' && Firebase.apps.isNotEmpty) {
      try {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .get();
        if (doc.exists && doc.data() != null) {
          final data = doc.data()!;
          for (final key in [
            'displayName',
            'avatarUrl',
            'seekerTitle',
            'spiritualIntent',
            'gender',
            'age',
            'occupation',
            'isGoogleLinked',
            'isFacebookLinked',
          ]) {
            final val = data[key]?.toString();
            if (val != null && val.isNotEmpty) {
              if (key == 'avatarUrl') {
                final localAvatar = _localProfileMeta['avatarUrl'] ?? '';
                if (localAvatar.isEmpty ||
                    (localAvatar != val &&
                        (val.startsWith('preset:') || isPictureData(val)))) {
                  _localProfileMeta['avatarUrl'] = val;
                  if (val.startsWith('preset:')) {
                    _localProfileMeta.remove('cachedAvatarData');
                    _localProfileMeta.remove('cachedAvatarPath');
                  } else if (val.startsWith('data:image')) {
                    _localProfileMeta['cachedAvatarData'] = val;
                    _localProfileMeta.remove('cachedAvatarPath');
                  }
                  updated = true;
                }
              } else if (!_localProfileMeta.containsKey(key) ||
                  _localProfileMeta[key]!.isEmpty) {
                _localProfileMeta[key] = val;
                updated = true;
              }
            }
          }
        }
      } catch (e) {
        debugPrint('Firestore fetch profile meta: $e');
      }
    }

    final firebasePhoto = identity?.currentUser?.avatarUrl;
    final currentAvatar = _localProfileMeta['avatarUrl'];
    if (isPictureData(firebasePhoto) &&
        (currentAvatar == null || currentAvatar.isEmpty)) {
      _localProfileMeta['avatarUrl'] = firebasePhoto!;
      updated = true;
    }

    if (updated) {
      await _saveProfileMeta(uid);
    }

    final activeAvatar = _localProfileMeta['avatarUrl'] ?? firebasePhoto;
    if (activeAvatar != null && activeAvatar.startsWith('http')) {
      unawaited(_cacheNetworkAvatar(uid, activeAvatar));
    }
  }

  Future<void> _saveProfileMeta(String uid) async {
    try {
      await prefs?.setString(
        'atmadipa_profile_meta_$uid',
        jsonEncode(_localProfileMeta),
      );
    } catch (_) {}
  }

  Future<void> init() async {
    if (_initialized) return;
    try {
      await prefs?.remove('atmadipa_mock_cloud_users_v1');
      await prefs?.remove('atmadipa_auth_session_v1');
    } catch (error) {
      debugPrint('Legacy authentication cache cleanup deferred: $error');
    }
    if (identity == null && Firebase.apps.isNotEmpty) {
      identity = FirebaseIdentityProvider(FirebaseAuth.instance);
    }
    _currentUser = identity?.currentUser;
    if (_currentUser == null) {
      final cached = await _loadCachedUser();
      if (cached != null) {
        _currentUser = cached;
        _cachedAuthenticatedUser = cached;
      }
    } else if (!_currentUser!.isAnonymous) {
      final cached = await _loadCachedUser();
      if (cached != null &&
          isPictureData(cached.avatarUrl) &&
          !isPictureData(_currentUser!.avatarUrl)) {
        _currentUser = _currentUser!.copyWith(avatarUrl: cached.avatarUrl);
      }
      await _saveCachedUser(_currentUser!);
    }

    final activeId = _currentUser?.id ?? identity?.currentUser?.id ?? 'guest';
    await _loadProfileMeta(activeId);

    _subscription = identity?.changes.listen((user) async {
      if (user != null && !user.isAnonymous) {
        if (!isPictureData(user.avatarUrl)) {
          final existing = _localProfileMeta['avatarUrl'];
          if (isPictureData(existing)) {
            user = user.copyWith(avatarUrl: existing);
          }
        }
        _currentUser = user;
        await _saveCachedUser(user);
        await _loadProfileMeta(user.id);
      } else {
        _currentUser = user;
      }
      notifyListeners();
    });
    _initialized = true;
    notifyListeners();
  }

  Future<AuthResult> _perform(
    Future<UserModel> Function(IdentityProvider) action,
  ) async {
    try {
      await init();
      if (identity == null) {
        return AuthResult.failure(
          'Sign-in is unavailable. Continue offline or configure Firebase Authentication.',
        );
      }
      _currentUser = await action(identity!);
      await _loadProfileMeta(_currentUser!.id);
      notifyListeners();
      return AuthResult.success(currentUser!);
    } on FirebaseAuthException catch (error) {
      debugPrint(
        'FirebaseAuthException during auth: ${error.code} - ${error.message}',
      );
      return AuthResult.failure(switch (error.code) {
        'network-request-failed' => 'Unable to connect to Firebase. Check internet connection and try again.',
        'email-already-in-use' => 'An account with this email already exists.',
        'weak-password' => 'Choose a stronger password.',
        'too-many-requests' => 'Too many attempts. Try again later.',
        'operation-not-allowed' => 'Social Sign-In is not enabled in Firebase Console. Please verify Authentication > Sign-in method.',
        'account-exists-with-different-credential' => 'An account already exists with this email address under a different sign-in method. Sign in with your original method to link accounts.',
        'invalid-credential' => 'Sign-in failed. Check your credentials and try again (or verify debug SHA-1 fingerprint EB:B3:59:2A:1D:B2:6D:E7:AE:8F:A6:FB:EF:8E:BF:28:C9:A8:53:E7 in Firebase Console).',
        _ =>
          error.message ??
              'Sign-in failed. Check your credentials and try again.',
      });
    } on FacebookAuthCanceledException catch (error) {
      debugPrint('FacebookAuthCanceledException during auth: ${error.message}');
      return AuthResult.canceled(error.message);
    } on GoogleSignInException catch (error) {
      debugPrint(
        'GoogleSignInException during auth: code=${error.code}, description=${error.description}, details=${error.details}',
      );
      if (error.code == GoogleSignInExceptionCode.canceled) {
        final desc = error.description;
        final hasRealDiagnostic =
            desc != null &&
            desc.trim().isNotEmpty &&
            !desc.toLowerCase().contains('user canceled') &&
            !desc.toLowerCase().contains('user cancelled');
        return AuthResult.canceled(
          hasRealDiagnostic
              ? 'Google Sign-In failed ($desc). Check internet connection and verify SHA-1 in Firebase Console.'
              : 'Google sign-in was canceled or could not reach Google Play services. Check your connection.',
        );
      }
      return AuthResult.failure(switch (error.code) {
        GoogleSignInExceptionCode.clientConfigurationError ||
        GoogleSignInExceptionCode.providerConfigurationError => 'Google Sign-In configuration error: Ensure SHA-1 fingerprint (EB:B3:59:2A:1D:B2:6D:E7:AE:8F:A6:FB:EF:8E:BF:28:C9:A8:53:E7) is added to your Android app in Firebase Console and download the updated google-services.json.',
        _ => error.description ?? 'Google sign-in failed (${error.code.name}).',
      });
    } on StateError catch (error) {
      debugPrint('StateError during auth: $error');
      return AuthResult.failure(error.message);
    } on PlatformException catch (error) {
      debugPrint(
        'PlatformException during auth: ${error.code} - ${error.message} - ${error.details}',
      );
      final msg = error.message ?? '';
      if (msg.contains('10') || error.code.contains('10')) {
        return AuthResult.failure(
          'Developer Error (ApiException 10): SHA-1 fingerprint (EB:B3:59:2A:1D:B2:6D:E7:AE:8F:A6:FB:EF:8E:BF:28:C9:A8:53:E7) must be added to your Android app in Firebase Console.',
        );
      }
      if (msg.contains('12500') || error.code.contains('12500')) {
        return AuthResult.failure(
          'Sign-In Failed (ApiException 12500): Google Sign-In is not enabled or OAuth Consent Screen is incomplete in Google Cloud.',
        );
      }
      return AuthResult.failure(
        'Sign-in failed: ${error.message ?? error.code}',
      );
    } catch (error, stackTrace) {
      debugPrint('Unexpected auth failure: $error\n$stackTrace');
      return AuthResult.failure('Sign-in failed: $error');
    }
  }

  Future<AuthResult> signIn({required String email, required String password}) {
    if (!email.trim().contains('@')) {
      return Future.value(
        AuthResult.failure('Please enter a valid email address.'),
      );
    }
    if (password.length < 6) {
      return Future.value(
        AuthResult.failure('Password must be at least 6 characters.'),
      );
    }
    return _perform((id) => id.signIn(email.trim(), password));
  }

  Future<AuthResult> signUp({
    required String email,
    required String password,
    required String displayName,
    String? avatarUrl,
    String? seekerTitle,
    String? spiritualIntent,
    String? gender,
    String? age,
    String? occupation,
  }) {
    if (displayName.trim().isEmpty) {
      return Future.value(AuthResult.failure('Please enter your name.'));
    }
    if (!email.trim().contains('@')) {
      return Future.value(
        AuthResult.failure('Please enter a valid email address.'),
      );
    }
    if (password.length < 6) {
      return Future.value(
        AuthResult.failure('Password must be at least 6 characters.'),
      );
    }
    return _perform((id) async {
      final user = await id.signUp(
        email.trim(),
        password,
        displayName.trim(),
        avatarUrl: avatarUrl,
        seekerTitle: seekerTitle,
        spiritualIntent: spiritualIntent,
        gender: gender,
        age: age,
        occupation: occupation,
      );
      if (avatarUrl != null) _localProfileMeta['avatarUrl'] = avatarUrl;
      if (seekerTitle != null) _localProfileMeta['seekerTitle'] = seekerTitle;
      if (spiritualIntent != null) {
        _localProfileMeta['spiritualIntent'] = spiritualIntent;
      }
      if (gender != null) _localProfileMeta['gender'] = gender;
      if (age != null) _localProfileMeta['age'] = age;
      if (occupation != null) _localProfileMeta['occupation'] = occupation;
      await _saveProfileMeta(user.id);
      await _saveCachedUser(user);
      return user.copyWith(
        avatarUrl: avatarUrl,
        seekerTitle: seekerTitle,
        spiritualIntent: spiritualIntent,
        gender: gender,
        age: age,
        occupation: occupation,
      );
    });
  }

  Future<AuthResult> signInWithGoogle({
    String? googleEmail,
    String? googleDisplayName,
    String? googlePhotoUrl,
  }) => _perform((id) async {
    final user = await id.google();
    var photo = user.avatarUrl ?? googlePhotoUrl;
    if (photo != null && photo.contains('=s96-c')) {
      photo = photo.replaceAll('=s96-c', '=s400-c');
    }
    _localProfileMeta['isGoogleLinked'] = 'true';
    if (user.displayName.isNotEmpty && user.displayName != 'Seeker') {
      _localProfileMeta['displayName'] = user.displayName;
    } else if (googleDisplayName != null && googleDisplayName.isNotEmpty) {
      _localProfileMeta['displayName'] = googleDisplayName;
    }
    if (user.email.isNotEmpty) {
      _localProfileMeta['email'] = user.email;
    } else if (googleEmail != null && googleEmail.isNotEmpty) {
      _localProfileMeta['email'] = googleEmail;
    }
    if (user.seekerTitle != null && user.seekerTitle!.isNotEmpty) {
      _localProfileMeta['seekerTitle'] = user.seekerTitle!;
    }
    if (user.spiritualIntent != null && user.spiritualIntent!.isNotEmpty) {
      _localProfileMeta['spiritualIntent'] = user.spiritualIntent!;
    }
    if (user.gender != null && user.gender!.isNotEmpty) {
      _localProfileMeta['gender'] = user.gender!;
    }
    if (user.age != null && user.age!.isNotEmpty) {
      _localProfileMeta['age'] = user.age!;
    }
    if (user.occupation != null && user.occupation!.isNotEmpty) {
      _localProfileMeta['occupation'] = user.occupation!;
    }
    if (photo != null && photo.isNotEmpty) {
      _localProfileMeta['avatarUrl'] = photo;
      if (photo.startsWith('http')) {
        unawaited(_cacheNetworkAvatar(user.id, photo));
      }
    }
    final effectiveUser = user.copyWith(
      avatarUrl: photo ?? _localProfileMeta['avatarUrl'] ?? user.avatarUrl,
      displayName: _localProfileMeta['displayName'] ?? user.displayName,
      email: _localProfileMeta['email'] ?? user.email,
      seekerTitle: _localProfileMeta['seekerTitle'] ?? user.seekerTitle,
      spiritualIntent:
          _localProfileMeta['spiritualIntent'] ?? user.spiritualIntent,
      gender: _localProfileMeta['gender'] ?? user.gender,
      age: _localProfileMeta['age'] ?? user.age,
      occupation: _localProfileMeta['occupation'] ?? user.occupation,
    );
    await _saveProfileMeta(user.id);
    await _saveCachedUser(effectiveUser);
    return effectiveUser;
  });

  Future<AuthResult> signInWithFacebook({
    String? facebookEmail,
    String? facebookDisplayName,
    String? facebookPhotoUrl,
  }) => _perform((id) async {
    final user = await id.facebook();
    var photo = user.avatarUrl ?? facebookPhotoUrl;
    _localProfileMeta['isFacebookLinked'] = 'true';
    if (user.displayName.isNotEmpty && user.displayName != 'Seeker') {
      _localProfileMeta['displayName'] = user.displayName;
    } else if (facebookDisplayName != null && facebookDisplayName.isNotEmpty) {
      _localProfileMeta['displayName'] = facebookDisplayName;
    }
    if (user.email.isNotEmpty) {
      _localProfileMeta['email'] = user.email;
    } else if (facebookEmail != null && facebookEmail.isNotEmpty) {
      _localProfileMeta['email'] = facebookEmail;
    }
    if (user.seekerTitle != null && user.seekerTitle!.isNotEmpty) {
      _localProfileMeta['seekerTitle'] = user.seekerTitle!;
    }
    if (user.spiritualIntent != null && user.spiritualIntent!.isNotEmpty) {
      _localProfileMeta['spiritualIntent'] = user.spiritualIntent!;
    }
    if (user.gender != null && user.gender!.isNotEmpty) {
      _localProfileMeta['gender'] = user.gender!;
    }
    if (user.age != null && user.age!.isNotEmpty) {
      _localProfileMeta['age'] = user.age!;
    }
    if (user.occupation != null && user.occupation!.isNotEmpty) {
      _localProfileMeta['occupation'] = user.occupation!;
    }
    if (photo != null && photo.isNotEmpty) {
      _localProfileMeta['avatarUrl'] = photo;
      if (photo.startsWith('http')) {
        unawaited(_cacheNetworkAvatar(user.id, photo));
      }
    }
    final effectiveUser = user.copyWith(
      avatarUrl: photo ?? _localProfileMeta['avatarUrl'] ?? user.avatarUrl,
      displayName: _localProfileMeta['displayName'] ?? user.displayName,
      email: _localProfileMeta['email'] ?? user.email,
      seekerTitle: _localProfileMeta['seekerTitle'] ?? user.seekerTitle,
      spiritualIntent:
          _localProfileMeta['spiritualIntent'] ?? user.spiritualIntent,
      gender: _localProfileMeta['gender'] ?? user.gender,
      age: _localProfileMeta['age'] ?? user.age,
      occupation: _localProfileMeta['occupation'] ?? user.occupation,
    );
    await _saveProfileMeta(user.id);
    await _saveCachedUser(effectiveUser);
    return effectiveUser;
  });

  Future<void> continueAsGuest() async {
    await _clearCachedUser();
    await identity?.signOut();
    await _loadProfileMeta('guest');
    _currentUser = UserModel.guest().copyWith(
      avatarUrl: _localProfileMeta['avatarUrl'],
      seekerTitle: _localProfileMeta['seekerTitle'],
      spiritualIntent: _localProfileMeta['spiritualIntent'],
      gender: _localProfileMeta['gender'],
      age: _localProfileMeta['age'],
      occupation: _localProfileMeta['occupation'],
    );
    notifyListeners();
  }

  Future<void> signOut() async {
    await _clearCachedUser();
    await identity?.signOut();
    _currentUser = null;
    notifyListeners();
  }

  Future<void> deleteAccount({String? password}) async {
    final deletedUid = _currentUser?.id;
    await identity?.deleteAccount(password: password);
    await _clearCachedUser();
    _localProfileMeta.clear();
    if (deletedUid != null && deletedUid.isNotEmpty) {
      try {
        await SharedPreferencesAsync().remove('atmadipa_profile_$deletedUid');
      } catch (_) {}
    }
    _currentUser = null;
    notifyListeners();
  }

  Future<void> updateProfile({
    String? displayName,
    String? avatarUrl,
    String? seekerTitle,
    String? spiritualIntent,
    String? gender,
    String? age,
    String? occupation,
  }) async {
    await init();
    if (displayName != null && displayName.trim().isNotEmpty) {
      await identity?.updateName(displayName.trim());
      _localProfileMeta['displayName'] = displayName.trim();
    }
    await identity?.updateProfile(
      displayName: displayName?.trim(),
      avatarUrl: avatarUrl,
      seekerTitle: seekerTitle?.trim(),
      spiritualIntent: spiritualIntent?.trim(),
      gender: gender,
      age: age?.trim(),
      occupation: occupation?.trim(),
    );
    if (avatarUrl != null) {
      _localProfileMeta['avatarUrl'] = avatarUrl;
      if (avatarUrl.startsWith('preset:')) {
        _localProfileMeta.remove('cachedAvatarData');
        _localProfileMeta.remove('cachedAvatarPath');
      } else if (avatarUrl.startsWith('data:image')) {
        _localProfileMeta['cachedAvatarData'] = avatarUrl;
        _localProfileMeta.remove('cachedAvatarPath');
      } else if (avatarUrl.startsWith('http')) {
        if (_localProfileMeta['cachedAvatarSource'] != avatarUrl) {
          _localProfileMeta.remove('cachedAvatarPath');
          _localProfileMeta.remove('cachedAvatarData');
        }
      } else {
        _localProfileMeta['cachedAvatarPath'] = avatarUrl;
        _localProfileMeta.remove('cachedAvatarData');
      }
    }
    if (seekerTitle != null) {
      _localProfileMeta['seekerTitle'] = seekerTitle.trim();
    }
    if (spiritualIntent != null) {
      _localProfileMeta['spiritualIntent'] = spiritualIntent.trim();
    }
    if (gender != null) {
      _localProfileMeta['gender'] = gender;
    }
    if (age != null) {
      _localProfileMeta['age'] = age.trim();
    }
    if (occupation != null) {
      _localProfileMeta['occupation'] = occupation.trim();
    }

    final uid = currentUser?.id ?? 'guest';
    await _saveProfileMeta(uid);
    if (avatarUrl != null && avatarUrl.startsWith('http')) {
      unawaited(_cacheNetworkAvatar(uid, avatarUrl));
    }

    if (_currentUser != null) {
      _currentUser = _currentUser!.copyWith(
        displayName: displayName?.trim(),
        avatarUrl: avatarUrl ?? _currentUser!.avatarUrl,
        seekerTitle: seekerTitle?.trim(),
        spiritualIntent: spiritualIntent?.trim(),
        gender: gender,
        age: age?.trim(),
        occupation: occupation?.trim(),
      );
    } else if (identity?.currentUser == null) {
      _currentUser = UserModel.guest().copyWith(
        displayName:
            displayName?.trim() ??
            _localProfileMeta['displayName'] ??
            'Guest Seeker',
        avatarUrl: avatarUrl ?? _localProfileMeta['avatarUrl'],
        seekerTitle: seekerTitle?.trim() ?? _localProfileMeta['seekerTitle'],
        spiritualIntent:
            spiritualIntent?.trim() ?? _localProfileMeta['spiritualIntent'],
        gender: gender ?? _localProfileMeta['gender'],
        age: age?.trim() ?? _localProfileMeta['age'],
        occupation: occupation?.trim() ?? _localProfileMeta['occupation'],
      );
    }

    if (isAuthenticated && currentUser != null) {
      await _saveCachedUser(currentUser!);
    }
    notifyListeners();
  }

  Future<void> updateDisplayName(String newName) async {
    if (newName.trim().isEmpty) return;
    await updateProfile(displayName: newName.trim());
  }

  /// Resets custom profile metadata (seeker title, spiritual intent, age,
  /// occupation, gender, custom avatar, and guest moniker) back to defaults.
  Future<void> resetProfileToDefaults() async {
    await init();
    final uid = currentUser?.id ?? 'guest';
    _localProfileMeta.remove('seekerTitle');
    _localProfileMeta.remove('spiritualIntent');
    _localProfileMeta.remove('gender');
    _localProfileMeta.remove('age');
    _localProfileMeta.remove('occupation');
    _localProfileMeta.remove('cachedAvatarData');
    _localProfileMeta.remove('cachedAvatarPath');
    final idAvatar = identity?.currentUser?.avatarUrl;
    if (idAvatar != null && idAvatar.isNotEmpty) {
      _localProfileMeta['avatarUrl'] = idAvatar;
    } else {
      _localProfileMeta.remove('avatarUrl');
    }
    if (!isAuthenticated) {
      _localProfileMeta['displayName'] = 'Guest Seeker';
      _currentUser = UserModel.guest();
    } else {
      final defaultName = identity?.currentUser?.displayName ?? 'Seeker';
      _localProfileMeta['displayName'] = defaultName;
      await identity?.updateProfile(
        displayName: defaultName,
        avatarUrl: idAvatar ?? '',
        seekerTitle: '',
        spiritualIntent: '',
        gender: '',
        age: '',
        occupation: '',
      );
      if (_currentUser != null) {
        _currentUser = UserModel(
          id: _currentUser!.id,
          email: _currentUser!.email,
          displayName: defaultName,
          isAnonymous: _currentUser!.isAnonymous,
          createdAt: _currentUser!.createdAt,
          avatarUrl: idAvatar,
        );
        await _saveCachedUser(_currentUser!);
      }
    }
    await _saveProfileMeta(uid);
    notifyListeners();
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    super.dispose();
  }
}
