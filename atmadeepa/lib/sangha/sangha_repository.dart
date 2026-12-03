import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import 'sangha_models.dart';
import 'circle_practice.dart';

abstract interface class SanghaRepository {
  Stream<SanghaMember?> watchMember(String uid);
  Future<SanghaMember?> readMember(String uid);
  Stream<SanghaPublicProfile?> watchProfile(String uid);
  Future<void> syncPublicIdentity(
    String uid,
    String displayName,
    String avatarUrl,
  );
  Future<bool> isModerator();
  Future<void> savePublicIdentity(
    String uid,
    String displayName,
    String avatarUrl,
  );
  Future<void> changeList(String uid, String field, String value, bool add);
  Stream<List<SanghaPost>> watchPosts(String circleId);
  Stream<List<SanghaPost>> watchDiscussions({
    String verseId = '',
    String search = '',
    String topicId = '',
  });
  Future<List<SanghaPost>> moreDiscussions(
    SanghaPost after, {
    String verseId = '',
    String search = '',
    String topicId = '',
  });
  Stream<List<SanghaPost>> watchPinnedPosts(String circleId);
  Future<List<SanghaPost>> morePosts(String circleId, SanghaPost after);
  Stream<SanghaPost?> watchPost(String id);
  Future<List<SanghaPost>> savedPosts(List<String> ids);
  Future<String> publish(String uid, SanghaPost post);
  Future<void> editPost(String id, String title, String body);
  Future<void> removePost(String id);
  Stream<List<SanghaReply>> watchReplies(String postId);
  Future<List<SanghaReply>> moreReplies(String postId, SanghaReply after);
  Future<SanghaReply?> getReply(String postId, String replyId);
  Future<void> reply(
    String uid,
    String postId,
    String nickname,
    String body, {
    String? draftId,
    SanghaReply? replyTo,
    List<SanghaMention> mentions = const [],
  });
  Future<void> editReply(String postId, String replyId, String body);
  Future<void> removeReply(String postId, String replyId);
  Stream<bool> watchGratitude(String postId, String uid);
  Future<void> thank(String postId, String uid, bool value);
  Future<void> report(
    String uid,
    String postId,
    String replyId,
    String authorId,
    String reason, {
    String circleId = '',
    String roomId = '',
    String messageId = '',
    String messagePreview = '',
  });
  Stream<List<SanghaReport>> watchReports();
  Future<void> moderate(
    String postId,
    String action, {
    String replyId = '',
    String circleId = '',
    String roomId = '',
    String messageId = '',
  });
  Future<void> dismissReport(String reportId);
  Stream<List<SanghaActivity>> watchActivity(String uid);
  Future<void> markActivitySeen(String uid, String id);
  Stream<Map<String, String>> watchPrivateCircles(String uid);

  Stream<List<SanghaChatMessage>> watchCircleMessages(
    String circleId, {
    int limit = 40,
  });
  Future<void> sendCircleMessage(
    String uid,
    String circleId, {
    required String nickname,
    required String body,
    String quote = '',
    String verseId = '',
    String verseReference = '',
    String? draftId,
  });
  Future<void> deleteCircleMessage(String circleId, String messageId);

  Stream<List<SanghaPrivateRoom>> watchPrivateRooms(String uid);
  Stream<SanghaPrivateRoom?> watchPrivateRoom(String roomId);
  Future<SanghaPrivateRoom> createPrivateRoom(
    String uid, {
    required String name,
    String description = '',
    required String kind,
  });
  Future<SanghaPrivateRoom> joinPrivateRoomByCode(
    String uid,
    String rawCode, {
    String? expectedKind,
  });
  Stream<List<SanghaChatMessage>> watchRoomMessages(
    String roomId, {
    int limit = 40,
  });
  Future<void> sendRoomMessage(
    String uid,
    String roomId, {
    required String nickname,
    required String body,
    String quote = '',
    String verseId = '',
    String verseReference = '',
    String? draftId,
  });
  Future<void> deleteRoomMessage(String roomId, String messageId);
  Future<void> leavePrivateRoom(String uid, SanghaPrivateRoom room);
  Future<void> removePrivateRoomMember(
    SanghaPrivateRoom room,
    String targetUid, {
    bool ban = true,
  });
  Future<void> unbanPrivateRoomMember(SanghaPrivateRoom room, String targetUid);
  Future<void> updatePrivateRoomDetails(
    SanghaPrivateRoom room, {
    required String name,
    String description = '',
  });
  Future<String> regeneratePrivateRoomCode(String uid, SanghaPrivateRoom room);
  Future<void> transferPrivateRoomAdmin(
    SanghaPrivateRoom room,
    String newAdminUid,
  );
  Future<void> closePrivateRoom(SanghaPrivateRoom room);
  Stream<List<CirclePractice>> watchCirclePractice(String circle);
  Future<void> syncCirclePractice(
    String uid,
    List<String> circles,
    Map<String, dynamic> summary, {
    SharedMilestone? share,
  });
}

class FirestoreSanghaRepository implements SanghaRepository {
  FirestoreSanghaRepository([this._firestore]);
  final FirebaseFirestore? _firestore;
  FirebaseFirestore get db {
    if (_firestore != null) return _firestore;
    if (Firebase.apps.isEmpty) {
      throw StateError(
        'Sangha is unavailable. Please try again when connected.',
      );
    }
    return FirebaseFirestore.instance;
  }

  DocumentReference<Map<String, dynamic>> member(String uid) =>
      db.collection('sanghaMembers').doc(uid);
  DocumentReference<Map<String, dynamic>> profile(String uid) =>
      db.collection('sanghaProfiles').doc(uid);
  CollectionReference<Map<String, dynamic>> get posts =>
      db.collection('sanghaPosts');
  CollectionReference<Map<String, dynamic>> replies(String id) =>
      posts.doc(id).collection('replies');

