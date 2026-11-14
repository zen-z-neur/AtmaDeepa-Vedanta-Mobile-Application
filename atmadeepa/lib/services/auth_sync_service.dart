import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../firebase_options.dart';

/// Compatibility facade. Authentication belongs to AuthService, and private
/// sync belongs to CloudSyncService. No second bookmarks document is written.
class AuthSyncService {
  AuthSyncService._();
  static final instance = AuthSyncService._();
  bool get isInitialized => Firebase.apps.isNotEmpty;
  User? get currentUser =>
      isInitialized ? FirebaseAuth.instance.currentUser : null;
  bool get isLoggedIn => currentUser != null && !currentUser!.isAnonymous;
  bool get isGuest => !isLoggedIn;
  Future<void> initialize() async {
    if (!isInitialized) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
  }

  Stream<User?> authStateChanges() => isInitialized
      ? FirebaseAuth.instance.authStateChanges()
      : const Stream.empty();
  @Deprecated(
    'Use CloudSyncService with authenticated ownership and deletion-aware merge.',
  )
  Future<Set<String>> syncBookmarks(Set<String> localBookmarks) =>
      throw UnsupportedError('Use CloudSyncService.syncUserData.');
}
