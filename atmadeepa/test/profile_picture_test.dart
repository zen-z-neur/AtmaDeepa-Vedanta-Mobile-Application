import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:atmadeepa/services/auth_service.dart';
import 'package:atmadeepa/widgets/seeker_avatar.dart';

import 'helpers/backend_fakes.dart';

class CustomGoogleIdentity extends TestIdentity {
  CustomGoogleIdentity({UserModel? initialUser}) {
    currentUser = initialUser;
  }

  @override
  Future<UserModel> google() async {
    currentUser = UserModel(
      id: 'google-user-123',
      email: 'seeker@gmail.com',
      displayName: 'Google Seeker',
      isAnonymous: false,
      createdAt: DateTime(2025, 1, 1),
      avatarUrl: 'https://lh3.googleusercontent.com/a/google-avatar=s96-c',
    );
    return currentUser!;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Profile Picture Availability & No Emblem Fallback Tests', () {
    testWidgets(
      'SeekerAvatar renders clean profile avatar with initials when no picture data is available',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: SeekerAvatar(
                displayName: 'Swami Vivekananda',
                avatarUrl: null,
                fallbackToEmblem: false,
              ),
            ),
          ),
        );

        // Must display initials "SV"
        expect(find.text('SV'), findsOneWidget);
        // Must NOT show any sacred emblems (e.g. ॐ) or meditation emojis (🧘)
        expect(find.text('ॐ'), findsNothing);
        expect(find.text('🧘'), findsNothing);
        expect(find.text('🧘‍♂️'), findsNothing);
        expect(find.text('🧘‍♀️'), findsNothing);
      },
    );

    testWidgets(
      'SeekerAvatar renders person icon when display name has no initials and no picture data',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: SeekerAvatar(
                displayName: 'Seeker',
                avatarUrl: null,
                fallbackToEmblem: false,
              ),
            ),
          ),
        );

        // Must show person icon
        expect(find.byIcon(Icons.person_rounded), findsOneWidget);
        // Must NOT show any sacred emblems or meditation emojis
        expect(find.text('ॐ'), findsNothing);
        expect(find.text('🧘'), findsNothing);
      },
    );

    testWidgets(
      'SeekerAvatar renders explicitly chosen sacred emblem even when fallbackToEmblem is false',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: SeekerAvatar(
                displayName: 'Arjuna Pandava',
                avatarUrl: 'preset:om',
                fallbackToEmblem: false,
              ),
            ),
          ),
        );

        // Explicitly selected sacred emblem must render
        expect(find.text('ॐ'), findsOneWidget);
        expect(find.text('AP'), findsNothing);
      },
    );

    testWidgets(
      'SeekerAvatar renders base64 memory image when avatarUrl has data:image picture data',
      (tester) async {
        // 1x1 transparent PNG as base64
        const sampleBase64Png =
            'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';

        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: SeekerAvatar(
                displayName: 'Seeker',
                avatarUrl: sampleBase64Png,
              ),
            ),
          ),
        );

        // Image widget must be present
        expect(find.byType(Image), findsOneWidget);
        // Emblems must not be present
        expect(find.text('ॐ'), findsNothing);
        expect(find.text('🧘'), findsNothing);
      },
    );
  });

  group('AuthService Picture Persistence and Reload Tests', () {
    setUp(() {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
    });

    test(
      'isPictureData recognizes picture sources and rejects presets/null',
      () {
        expect(
          AuthService.isPictureData(
            'https://lh3.googleusercontent.com/photo.jpg',
          ),
          isTrue,
        );
        expect(AuthService.isPictureData('http://example.com/pic.png'), isTrue);
        expect(
          AuthService.isPictureData('data:image/jpeg;base64,/9j/4AAQSkZJRg...'),
          isTrue,
        );
        expect(AuthService.isPictureData('preset:om'), isFalse);
        expect(AuthService.isPictureData('preset:lotus'), isFalse);
        expect(AuthService.isPictureData(''), isFalse);
        expect(AuthService.isPictureData(null), isFalse);
      },
    );

    test(
      'Google sign-in saves picture data and reloads when returned',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = SharedPreferencesAsync();

        final identity = CustomGoogleIdentity();
        final auth = AuthService(prefs: prefs, identity: identity);
        await auth.init();

        final res = await auth.signInWithGoogle(
          googleEmail: 'seeker@gmail.com',
          googleDisplayName: 'Google Seeker',
          googlePhotoUrl:
              'https://lh3.googleusercontent.com/a/google-avatar=s96-c',
        );

        expect(res.success, isTrue);
        expect(auth.currentUser?.avatarUrl, contains('google-avatar=s400-c'));
        expect(AuthService.isPictureData(auth.currentUser?.avatarUrl), isTrue);

        // Verify it was saved to prefs
        final meta = await prefs.getString(
          'atmadipa_profile_meta_google-user-123',
        );
        expect(meta, isNotNull);
        final metaMap = jsonDecode(meta!);
        expect(metaMap['avatarUrl'], contains('google-avatar=s400-c'));

        // Simulate app restart / returning:
        final auth2 = AuthService(prefs: prefs, identity: identity);
        await auth2.init();
        expect(auth2.currentUser?.avatarUrl, contains('google-avatar=s400-c'));
      },
    );

    test('Custom uploaded picture is saved in database/prefs and reloaded when returned', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = SharedPreferencesAsync();

      final user = UserModel(
        id: 'user-uploaded-456',
        email: 'uploaded@vedanta.org',
        displayName: 'Devotee',
        isAnonymous: false,
        createdAt: DateTime(2025, 1, 1),
        avatarUrl: null,
      );
      final identity = CustomGoogleIdentity(initialUser: user);

      final auth = AuthService(prefs: prefs, identity: identity);
      await auth.init();

      const sampleUpload =
          'data:image/jpeg;base64,/9j/4AAQSkZJRgABAQEASABIAAD...';

      // User updates profile with uploaded picture
      await auth.updateProfile(avatarUrl: sampleUpload);

      expect(auth.currentUser?.avatarUrl, equals(sampleUpload));
      expect(AuthService.isPictureData(auth.currentUser?.avatarUrl), isTrue);

      // Verify it was saved to prefs
      final meta = await prefs.getString(
        'atmadipa_profile_meta_user-uploaded-456',
      );
      expect(meta, isNotNull);
      final metaMap = jsonDecode(meta!);
      expect(metaMap['avatarUrl'], equals(sampleUpload));
      expect(metaMap['cachedAvatarData'], equals(sampleUpload));

      // Simulate returning / reopening app
      final auth2 = AuthService(prefs: prefs, identity: identity);
      await auth2.init();
      expect(auth2.currentUser?.avatarUrl, equals(sampleUpload));
    });

    test(
      'Google user selecting sacred emblem persists emblem across reloads and switching to custom photo replaces it',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = SharedPreferencesAsync();

        final identity = CustomGoogleIdentity();
        final auth = AuthService(prefs: prefs, identity: identity);
        await auth.init();

        final res = await auth.signInWithGoogle();
        expect(res.success, isTrue);
        expect(auth.currentUser?.avatarUrl, contains('google-avatar'));

        // User chooses sacred emblem preset:dipa
        await auth.updateProfile(avatarUrl: 'preset:dipa');
        expect(auth.currentUser?.avatarUrl, equals('preset:dipa'));

        // Reload app - emblem must NOT be overwritten by Google photo
        final auth2 = AuthService(prefs: prefs, identity: identity);
        await auth2.init();
        expect(auth2.currentUser?.avatarUrl, equals('preset:dipa'));

        // Switch to custom uploaded photo
        const customPhoto =
            'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';
        await auth2.updateProfile(avatarUrl: customPhoto);
        expect(auth2.currentUser?.avatarUrl, equals(customPhoto));

        // Reload again - custom photo must persist
        final auth3 = AuthService(prefs: prefs, identity: identity);
        await auth3.init();
        expect(auth3.currentUser?.avatarUrl, equals(customPhoto));
      },
    );
  });
}