  CollectionReference<Map<String, dynamic>> _practice(String circle) =>
      db.collection('sanghaPractice').doc(circle).collection('members');
  CollectionReference<Map<String, dynamic>> get _rooms =>
      member('_community').collection('rooms');
  CollectionReference<Map<String, dynamic>> get _invites =>
      db.collection('sanghaInvites');
  CollectionReference<Map<String, dynamic>> _circleChat(String circleId) =>
      db.collection('sanghaCircleChats').doc(circleId).collection('messages');

  @override
  Stream<Map<String, String>> watchPrivateCircles(String uid) =>
      watchPrivateRooms(uid).map(
        (rooms) => {
          for (final room in rooms)
            if (room.isCircle && !room.closed) room.id: room.name,
        },
      );

  @override
  Stream<List<CirclePractice>> watchCirclePractice(String circle) =>
      _practice(circle)
          .orderBy('updatedAt', descending: true)
          .limit(100)
          .snapshots()
          .map(
            (snap) => snap.docs
                .map((doc) => CirclePractice.fromMap(doc.id, doc.data()))
                .toList(),
          );

  @override
  Future<void> syncCirclePractice(
    String uid,
    List<String> circles,
    Map<String, dynamic> summary, {
    SharedMilestone? share,
  }) async {
    if (circles.isEmpty) return;
    for (var offset = 0; offset < circles.length; offset += 8) {
      final batch = db.batch();
      for (final circle in circles.skip(offset).take(8)) {
        batch.set(_practice(circle).doc(uid), {
          ...summary,
          'updatedAt': FieldValue.serverTimestamp(),
          if (share != null) ...{
            'shared': {share.key: share.value},
            'sharedKey': share.key,
          },
        }, SetOptions(merge: true));
      }
      await batch.commit().timeout(const Duration(seconds: 18));
    }
  }

  @override
  Stream<SanghaMember?> watchMember(String uid) =>
      member(uid)
          .snapshots()
          .map((d) => d.exists ? SanghaMember.fromMap(d.data()!) : null);

  @override
  Future<SanghaMember?> readMember(String uid) async {
    final snapshot = await member(uid).get();
    return snapshot.exists ? SanghaMember.fromMap(snapshot.data()!) : null;
  }

  @override
  Stream<SanghaPublicProfile?> watchProfile(String uid) =>
      profile(uid).snapshots().map((d) {
        final m = d.data();
        return m == null
            ? null
            : SanghaPublicProfile(
                nickname: m['nickname'] as String? ?? 'Seeker',
                displayName: m['displayName'] as String? ?? '',
                avatarUrl: m['avatarUrl'] as String? ?? '',
              );
      });

