import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import 'sangha_models.dart';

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
  Future<void> saveNickname(
    String uid,
    String nickname,
    String displayName,
    String avatarUrl, {
    bool usesProfileName = false,
  });
  Future<void> changeList(String uid, String field, String value, bool add);
  Stream<List<SanghaPost>> watchPosts(String circleId);
  Stream<List<SanghaPost>> watchDiscussions({
    String verseId = '',
    String search = '',
  });
  Future<List<SanghaPost>> moreDiscussions(
    SanghaPost after, {
    String verseId = '',
    String search = '',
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
    String reason,
  );
  Stream<List<SanghaReport>> watchReports();
  Future<void> moderate(String postId, String action, {String replyId = ''});
  Future<void> dismissReport(String reportId);
  Stream<List<SanghaActivity>> watchActivity(String uid);
  Future<void> markActivitySeen(String uid, String id);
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
  CollectionReference<Map<String, dynamic>> get posts =>
      db.collection('sanghaPosts');
  CollectionReference<Map<String, dynamic>> replies(String id) =>
      posts.doc(id).collection('replies');

  @override
  Stream<SanghaMember?> watchMember(String uid) =>
      member(uid)
          .snapshots()
          .map((d) => d.exists ? SanghaMember.fromMap(d.data()!) : null);
  @override
  Future<SanghaMember?> readMember(String uid) async {
    final snapshot = await member(uid)
        .get(const GetOptions(source: Source.server));
    return snapshot.exists ? SanghaMember.fromMap(snapshot.data()!) : null;
  }

  @override
  Stream<SanghaPublicProfile?> watchProfile(String uid) =>
      db.collection('sanghaProfiles').doc(uid).snapshots().map((d) {
        final m = d.data();
        return m == null
            ? null
            : SanghaPublicProfile(
                nickname: m['nickname'] as String,
                displayName: m['displayName'] as String? ?? '',
                avatarUrl: m['avatarUrl'] as String? ?? '',
              );
      });
  @override
  Future<void> syncPublicIdentity(
    String uid,
    String displayName,
    String avatarUrl,
  ) => _update(db.collection('sanghaProfiles').doc(uid), {
    'displayName': displayName,
    'avatarUrl': avatarUrl,
  });
  @override
  Future<bool> isModerator() async {
    if (Firebase.apps.isEmpty) return false;
    final token = await FirebaseAuth.instance.currentUser?.getIdTokenResult();
    final claims = token?.claims ?? {};
    return claims['sanghaModerator'] == true || claims['role'] == 'admin';
  }

  @override
  Future<void> saveNickname(
    String uid,
    String nickname,
    String displayName,
    String avatarUrl, {
    bool usesProfileName = false,
  }) async {
    final error = usesProfileName
        ? validateSanghaProfileName(nickname)
        : validateSanghaNickname(nickname);
    if (error != null) throw StateError(error);
    await db
        .runTransaction((tx) async {
          final snapshot = await tx.get(member(uid));
          final existing = snapshot.data();
          final data = <String, dynamic>{
            ...?existing,
            'nickname': nickname.trim(),
            'usesProfileName': usesProfileName,
            'joined': existing?['joined'] ?? <String>[],
            'saved': existing?['saved'] ?? <String>[],
            'blocked': existing?['blocked'] ?? <String>[],
            'agreementVersion': sanghaAgreementVersion,
            'updatedAt': FieldValue.serverTimestamp(),
          };
          tx.set(member(uid), data);
          tx.set(db.collection('sanghaProfiles').doc(uid), {
            'nickname': nickname.trim(),
            'displayName': displayName,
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
            throw StateError('Choose your Sangha nickname first.');
          }
          final values = List<String>.from(snapshot.data()![field] as List);
          add
              ? (values.contains(value) ? null : values.add(value))
              : values.remove(value);
          if (values.length > (field == 'joined' ? 6 : 200)) {
            throw StateError('This list is full. Remove an item first.');
          }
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
  Query<Map<String, dynamic>> discussionQuery(String verseId, String search) {
    Query<Map<String, dynamic>> query = posts;
    if (verseId.isNotEmpty) query = query.where('verseId', isEqualTo: verseId);
    final terms = sanghaSearchTokens(search);
    if (terms.isNotEmpty) {
      query = query.where('searchTokens', arrayContains: terms.first);
    }
    return query
        .orderBy('createdAt', descending: true)
        .orderBy(FieldPath.documentId, descending: true);
  }

  @override
  Stream<List<SanghaPost>> watchDiscussions({
    String verseId = '',
    String search = '',
  }) => discussionQuery(
    verseId,
    search,
  ).limit(20).snapshots().map((s) => s.docs.map(_post).toList());
  @override
  Future<List<SanghaPost>> moreDiscussions(
    SanghaPost after, {
    String verseId = '',
    String search = '',
  }) async =>
      (await discussionQuery(verseId, search)
              .startAfter([Timestamp.fromDate(after.createdAt), after.id])
              .limit(20)
              .get(const GetOptions(source: Source.server)))
          .docs
          .map(_post)
          .toList();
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
              .get(const GetOptions(source: Source.server)))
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
                .get(const GetOptions(source: Source.server)))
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
    await db
        .runTransaction((tx) async {
          await tx.get(
            member(uid),
          ); // Requires a server-confirmed member, even offline.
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
            'title': post.title.trim(),
            'body': post.body.trim(),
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
              '${post.title} ${post.body} ${post.nickname} ${post.verseReference} ${post.verseId}',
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
        tx.update(ref, {
          'title': title.trim(),
          'body': body.trim(),
          'edited': true,
          'searchTokens': sanghaSearchTokens(
            '$title $body ${existing['nickname']} ${existing['verseReference']} ${existing['verseId']}',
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
              .get(const GetOptions(source: Source.server)))
          .docs
          .map(_reply)
          .toList();
  @override
  Future<SanghaReply?> getReply(String postId, String replyId) async {
    final doc = await replies(postId)
        .doc(replyId)
        .get(const GetOptions(source: Source.server));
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
  Future<void> editReply(String postId, String replyId, String body) => _update(
    replies(postId).doc(replyId),
    {'body': body.trim(), 'edited': true},
  );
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
    String reason,
  ) {
    final ref = db.collection('sanghaReports').doc();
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
            postId: m['postId'] as String,
            replyId: m['replyId'] as String,
            authorId: m['authorId'] as String,
            reason: m['reason'] as String,
            createdAt: _date(m['createdAt']),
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
  }) async {
    final ref = replyId.isEmpty
        ? posts.doc(postId)
        : replies(postId).doc(replyId);
    if (action == 'hide') {
      await (replyId.isEmpty
          ? removePost(postId)
          : removeReply(postId, replyId));
    } else if (['locked', 'pinned'].contains(action) && replyId.isEmpty) {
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

  static DateTime _date(dynamic value) => value is Timestamp
      ? value.toDate()
      : DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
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
      createdAt: _date(m['createdAt']),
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
      createdAt: _date(m['createdAt']),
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
