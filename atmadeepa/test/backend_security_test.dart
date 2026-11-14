import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/services/auth_service.dart';
import 'package:atmadeepa/services/cloud_sync_service.dart';
import 'package:atmadeepa/services/content_release_service.dart';

import 'helpers/backend_fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'no Firebase configuration cannot manufacture an authenticated user',
    () async {
      final auth = AuthService();
      expect(
        (await auth.signIn(
          email: 'unknown@example.org',
          password: 'password',
        )).success,
        false,
      );
      expect(
        (await auth.signInWithGoogle(googleEmail: 'admin@example.org')).success,
        false,
      );
      expect(auth.isAuthenticated, false);
    },
  );
  test('unknown users cannot sign in and OAuth identity ignores caller-supplied email', () async {
    final auth = AuthService(identity: TestIdentity());
    expect(
      (await auth.signIn(
        email: 'unknown@example.org',
        password: 'password',
      )).success,
      false,
    );
    final google = await auth.signInWithGoogle(
      googleEmail: 'admin@example.org',
    );
    expect(google.user!.email, 'seeker@gmail.com');
  });
  test(
    'bookmark merge retains remote additions and propagates local deletion',
    () {
      expect(mergeBookmarks({'a', 'b', 'remote'}, {'a', 'b'}, {'b', 'new'}), {
        'b',
        'remote',
        'new',
      });
      expect(
        mergeBookmarks({}, {'a'}, {'a'}),
        isEmpty,
      ); // stale device cannot resurrect a
    },
  );
  test('failed cloud write reports error without success timestamp or merge callback', () async {
    final auth = AuthService(identity: TestIdentity());
    await auth.signUp(
      email: 'a@example.org',
      password: 'password',
      displayName: 'A',
    );
    final store = TestStore()..fail = true;
    final sync = CloudSyncService(store: store);
    var merged = false;
    final result = await sync.syncUserData(
      auth: auth,
      savedIds: {'a'},
      positions: {},
      settingsSnapshot: {},
      onMergeCloudBookmarks: (_) => merged = true,
    );
    expect(result.success, false);
    expect(sync.status, SyncStatus.error);
    expect(sync.lastSyncedAt, isNull);
    expect(merged, false);
  });
  test(
    'confirmed deletions remain deleted on the next synchronization',
    () async {
      final auth = AuthService(identity: TestIdentity());
      await auth.signUp(
        email: 'a@example.org',
        password: 'password',
        displayName: 'A',
      );
      final store = TestStore(), sync = CloudSyncService(store: null);
      final liveSync = CloudSyncService(store: store);
      Future<SyncResult> run(Set<String> ids) => liveSync.syncUserData(
        auth: auth,
        savedIds: ids,
        positions: {},
        settingsSnapshot: {},
      );
      expect((await run({'a', 'b'})).success, true);
      expect((await run({'b'})).success, true);
      expect(store.records[auth.currentUser!.id]!['bookmarks'], ['b']);
      expect((await run({'b'})).success, true);
      expect(store.records[auth.currentUser!.id]!['bookmarks'], ['b']);
      sync.dispose();
    },
  );
  test(
    'an account change during a write does not merge data into the new session',
    () async {
      final auth = AuthService(identity: TestIdentity());
      await auth.signUp(
        email: 'a@example.org',
        password: 'password',
        displayName: 'A',
      );
      final store = TestStore()..gate = Completer<void>();
      final sync = CloudSyncService(store: store);
      var merged = false;
      final pending = sync.syncUserData(
        auth: auth,
        savedIds: {'private'},
        positions: {},
        settingsSnapshot: {},
        onMergeCloudBookmarks: (_) => merged = true,
      );
      await Future<void>.delayed(Duration.zero);
      await auth.signOut();
      sync.reset();
      store.gate!.complete();
      expect((await pending).success, false);
      expect(merged, false);
      expect(sync.status, SyncStatus.idle);
    },
  );
  test(
    'controller keeps guest and each account bookmarks separate across reloads',
    () async {
      final catalog = await LocalCatalog.load();
      final identity = TestIdentity();
      final auth = AuthService(identity: identity);
      final app = AppController(
        catalog,
        auth: auth,
        syncService: CloudSyncService(store: TestStore()),
      );
      app.savedIds.add('isha_1'); // guest data
      final a = await auth.signUp(
        email: 'a@example.org',
        password: 'password',
        displayName: 'A',
      );
      app.completeAuth(a.user!);
      await app.triggerCloudSync();
      expect(app.savedIds, isEmpty);
      app.savedIds.add('gita_1_1');
      app.changed();
      await app.signOut();
      expect(app.savedIds, {'isha_1'});
      final b = await auth.signUp(
        email: 'b@example.org',
        password: 'password',
        displayName: 'B',
      );
      app.completeAuth(b.user!);
      await app.triggerCloudSync();
      expect(app.savedIds, isEmpty);
      await app.signOut();
      await auth.signIn(email: 'a@example.org', password: 'password');
      expect(app.savedIds, {'gita_1_1'});
      app.dispose();
    },
  );
  test(
    'unchanged settings and positions do not overwrite newer remote state',
    () async {
      final auth = AuthService(identity: TestIdentity());
      await auth.signUp(
        email: 'a@example.org',
        password: 'password',
        displayName: 'A',
      );
      final store = TestStore(), sync = CloudSyncService(store: null);
      final liveSync = CloudSyncService(store: store);
      await liveSync.syncUserData(
        auth: auth,
        savedIds: {},
        positions: {'gita': 'old'},
        settingsSnapshot: {'theme': 'light'},
      );
      store.records[auth.currentUser!.id]!['positions'] = {'gita': 'new'};
      store.records[auth.currentUser!.id]!['settings'] = {'theme': 'dark'};
      await liveSync.syncUserData(
        auth: auth,
        savedIds: {},
        positions: {'gita': 'old'},
        settingsSnapshot: {'theme': 'light'},
      );
      expect(store.records[auth.currentUser!.id]!['positions'], {
        'gita': 'new',
      });
      expect(store.records[auth.currentUser!.id]!['settings'], {
        'theme': 'dark',
      });
      sync.dispose();
    },
  );
  test(
    'release checksums reject tampering, missing records and empty catalogs',
    () {
      final corpus = <String, dynamic>{
        for (final c in contentCollections) c: <Json>[],
      };
      corpus['scriptures'] = [
        {
          'id': 'isha',
          'titleEnglish': 'Isha',
          'titleSanskrit': 'ईशा',
          'category': 'UPANISHADS',
        },
      ];
      corpus['chapters'] = [
        {'id': 'isha_ch_1', 'scriptureId': 'isha', 'chapterNumber': 1},
      ];
      corpus['verses'] = [
        {
          'id': 'isha_1',
          'scriptureId': 'isha',
          'chapterNumber': 1,
          'verseNumber': 1,
          'sanskritVerse': 'ॐ',
        },
      ];
      corpus['canon'] = [
        {'id': '10', 'number': 10},
        {'id': '2', 'number': 2},
      ];
      final manifest = <String, dynamic>{
        'schemaVersion': 1,
        'status': 'published',
        'version': '1.0.0',
        'counts': {
          for (final c in contentCollections) c: (corpus[c] as List).length,
        },
        'hashes': {
          for (final c in contentCollections)
            c: sha256
                .convert(
                  utf8.encode(
                    (corpus[c] as List)
                        .map((r) => '${canonicalJson(r)}\n')
                        .join(),
                  ),
                )
                .toString(),
        },
      };
      expect(verifiedCatalog(manifest, corpus).passages.single.original, 'ॐ');
      expect(verifiedCatalog(manifest, corpus).canon.first['number'], 2);
      (corpus['verses'] as List).first['sanskritVerse'] = 'tampered';
      expect(() => verifiedCatalog(manifest, corpus), throwsFormatException);
      expect(
        canonicalJson({
          'z': [
            'ॐ',
            {'b': 1, 'a': 'ā'},
          ],
          'a': true,
        }),
        '{"a":true,"z":["ॐ",{"a":"ā","b":1}]}',
      );
    },
  );
}