  @override
  Future<void> syncPublicIdentity(
    String uid,
    String displayName,
    String avatarUrl,
  ) => db
      .runTransaction((tx) async {
        final mSnap = await tx.get(member(uid));
        if (!mSnap.exists) return;
        tx.set(profile(uid), {
          // Kept as a storage key until the deployed Firestore rules migrate.
          // Its value is always the account profile name; aliases are gone.
          'nickname': displayName,
          'displayName': displayName,
          'avatarUrl': avatarUrl,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        tx.update(member(uid), {
          'nickname': displayName,
          'usesProfileName': true,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      })
      .timeout(const Duration(seconds: 18));

  @override
  Future<bool> isModerator() async {
    if (Firebase.apps.isEmpty) return false;
    final token = await FirebaseAuth.instance.currentUser?.getIdTokenResult();
    final claims = token?.claims ?? {};
    return claims['sanghaModerator'] == true || claims['role'] == 'admin';
  }

  @override
  Future<void> savePublicIdentity(
    String uid,
    String displayName,
    String avatarUrl,
  ) async {
    final trimmed = displayName.trim();
    final error = validateSanghaProfileName(trimmed);
    if (error != null) throw StateError(error);
    await db
        .runTransaction((tx) async {
          final snapshot = await tx.get(member(uid));
          final existing = snapshot.data();
          final data = <String, dynamic>{
            ...?existing,
            'nickname': trimmed,
            'usesProfileName': true,
            'joined': existing?['joined'] ?? <String>[],
            'saved': existing?['saved'] ?? <String>[],
            'blocked': existing?['blocked'] ?? <String>[],
            'agreementVersion': sanghaAgreementVersion,
            'updatedAt': FieldValue.serverTimestamp(),
          };
          tx.set(member(uid), data);
          tx.set(profile(uid), {
            'nickname': trimmed,
            'displayName': trimmed,
            'avatarUrl': avatarUrl,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        })
        .timeout(const Duration(seconds: 18));
  }

  @override
  Future<void> changeList(
    String uid,
    String field,
    String value,
    bool add,
  ) async {
    if (!['joined', 'saved', 'blocked'].contains(field)) {
      throw ArgumentError('Unknown member field');
    }
    await db
        .runTransaction((tx) async {
          final snapshot = await tx.get(member(uid));
          if (!snapshot.exists) {
            throw StateError('Join Sangha before changing this list.');
          }
          final values = List<String>.from(
            snapshot.data()![field] as List? ?? [],
          );
          add
              ? (values.contains(value) ? null : values.add(value))
              : values.remove(value);
          if (values.length > (field == 'joined' ? 6 : 200)) {
            throw StateError('This list is full. Remove an item first.');
          }
          if (field == 'joined' && !add) tx.delete(_practice(value).doc(uid));
          tx.update(member(uid), {
            field: values,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        })
        .timeout(const Duration(seconds: 18));
  }

  Query<Map<String, dynamic>> postQuery(String circleId) => posts
      .where('circleId', isEqualTo: circleId)
      .orderBy('createdAt', descending: true)
      .orderBy(FieldPath.documentId, descending: true);

  Query<Map<String, dynamic>> discussionQuery(
    String verseId,
    String search, [
    String topicId = '',
  ]) {
    Query<Map<String, dynamic>> query = posts;
    final terms = sanghaSearchTokens(search);
    if (verseId.isNotEmpty) {
      query = query.where('verseId', isEqualTo: verseId);
    } else if (terms.isNotEmpty) {
      query = query.where('searchTokens', arrayContains: terms.first);
    } else if (topicId.isNotEmpty) {
      query = query.where('circleId', isEqualTo: topicId);
    }
    return query
        .orderBy('createdAt', descending: true)
        .orderBy(FieldPath.documentId, descending: true);
  }

  List<SanghaPost> _filterDiscussions(
    Iterable<SanghaPost> items,
    String topicId,
    String search,
  ) {
    final terms = sanghaSearchTokens(search);
    return items.where((post) {
      if (topicId.isNotEmpty && post.circleId != topicId) return false;
      if (terms.length > 1) {
        final haystack =
            '${post.title} ${post.body} ${post.nickname} ${post.verseReference} ${post.verseId}'
                .toLowerCase();
        for (final term in terms) {
          if (!haystack.contains(term)) return false;
        }
      }
      return true;
    }).toList();
  }

  @override
  Stream<List<SanghaPost>> watchDiscussions({
    String verseId = '',
    String search = '',
    String topicId = '',
  }) => discussionQuery(verseId, search, topicId)
      .limit(20)
      .snapshots()
      .map((s) => _filterDiscussions(s.docs.map(_post), topicId, search));

  @override
  Future<List<SanghaPost>> moreDiscussions(
    SanghaPost after, {
    String verseId = '',
    String search = '',
    String topicId = '',
  }) async {
    final docs =
        (await discussionQuery(verseId, search, topicId)
                .startAfter([Timestamp.fromDate(after.createdAt), after.id])
                .limit(20)
                .get())
            .docs;
    return _filterDiscussions(docs.map(_post), topicId, search);
  }

  @override
  Stream<List<SanghaPost>> watchPosts(String circleId) =>
      postQuery(circleId)
          .limit(20)
          .snapshots()
          .map((s) => s.docs.map(_post).toList());

  @override
  Stream<List<SanghaPost>> watchPinnedPosts(String circleId) => posts
      .where('circleId', isEqualTo: circleId)
      .where('pinned', isEqualTo: true)
      .orderBy('createdAt', descending: true)
      .limit(3)
      .snapshots()
      .map((s) => s.docs.map(_post).toList());

  @override
  Future<List<SanghaPost>> morePosts(String circleId, SanghaPost after) async =>
      (await postQuery(circleId)
              .startAfter([Timestamp.fromDate(after.createdAt), after.id])
              .limit(20)
              .get())
          .docs
          .map(_post)
          .toList();

  @override
  Stream<SanghaPost?> watchPost(String id) =>
      posts.doc(id).snapshots().map((d) => d.exists ? _post(d) : null);

  @override
  Future<List<SanghaPost>> savedPosts(List<String> ids) async {
    final found = <SanghaPost>[];
    for (var i = 0; i < ids.length; i += 20) {
      final batch = ids.skip(i).take(20).toList();
      found.addAll(
        (await posts
                .where(FieldPath.documentId, whereIn: batch)
                .limit(20)
                .get())
            .docs
            .map(_post),
      );
    }
    found.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return found;
  }

  @override
  Future<String> publish(String uid, SanghaPost post) async {
    final ref = posts.doc(post.id.isEmpty ? null : post.id);
    final rawTitle = post.title.trim().isEmpty
        ? post.body.trim()
        : post.title.trim();
    final rawBody = post.body.trim().isEmpty
        ? post.title.trim()
        : post.body.trim();
    final safeTitle = formatSanghaMessageTitle(rawTitle);
    final bodyError = validateSanghaWriting(rawBody, maxCharacters: 4000);
    if (bodyError != null) throw StateError(bodyError);
    final safeBody = rawBody;
    await db
        .runTransaction((tx) async {
          await tx.get(member(uid));
          final existing = await tx.get(ref);
          if (existing.exists) {
            if (existing.data()?['authorId'] != uid) {
              throw StateError(
                'Your session changed. Please reopen this draft.',
              );
            }
            return;
          }
          tx.set(ref, {
            'circleId': post.circleId,
            'authorId': uid,
            'nickname': post.nickname,
            'title': safeTitle,
            'body': safeBody,
            'kind': post.kind,
            'verseId': post.verseId,
            'verseReference': post.verseReference,
            'promptKey': post.promptKey,
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
            'edited': false,
            'removed': false,
            'locked': false,
            'pinned': false,
            'searchTokens': sanghaSearchTokens(
              '$safeTitle $safeBody ${post.nickname} ${post.verseReference} ${post.verseId}',
            ),
          });
          tx.update(member(uid), {
            'lastPostAt': FieldValue.serverTimestamp(),
            'lastPostId': ref.id,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        })
        .timeout(const Duration(seconds: 18));
    return ref.id;
  }

  Future<void> _update(
    DocumentReference<Map<String, dynamic>> ref,
    Map<String, dynamic> data,
  ) => db
      .runTransaction((tx) async {
        await tx.get(ref);
        tx.update(ref, {...data, 'updatedAt': FieldValue.serverTimestamp()});
      })
      .timeout(const Duration(seconds: 18));

  @override
  Future<void> editPost(String id, String title, String body) => db
      .runTransaction((tx) async {
        final ref = posts.doc(id);
        final existing = (await tx.get(ref)).data()!;
        final titleError = validateSanghaWriting(title, maxCharacters: 120);
        final bodyError = validateSanghaWriting(body, maxCharacters: 4000);
        if (titleError != null || bodyError != null) {
          throw StateError(titleError ?? bodyError!);
        }
        final safeTitle = title.trim();
        final safeBody = body.trim();
        tx.update(ref, {
          'title': safeTitle,
          'body': safeBody,
          'edited': true,
          'searchTokens': sanghaSearchTokens(
            '$safeTitle $safeBody ${existing['nickname']} ${existing['verseReference']} ${existing['verseId']}',
          ),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      })
      .timeout(const Duration(seconds: 18));

  @override
  Future<void> removePost(String id) => _update(posts.doc(id), {
    'title': '',
    'body': '',
    'removed': true,
    'verseId': '',
    'verseReference': '',
    'searchTokens': <String>[],
  });

  Query<Map<String, dynamic>> replyQuery(String postId) =>
      replies(postId).orderBy('createdAt').orderBy(FieldPath.documentId);

  @override
  Stream<List<SanghaReply>> watchReplies(String postId) =>
      replyQuery(postId)
          .limit(30)
          .snapshots()
          .map((s) => s.docs.map(_reply).toList());

  @override
  Future<List<SanghaReply>> moreReplies(
    String postId,
    SanghaReply after,
  ) async =>
      (await replyQuery(postId)
              .startAfter([Timestamp.fromDate(after.createdAt), after.id])
              .limit(30)
              .get())
          .docs
          .map(_reply)
          .toList();

  @override
  Future<SanghaReply?> getReply(String postId, String replyId) async {
    final doc = await replies(postId).doc(replyId).get();
    return doc.exists ? _reply(doc) : null;
  }

  @override
  Future<void> reply(
    String uid,
    String postId,
    String nickname,
    String body, {
    String? draftId,
    SanghaReply? replyTo,
    List<SanghaMention> mentions = const [],
  }) {
    final error = validateSanghaWriting(body, maxCharacters: 2000);
    if (error != null) return Future.error(StateError(error));
    final ref = replies(postId).doc(draftId);
    return db
        .runTransaction((tx) async {
          await tx.get(member(uid));
          final existing = await tx.get(ref);
          if (existing.exists) {
            if (existing.data()?['authorId'] != uid) {
              throw StateError(
                'Your session changed. Please reopen this draft.',
              );
            }
            return;
          }
          final parent = await tx.get(posts.doc(postId));
          SanghaReply? target;
          if (replyTo != null) {
            final snapshot = await tx.get(replies(postId).doc(replyTo.id));
            if (!snapshot.exists || snapshot.data()?['removed'] == true) {
              throw StateError('This reply is no longer available.');
            }
            target = _reply(snapshot);
          }
          final recipients = <String>{
            if (parent.data()?['authorId'] case final String id) id,
            if (target != null) target.authorId,
            ...mentions.map((m) => m.uid),
          }..remove(uid);
          tx.set(ref, {
            'authorId': uid,
            'nickname': nickname,
            'body': body.trim(),
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
            'edited': false,
            'removed': false,
            'parentReplyId': target == null
                ? ''
                : (target.parentReplyId.isEmpty
                      ? target.id
                      : target.parentReplyId),
            'replyToId': target?.id ?? '',
            'replyToNickname': target?.nickname ?? '',
            'mentions': mentions.map((m) => m.toMap()).toList(),
          });
          for (final recipient in recipients) {
            tx.set(
              db
                  .collection('sanghaActivity')
                  .doc(recipient)
                  .collection('items')
                  .doc(ref.id),
              {
                'actorId': uid,
                'postId': postId,
                'createdAt': FieldValue.serverTimestamp(),
                'seen': false,
              },
            );
          }
          tx.update(member(uid), {
            'lastReplyAt': FieldValue.serverTimestamp(),
            'lastReplyId': ref.id,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        })
        .timeout(const Duration(seconds: 18));
  }

  @override
  Future<void> editReply(String postId, String replyId, String body) {
    final error = validateSanghaWriting(body, maxCharacters: 2000);
    if (error != null) return Future.error(StateError(error));
    return _update(replies(postId).doc(replyId), {
      'body': body.trim(),
      'edited': true,
    });
  }

  @override
  Future<void> removeReply(String postId, String replyId) =>
      _update(replies(postId).doc(replyId), {'body': '', 'removed': true});

  @override
  Stream<bool> watchGratitude(String postId, String uid) => posts
      .doc(postId)
      .collection('gratitude')
      .doc(uid)
      .snapshots()
      .map((d) => d.exists);

  @override
  Future<void> thank(String postId, String uid, bool value) => db
      .runTransaction((tx) async {
        final ref = posts.doc(postId).collection('gratitude').doc(uid);
        await tx.get(ref);
        if (value) {
          tx.set(ref, {'at': FieldValue.serverTimestamp()});
        } else {
          tx.delete(ref);
        }
      })
      .timeout(const Duration(seconds: 18));

  @override
  Future<void> report(
    String uid,
    String postId,
    String replyId,
    String authorId,
    String reason, {
    String circleId = '',
    String roomId = '',
    String messageId = '',
    String messagePreview = '',
  }) {
    final ref = db.collection('sanghaReports').doc();
    final safePreview = _fitUtf8(messagePreview, 300);
    return db
        .runTransaction((tx) async {
          await tx.get(member(uid));
          tx.set(ref, {
            'reporterId': uid,
            'postId': postId,
            'replyId': replyId,
            'authorId': authorId,
            'reason': reason,
            'status': 'open',
            'createdAt': FieldValue.serverTimestamp(),
            if (circleId.isNotEmpty) 'circleId': circleId,
            if (roomId.isNotEmpty) 'roomId': roomId,
            if (messageId.isNotEmpty) 'messageId': messageId,
            if (safePreview.isNotEmpty) 'messagePreview': safePreview,
          });
          tx.update(member(uid), {
            'lastReportAt': FieldValue.serverTimestamp(),
            'lastReportId': ref.id,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        })
        .timeout(const Duration(seconds: 18));
  }

  @override
  Stream<List<SanghaReport>> watchReports() => db
      .collection('sanghaReports')
      .where('status', isEqualTo: 'open')
      .orderBy('createdAt')
      .limit(50)
      .snapshots()
      .map(
        (s) => s.docs.map((d) {
          final m = d.data();
          return SanghaReport(
            id: d.id,
            postId: m['postId'] as String? ?? '',
            replyId: m['replyId'] as String? ?? '',
            authorId: m['authorId'] as String? ?? '',
            reason: m['reason'] as String? ?? '',
            createdAt: _date(m['createdAt']),
            circleId: m['circleId'] as String? ?? '',
            roomId: m['roomId'] as String? ?? '',
            messageId: m['messageId'] as String? ?? '',
            messagePreview: m['messagePreview'] as String? ?? '',
          );
        }).toList(),
      );

  @override
  Future<void> dismissReport(String reportId) => _update(
    db.collection('sanghaReports').doc(reportId),
    {'status': 'resolved'},
  );

  @override
  Future<void> moderate(
    String postId,
    String action, {
    String replyId = '',
    String circleId = '',
    String roomId = '',
    String messageId = '',
  }) async {
    if (action == 'hide') {
      if (circleId.isNotEmpty && messageId.isNotEmpty) {
        await deleteCircleMessage(circleId, messageId);
      } else if (roomId.isNotEmpty && messageId.isNotEmpty) {
        await deleteRoomMessage(roomId, messageId);
      } else if (replyId.isEmpty) {
        await removePost(postId);
      } else {
        await removeReply(postId, replyId);
      }
      return;
    }
    final ref = replyId.isEmpty
        ? posts.doc(postId)
        : replies(postId).doc(replyId);
    if (['locked', 'pinned'].contains(action) && replyId.isEmpty) {
      await db
          .runTransaction((tx) async {
            final snap = await tx.get(ref);
            tx.update(ref, {
              action: snap.data()?[action] != true,
              'updatedAt': FieldValue.serverTimestamp(),
            });
          })
          .timeout(const Duration(seconds: 18));
    } else {
      throw ArgumentError('Unknown moderation action');
    }
  }

  @override
  Stream<List<SanghaActivity>> watchActivity(String uid) => db
      .collection('sanghaActivity')
      .doc(uid)
      .collection('items')
      .orderBy('createdAt', descending: true)
      .limit(50)
      .snapshots()
      .map(
        (snapshot) => snapshot.docs.map((doc) {
          final data = doc.data();
          return SanghaActivity(
            id: doc.id,
            actorId: data['actorId'] as String,
            postId: data['postId'] as String,
            createdAt: _date(data['createdAt']),
            seen: data['seen'] == true,
          );
        }).toList(),
      );

  @override
  Future<void> markActivitySeen(String uid, String id) => _update(
    db.collection('sanghaActivity').doc(uid).collection('items').doc(id),
    {'seen': true},
  );

  static final _inviteCodePattern = RegExp(r'^[A-Z2-9]{8}$');
  static final _roomIdPattern = RegExp(r'^[A-Za-z0-9]{20}$');

  static String _fitUtf8(String value, int maxBytes) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return '';
    if (utf8.encode(trimmed).length <= maxBytes) return trimmed;
    final buffer = StringBuffer();
    var used = 0;
    for (final rune in trimmed.runes) {
      final ch = String.fromCharCode(rune);
      final bytes = utf8.encode(ch).length;
      if (used + bytes > maxBytes) break;
      buffer.write(ch);
      used += bytes;
    }
    return buffer.toString();
  }

  static String _extractCaseSensitiveCode(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    final uri = Uri.tryParse(trimmed);
    if (uri != null && uri.queryParameters.containsKey('code')) {
      return (uri.queryParameters['code'] ?? '').trim();
    }
    return trimmed;
  }

  @override
  Stream<List<SanghaChatMessage>> watchCircleMessages(
    String circleId, {
    int limit = 40,
  }) =>
      _circleChat(circleId)
          .orderBy('createdAt', descending: true)
          .limit(limit.clamp(1, 50))
          .snapshots()
          .map((snap) => snap.docs.reversed.map(_chatMessage).toList());

  @override
  Future<void> sendCircleMessage(
    String uid,
    String circleId, {
    required String nickname,
    required String body,
    String quote = '',
    String verseId = '',
    String verseReference = '',
    String? draftId,
  }) async {
    final bodyError = validateSanghaWriting(body, maxCharacters: 4000);
    if (bodyError != null) throw StateError(bodyError);
    final safeBody = body.trim();
    if (utf8.encode(safeBody).length > 4000) {
      throw StateError('Write up to 4000 characters.');
    }
    final ref = draftId == null
        ? _circleChat(circleId).doc()
        : _circleChat(circleId).doc(draftId);
    await ref
        .set({
          'uid': uid,
          'nickname': nickname,
          'body': safeBody,
          'quote': _fitUtf8(quote, 190),
          'verseId': verseId.trim(),
          'verseReference': _fitUtf8(verseReference, 115),
          'createdAt': FieldValue.serverTimestamp(),
        })
        .timeout(const Duration(seconds: 18));
  }

  @override
  Future<void> deleteCircleMessage(String circleId, String messageId) =>
      _circleChat(circleId)
          .doc(messageId)
          .delete()
          .timeout(const Duration(seconds: 18));

  @override
  Stream<List<SanghaPrivateRoom>> watchPrivateRooms(String uid) =>
      _rooms.where('members', arrayContains: uid).snapshots().map((snap) {
        final list =
            snap.docs.map(_privateRoom).where((room) => !room.closed).toList()
              ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
        return list;
      });

  @override
  Stream<SanghaPrivateRoom?> watchPrivateRoom(String roomId) => _rooms
      .doc(roomId)
      .snapshots()
      .map((doc) => doc.exists ? _privateRoom(doc) : null);

  @override
  Future<SanghaPrivateRoom> createPrivateRoom(
    String uid, {
    required String name,
    String description = '',
    required String kind,
  }) async {
    final safeName = name.trim();
    if (safeName.isEmpty || safeName.runes.length > 80) {
      throw StateError('Please add a circle name.');
    }
    if (utf8.encode(safeName).length > 80) {
      throw StateError('Circle name is too long.');
    }
    final safeDescription = _fitUtf8(description, 240);
    final roomRef = _rooms.doc();
    final now = DateTime.now();

    final code = await db
        .runTransaction((tx) async {
          late String chosen;
          for (var attempt = 0; attempt < 5; attempt++) {
            final candidate = generateSanghaInviteCode();
            final inviteSnap = await tx.get(_invites.doc(candidate));
            if (!inviteSnap.exists) {
              chosen = candidate;
              break;
            }
            if (attempt == 4) {
              throw StateError('Could not reserve an invite code. Try again.');
            }
          }
          tx.set(roomRef, {
            'name': safeName,
            if (safeDescription.isNotEmpty) 'description': safeDescription,
            'kind': kind,
            'adminId': uid,
            'members': [uid],
            'banned': <String>[],
            'inviteCode': chosen,
            'closed': false,
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
          tx.set(_invites.doc(chosen), {
            'roomId': roomRef.id,
            'kind': kind,
            'adminId': uid,
            'active': true,
            'createdAt': FieldValue.serverTimestamp(),
          });
          return chosen;
        })
        .timeout(const Duration(seconds: 18));

    return SanghaPrivateRoom(
      id: roomRef.id,
      name: safeName,
      description: safeDescription,
      kind: kind,
      adminId: uid,
      members: [uid],
      inviteCode: code,
      createdAt: now,
      updatedAt: now,
    );
  }

  @override
  Future<SanghaPrivateRoom> joinPrivateRoomByCode(
    String uid,
    String rawCode, {
    String? expectedKind,
  }) async {
    final normalized = parseSanghaInviteInput(rawCode);
    final casePreserved = _extractCaseSensitiveCode(rawCode);

    late final String roomId;
    String? inviteCode;
    String? inviteKind;
    if (_inviteCodePattern.hasMatch(normalized)) {
      final inviteSnap = await _invites
          .doc(normalized)
          .get()
          .timeout(const Duration(seconds: 18));
      if (!inviteSnap.exists || inviteSnap.data()?['active'] != true) {
        throw StateError('This invitation code is invalid or has expired.');
      }
      final data = inviteSnap.data()!;
      roomId = data['roomId'] as String? ?? '';
      inviteKind = data['kind'] as String?;
      inviteCode = normalized;
      if (expectedKind != null && inviteKind != expectedKind) {
        throw StateError(
          expectedKind == 'friend'
              ? 'This code belongs to a private circle.'
              : 'This code is a friend pass, not a private circle.',
        );
      }
    } else if (_roomIdPattern.hasMatch(casePreserved)) {
      roomId = casePreserved;
    } else {
      throw StateError('This invitation code is invalid or has expired.');
    }

    if (!_roomIdPattern.hasMatch(roomId)) {
      throw StateError('This invitation code is invalid or has expired.');
    }

    try {
      final existing = await _rooms
          .doc(roomId)
          .get()
          .timeout(const Duration(seconds: 10));
      if (existing.exists) {
        final room = _privateRoom(existing);
        if (room.closed) throw StateError('This circle was closed.');
        if (expectedKind != null && room.kind != expectedKind) {
          throw StateError(
            expectedKind == 'friend'
                ? 'This code belongs to a private circle.'
                : 'This code is a friend pass, not a private circle.',
          );
        }
        if (room.members.contains(uid)) return room;
      }
    } on FirebaseException catch (e) {
      if (e.code != 'permission-denied') rethrow;
    }

    final batch = db.batch();
    batch.update(_rooms.doc(roomId), {
      'members': FieldValue.arrayUnion([uid]),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    if (inviteKind == 'friend' && inviteCode != null) {
      batch.update(_invites.doc(inviteCode), {'active': false});
    }
    try {
      await batch.commit().timeout(const Duration(seconds: 18));
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied' || e.code == 'not-found') {
        throw StateError(
          'Could not join. The invite may be expired, full, or restricted.',
        );
      }
      rethrow;
    }

    final joined = await _rooms
        .doc(roomId)
        .get()
        .timeout(const Duration(seconds: 12));
    return _privateRoom(joined);
  }

  @override
  Stream<List<SanghaChatMessage>> watchRoomMessages(
    String roomId, {
    int limit = 40,
  }) => _rooms
      .doc(roomId)
      .collection('messages')
      .orderBy('time', descending: true)
      .limit(limit.clamp(1, 50))
      .snapshots()
      .map((snap) => snap.docs.reversed.map(_chatMessage).toList());

  @override
  Future<void> sendRoomMessage(
    String uid,
    String roomId, {
    required String nickname,
    required String body,
    String quote = '',
    String verseId = '',
    String verseReference = '',
    String? draftId,
  }) async {
    final bodyError = validateSanghaWriting(body, maxCharacters: 4000);
    if (bodyError != null) throw StateError(bodyError);
    final safeBody = body.trim();
    if (utf8.encode(safeBody).length > 4000) {
      throw StateError('Write up to 4000 characters.');
    }
    final messages = _rooms.doc(roomId).collection('messages');
    final ref = draftId == null ? messages.doc() : messages.doc(draftId);
    final safeQuote = _fitUtf8(quote, 190);
    final safeVerseId = verseId.trim();
    final safeVerseRef = _fitUtf8(verseReference, 115);
    await ref
        .set({
          'uid': uid,
          'nickname': nickname,
          'body': safeBody,
          if (safeQuote.isNotEmpty) 'quote': safeQuote,
          if (safeVerseId.isNotEmpty) 'verseId': safeVerseId,
          if (safeVerseRef.isNotEmpty) 'verseReference': safeVerseRef,
          'time': FieldValue.serverTimestamp(),
        })
        .timeout(const Duration(seconds: 18));
  }

  @override
  Future<void> deleteRoomMessage(String roomId, String messageId) => _rooms
      .doc(roomId)
      .collection('messages')
      .doc(messageId)
      .delete()
      .timeout(const Duration(seconds: 18));

  @override
  Future<void> leavePrivateRoom(String uid, SanghaPrivateRoom room) async {
    try {
      await _practice(room.id)
          .doc(uid)
          .delete()
          .timeout(const Duration(seconds: 6));
    } catch (_) {}

    await db
        .runTransaction((tx) async {
          final roomRef = _rooms.doc(room.id);
          final snap = await tx.get(roomRef);
          if (!snap.exists) return;
          final current = _privateRoom(snap);
          if (current.closed || !current.members.contains(uid)) return;

          final remaining = current.members.where((m) => m != uid).toList();
          final nextClosed = current.isFriend || remaining.isEmpty;
          final nextAdmin =
              current.isCircle &&
                  current.effectiveAdminId == uid &&
                  remaining.isNotEmpty
              ? remaining.first
              : current.effectiveAdminId;

          DocumentReference<Map<String, dynamic>>? inviteRef;
          DocumentSnapshot<Map<String, dynamic>>? inviteSnap;
          if (nextClosed && _inviteCodePattern.hasMatch(current.inviteCode)) {
            inviteRef = _invites.doc(current.inviteCode);
            inviteSnap = await tx.get(inviteRef);
          }

          tx.update(roomRef, {
            'members': remaining,
            'closed': nextClosed,
            'adminId': nextAdmin,
            'updatedAt': FieldValue.serverTimestamp(),
          });
          if (nextClosed &&
              inviteRef != null &&
              inviteSnap != null &&
              inviteSnap.exists &&
              inviteSnap.data()?['active'] == true) {
            tx.update(inviteRef, {'active': false});
          }
        })
        .timeout(const Duration(seconds: 18));
  }

  @override
  Future<void> removePrivateRoomMember(
    SanghaPrivateRoom room,
    String targetUid, {
    bool ban = true,
  }) => db
      .runTransaction((tx) async {
        final roomRef = _rooms.doc(room.id);
        final snap = await tx.get(roomRef);
        if (!snap.exists) return;
        final current = _privateRoom(snap);
        if (!current.members.contains(targetUid)) return;
        final practiceRef = _practice(room.id).doc(targetUid);
        final practiceSnap = await tx.get(practiceRef);

        final nextMembers = current.members
            .where((m) => m != targetUid)
            .toList();
        final nextBanned = ban && !current.banned.contains(targetUid)
            ? [...current.banned, targetUid]
            : current.banned;
        tx.update(roomRef, {
          'members': nextMembers,
          'banned': nextBanned,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        if (practiceSnap.exists) {
          tx.delete(practiceRef);
        }
      })
      .timeout(const Duration(seconds: 18));

  @override
  Future<void> unbanPrivateRoomMember(
    SanghaPrivateRoom room,
    String targetUid,
  ) => db
      .runTransaction((tx) async {
        final roomRef = _rooms.doc(room.id);
        final snap = await tx.get(roomRef);
        if (!snap.exists) return;
        final current = _privateRoom(snap);
        if (!current.banned.contains(targetUid)) return;
        tx.update(roomRef, {
          'banned': current.banned.where((m) => m != targetUid).toList(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      })
      .timeout(const Duration(seconds: 18));

  @override
  Future<void> updatePrivateRoomDetails(
    SanghaPrivateRoom room, {
    required String name,
    String description = '',
  }) async {
    final safeName = name.trim();
    if (safeName.isEmpty || safeName.runes.length > 80) {
      throw StateError('Please add a circle name.');
    }
    if (utf8.encode(safeName).length > 80) {
      throw StateError('Circle name is too long.');
    }
    await _update(_rooms.doc(room.id), {
      'name': safeName,
      'description': _fitUtf8(description, 240),
    });
  }

  @override
  Future<String> regeneratePrivateRoomCode(
    String uid,
    SanghaPrivateRoom room,
  ) => db
      .runTransaction((tx) async {
        final roomRef = _rooms.doc(room.id);
        final snap = await tx.get(roomRef);
        if (!snap.exists) throw StateError('This circle no longer exists.');
        final current = _privateRoom(snap);

        DocumentReference<Map<String, dynamic>>? oldInviteRef;
        DocumentSnapshot<Map<String, dynamic>>? oldInviteSnap;
        if (_inviteCodePattern.hasMatch(current.inviteCode)) {
          oldInviteRef = _invites.doc(current.inviteCode);
          oldInviteSnap = await tx.get(oldInviteRef);
        }

        late String nextCode;
        for (var attempt = 0; attempt < 5; attempt++) {
          final candidate = generateSanghaInviteCode();
          if (candidate == current.inviteCode) continue;
          final existing = await tx.get(_invites.doc(candidate));
          if (!existing.exists) {
            nextCode = candidate;
            break;
          }
          if (attempt == 4) {
            throw StateError('Could not generate a new invite code.');
          }
        }

        tx.update(roomRef, {
          'inviteCode': nextCode,
          if (current.isCircle && current.adminId.isEmpty) 'adminId': uid,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        tx.set(_invites.doc(nextCode), {
          'roomId': room.id,
          'kind': current.kind,
          'adminId': current.effectiveAdminId.isNotEmpty
              ? current.effectiveAdminId
              : uid,
          'active': true,
          'createdAt': FieldValue.serverTimestamp(),
        });
        if (oldInviteRef != null &&
            oldInviteSnap != null &&
            oldInviteSnap.exists &&
            oldInviteSnap.data()?['active'] == true) {
          tx.update(oldInviteRef, {'active': false});
        }
        return nextCode;
      })
      .timeout(const Duration(seconds: 18));

  @override
  Future<void> transferPrivateRoomAdmin(
    SanghaPrivateRoom room,
    String newAdminUid,
  ) => db
      .runTransaction((tx) async {
        final roomRef = _rooms.doc(room.id);
        final snap = await tx.get(roomRef);
        if (!snap.exists) throw StateError('This circle no longer exists.');
        final current = _privateRoom(snap);
        if (!current.members.contains(newAdminUid)) {
          throw StateError('Selected member is no longer in this circle.');
        }
        tx.update(roomRef, {
          'adminId': newAdminUid,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      })
      .timeout(const Duration(seconds: 18));

  @override
  Future<void> closePrivateRoom(SanghaPrivateRoom room) => db
      .runTransaction((tx) async {
        final roomRef = _rooms.doc(room.id);
        final snap = await tx.get(roomRef);
        if (!snap.exists) return;
        final current = _privateRoom(snap);
        DocumentReference<Map<String, dynamic>>? inviteRef;
        DocumentSnapshot<Map<String, dynamic>>? inviteSnap;
        if (_inviteCodePattern.hasMatch(current.inviteCode)) {
          inviteRef = _invites.doc(current.inviteCode);
          inviteSnap = await tx.get(inviteRef);
        }
        tx.update(roomRef, {
          'closed': true,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        if (inviteRef != null &&
            inviteSnap != null &&
            inviteSnap.exists &&
            inviteSnap.data()?['active'] == true) {
          tx.update(inviteRef, {'active': false});
        }
      })
      .timeout(const Duration(seconds: 18));

  static DateTime _date(dynamic value, {bool pending = false}) =>
      value is Timestamp
      ? value.toDate()
      : (pending
            ? DateTime.now()
            : DateTime.fromMillisecondsSinceEpoch(0, isUtc: true));

  static SanghaChatMessage _chatMessage(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final m = doc.data()!;
    final pending = doc.metadata.hasPendingWrites;
    return SanghaChatMessage(
      id: doc.id,
      uid: m['uid'] as String? ?? '',
      nickname: m['nickname'] as String? ?? '',
      body: m['body'] as String? ?? '',
      createdAt: _date(m['createdAt'] ?? m['time'], pending: pending),
      quote: m['quote'] as String? ?? '',
      verseId: m['verseId'] as String? ?? '',
      verseReference: m['verseReference'] as String? ?? '',
      pending: pending,
    );
  }

  static SanghaPrivateRoom _privateRoom(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final m = doc.data()!;
    final members = List<String>.from(m['members'] as List? ?? const []);
    final adminId = m['adminId'] as String? ?? '';
    return SanghaPrivateRoom(
      id: doc.id,
      name: m['name'] as String? ?? '',
      description: m['description'] as String? ?? '',
      kind: m['kind'] as String? ?? 'circle',
      adminId: adminId.isNotEmpty
          ? adminId
          : (members.isNotEmpty ? members.first : ''),
      members: members,
      banned: List<String>.from(m['banned'] as List? ?? const []),
      inviteCode: m['inviteCode'] as String? ?? '',
      closed: m['closed'] == true,
      createdAt: _date(m['createdAt']),
      updatedAt: _date(m['updatedAt']),
    );
  }

  static SanghaPost _post(DocumentSnapshot<Map<String, dynamic>> doc) {
    final m = doc.data()!;
    return SanghaPost(
      id: doc.id,
      circleId: m['circleId'] as String,
      authorId: m['authorId'] as String,
      nickname: m['nickname'] as String,
      title: m['title'] as String,
      body: m['body'] as String,
      kind: m['kind'] as String,
      createdAt: _date(m['createdAt'], pending: doc.metadata.hasPendingWrites),
      verseId: m['verseId'] as String? ?? '',
      verseReference: m['verseReference'] as String? ?? '',
      promptKey: m['promptKey'] as String? ?? '',
      edited: m['edited'] == true,
      removed: m['removed'] == true,
      locked: m['locked'] == true,
      pinned: m['pinned'] == true,
    );
  }

  static SanghaReply _reply(DocumentSnapshot<Map<String, dynamic>> doc) {
    final m = doc.data()!;
    return SanghaReply(
      id: doc.id,
      authorId: m['authorId'] as String,
      nickname: m['nickname'] as String,
      body: m['body'] as String,
      createdAt: _date(m['createdAt'], pending: doc.metadata.hasPendingWrites),
      edited: m['edited'] == true,
      removed: m['removed'] == true,
      parentReplyId: m['parentReplyId'] as String? ?? '',
      replyToId: m['replyToId'] as String? ?? '',
      replyToNickname: m['replyToNickname'] as String? ?? '',
      mentions: (m['mentions'] as List? ?? [])
          .map(
            (v) => SanghaMention.fromMap(Map<String, dynamic>.from(v as Map)),
          )
          .toList(),
    );
  }
}
