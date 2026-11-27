import 'package:atmadeepa/sangha/sangha_models.dart';
import 'package:atmadeepa/sangha/sangha_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:atmadeepa/services/cloud_sync_service.dart';
import 'package:atmadeepa/services/dipti_credit_service.dart';
import 'package:atmadeepa/services/practice_milestone.dart';
import 'package:atmadeepa/sangha/circle_practice.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'real Android Firebase repository against guarded demo emulators',
    (tester) async {
      const enabled = bool.fromEnvironment('SANGHA_EMULATOR_TEST');
      if (!enabled) return;
      // A named app preserves the device's normal Firebase login and preferences.
      final demo = await Firebase.initializeApp(
        name: 'sangha-emulator-only',
        options: const FirebaseOptions(
          apiKey: 'fake-api-key',
          appId: '1:123456789:android:0123456789',
          messagingSenderId: '123456789',
          projectId: 'demo-atmadeepa',
        ),
      );
      final auth = FirebaseAuth.instanceFor(app: demo);
      final db = FirebaseFirestore.instanceFor(app: demo);
      db.settings = const Settings(persistenceEnabled: false);
      db.useFirestoreEmulator('127.0.0.1', 8080, automaticHostMapping: false);
      await auth.useAuthEmulator(
        '127.0.0.1',
        9099,
        automaticHostMapping: false,
      );
      addTearDown(() async {
        await auth.signOut();
        await db.terminate();
        await demo.delete();
      });
      await auth.signOut();
      final firstEmail =
          'sangha-${DateTime.now().microsecondsSinceEpoch}@example.com';
      final credential = await auth.createUserWithEmailAndPassword(
        email: firstEmail,
        password: 'emulator-password-123',
      );
      final uid = credential.user!.uid;
      final repo = FirestoreSanghaRepository(db);
      await repo.savePublicIdentity(uid, 'Ananya Sharma', 'preset:om');
      expect((await repo.readMember(uid))!.nickname, 'Ananya Sharma');
      final profile = await repo.watchProfile(uid).first;
      expect(profile!.displayName, 'Ananya Sharma');
      expect(profile.avatarUrl, 'preset:om');
      await repo.changeList(uid, 'joined', 'gita', true);
      final wallet = DiptiCreditService(initialBalance: 0);
      addTearDown(wallet.dispose);
      wallet.recordStreakPresence();
      wallet.recordVerseRead(verseId: 'gita_2_47', scriptureId: 'gita');
      final store = FirestorePrivateDataStore(db, auth);
      final saved = await store.merge(uid, {}, {}, {}, {
        'dipa': wallet.toJson(),
      }, firstSync: true);
      final restored = DiptiCreditService()
        ..loadFromJson(saved['settings']['dipa'] as Map<String, dynamic>);
      addTearDown(restored.dispose);
      expect(restored.balance, 5);
      expect(restored.takeEarnedReward(), 0);
      final day = restored.badgeDates['shloka_1']!;
      final receipt = db
          .collection('users')
          .doc(uid)
          .collection('milestones')
          .doc('shloka_1');
      expect((await receipt.get()).data()!['earnedDay'], day);
      final share = SharedMilestone(PracticeMilestone.byId['shloka_1']!, day);
      final summary = {
        'lastDay': day,
        'best': 1,
        'streak': 1,
        'latest': 'shloka_1',
        'badges': 1,
      };
      await repo.syncCirclePractice(uid, ['gita'], summary, share: share);
      await repo.syncCirclePractice(uid, ['gita'], summary, share: share);
      final draft = SanghaPost(
        id: newSanghaDraftId(),
        circleId: 'gita',
        authorId: uid,
        nickname: 'Jijnasu',
        title: 'A question from Android',
        body: 'How can careful action become part of daily study?',
        kind: 'question',
        createdAt: DateTime.now(),
        verseId: 'gita_2_47',
        verseReference: 'Bhagavad Gita 2.47',
      );
      final id = await repo.publish(uid, draft);
      expect(
        await repo.publish(uid, draft),
        id,
      ); // A retry is not a duplicate post.
      final post = await repo
          .watchPost(id)
          .firstWhere((p) => p != null && p.createdAt.year > 2000)
          .timeout(const Duration(seconds: 20));
      expect(post!.authorId, uid);
      expect(
        (await repo
                .watchPosts('gita')
                .firstWhere((p) => p.any((p) => p.id == id)))
            .map((p) => p.id),
        contains(id),
      );
      await repo.editPost(
        id,
        'A clearer question from Android',
        'An edited question with the source intact.',
      );
      expect(
        (await repo.watchPost(id).firstWhere((p) => p?.edited == true))!.title,
        'A clearer question from Android',
      );
      final replyDraft = newSanghaDraftId();
      await repo.reply(
        uid,
        id,
        'Jijnasu',
        'A reply confirmed by the server.',
        draftId: replyDraft,
      );
      await repo.reply(
        uid,
        id,
        'Jijnasu',
        'A reply confirmed by the server.',
        draftId: replyDraft,
      );
      final replies = await repo
          .watchReplies(id)
          .firstWhere((r) => r.isNotEmpty && r.first.createdAt.year > 2000);
      await repo.editReply(id, replies.single.id, 'A carefully revised reply.');
      expect(
        (await repo.getReply(id, replies.single.id))!.body,
        'A carefully revised reply.',
      );
      await repo.thank(id, uid, true);
      expect(await repo.watchGratitude(id, uid).firstWhere((v) => v), isTrue);
      await repo.changeList(uid, 'saved', id, true);
      expect((await repo.savedPosts([id])).single.id, id);
      await repo.changeList(uid, 'blocked', 'another-seeker', true);
      expect((await repo.readMember(uid))!.blocked, contains('another-seeker'));
      await repo.report(uid, id, '', uid, 'Misleading attribution');
      await auth.signOut();
      final second = await auth.createUserWithEmailAndPassword(
        email:
            'sangha-other-${DateTime.now().microsecondsSinceEpoch}@example.com',
        password: 'emulator-password-123',
      );
      final otherUid = second.user!.uid;
      await repo.savePublicIdentity(otherUid, 'Rohan Mehta', 'preset:lotus');
      await repo.changeList(otherUid, 'joined', 'gita', true);
      final peers = await repo
          .watchCirclePractice('gita')
          .firstWhere((rows) => rows.any((r) => r.uid == uid));
      expect(
        peers.singleWhere((r) => r.uid == uid).shared.single.badge.id,
        'shloka_1',
      );
      await expectLater(
        receipt.get(),
        throwsA(
          isA<FirebaseException>().having(
            (e) => e.code,
            'code',
            'permission-denied',
          ),
        ),
      );
      await repo.reply(otherUid, id, 'Maitri', 'A reply from another seeker.');
      await expectLater(
        repo.readMember(uid),
        throwsA(
          isA<FirebaseException>().having(
            (e) => e.code,
            'code',
            'permission-denied',
          ),
        ),
      );
      await auth.signOut();
      await auth.signInWithEmailAndPassword(
        email: firstEmail,
        password: 'emulator-password-123',
      );
      final inbox = await repo
          .watchActivity(uid)
          .firstWhere((items) => items.isNotEmpty)
          .timeout(const Duration(seconds: 20));
      expect(inbox.single.actorId, otherUid);
      expect(inbox.single.seen, isFalse);
      await repo.markActivitySeen(uid, inbox.single.id);
      expect(
        (await repo
                .watchActivity(uid)
                .firstWhere((items) => items.isNotEmpty && items.single.seen))
            .single
            .seen,
        isTrue,
      );
      await repo.savePublicIdentity(uid, 'Viveka', 'preset:om');
      expect(
        (await repo
                .watchProfile(uid)
                .firstWhere((profile) => profile?.nickname == 'Viveka'))!
            .nickname,
        'Viveka',
      );
      await repo.removeReply(id, replies.single.id);
      expect((await repo.getReply(id, replies.single.id))!.removed, isTrue);
      await repo.removePost(id);
      expect(
        (await repo.watchPost(id).firstWhere((p) => p?.removed == true))!.body,
        isEmpty,
      );
    },
  );
}
