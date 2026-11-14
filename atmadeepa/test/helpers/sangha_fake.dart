import 'dart:async';

import 'package:atmadeepa/sangha/sangha_models.dart';
import 'package:atmadeepa/sangha/sangha_repository.dart';

/// Only injected by tests and screenshot journeys. Never used by the app.
class TestSanghaRepository implements SanghaRepository {
  final members = <String, SanghaMember>{};
  final profiles = <String, SanghaPublicProfile>{};
  final posts = <String, SanghaPost>{};
  final replies = <String, List<SanghaReply>>{};
  final gratitude = <String>{};
  final reports = <String, SanghaReport>{};
  final activity = <String, List<SanghaActivity>>{};
  final changes = StreamController<void>.broadcast();
  bool fail = false, moderator = false;
  int serial = 0;
  int clock = 0;
  String? lastPostCursor;
  String? lastReplyCursor;
  String? lastDiscoverySearch;
  void check() {
    if (fail) {
      throw StateError(
        'Sangha could not connect. Check your connection and try again.',
      );
    }
  }

  void emit() => changes.add(null);
  Stream<T> watch<T>(T Function() read) async* {
    yield read();
    yield* changes.stream.map((_) => read());
  }

  List<SanghaPost> inCircle(String circleId) =>
      posts.values.where((p) => p.circleId == circleId).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  @override
  Stream<SanghaMember?> watchMember(String uid) => watch(() => members[uid]);
  @override
  Future<SanghaMember?> readMember(String uid) async {
    check();
    return members[uid];
  }

  @override
  Stream<SanghaPublicProfile?> watchProfile(String uid) =>
      watch(() => profiles[uid]);
  @override
  Future<bool> isModerator() async => moderator;
  @override
  Future<void> saveNickname(
    String uid,
    String nickname,
    String displayName,
    String avatarUrl, {
    bool usesProfileName = false,
  }) async {
    check();
    final old = members[uid];
    members[uid] = SanghaMember(
      nickname: nickname.trim(),
      joined: old?.joined ?? [],
      saved: old?.saved ?? [],
      blocked: old?.blocked ?? [],
      agreementVersion: 1,
      usesProfileName: usesProfileName,
    );
    profiles[uid] = SanghaPublicProfile(
      nickname: nickname.trim(),
      displayName: displayName,
      avatarUrl: avatarUrl,
    );
    emit();
  }

  @override
  Future<void> syncPublicIdentity(
    String uid,
    String displayName,
    String avatarUrl,
  ) async {
    check();
    final profile = profiles[uid];
    if (profile != null) {
      profiles[uid] = SanghaPublicProfile(
        nickname: profile.nickname,
        displayName: displayName,
        avatarUrl: avatarUrl,
      );
    }
    emit();
  }

  @override
  Future<void> changeList(
    String uid,
    String field,
    String value,
    bool add,
  ) async {
    check();
    final m = members[uid]!;
    final values = List<String>.from(switch (field) {
      'joined' => m.joined,
      'saved' => m.saved,
      _ => m.blocked,
    });
    if (add) {
      if (!values.contains(value)) values.add(value);
    } else {
      values.remove(value);
    }
    members[uid] = SanghaMember(
      nickname: m.nickname,
      joined: field == 'joined' ? values : m.joined,
      saved: field == 'saved' ? values : m.saved,
      blocked: field == 'blocked' ? values : m.blocked,
      agreementVersion: 1,
    );
    emit();
  }

  @override
  Stream<List<SanghaPost>> watchPosts(String circleId) =>
      watch(() => inCircle(circleId).take(20).toList());
  @override
  Stream<List<SanghaPost>> watchPinnedPosts(String circleId) =>
      watch(() => inCircle(circleId).where((p) => p.pinned).take(3).toList());
  @override
  Future<List<SanghaPost>> morePosts(String circleId, SanghaPost after) async {
    check();
    lastPostCursor = after.id;
    final list = inCircle(circleId);
    return list
        .skip(list.indexWhere((p) => p.id == after.id) + 1)
        .take(20)
        .toList();
  }

  List<SanghaPost> _filterDiscussions({String verseId = '', String search = ''}) {
    final needle = search.trim().toLowerCase();
    return posts.values.where((p) {
      if (verseId.isNotEmpty && p.verseId != verseId) return false;
      if (needle.isNotEmpty) {
        final matches = p.title.toLowerCase().contains(needle) ||
            p.body.toLowerCase().contains(needle) ||
            p.nickname.toLowerCase().contains(needle);
        if (!matches) return false;
      }
      return true;
    }).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Stream<List<SanghaPost>> watchDiscussions({
    String verseId = '',
    String search = '',
  }) =>
      watch(() => _filterDiscussions(verseId: verseId, search: search).take(20).toList());

  @override
  Future<List<SanghaPost>> moreDiscussions(
    SanghaPost after, {
    String verseId = '',
    String search = '',
  }) async {
    check();
    final list = _filterDiscussions(verseId: verseId, search: search);
    final idx = list.indexWhere((p) => p.id == after.id);
    if (idx < 0) return [];
    return list.skip(idx + 1).take(20).toList();
  }

  @override
  Stream<SanghaPost?> watchPost(String id) => watch(() => posts[id]);
  @override
  Future<List<SanghaPost>> savedPosts(List<String> ids) async {
    check();
    return ids.map((id) => posts[id]).whereType<SanghaPost>().toList();
  }

  @override
  Future<String> publish(String uid, SanghaPost p) async {
    check();
    final id = p.id.isEmpty ? 'post_${++serial}' : p.id;
    if (posts.containsKey(id)) return id;
    posts[id] = SanghaPost(
      id: id,
      circleId: p.circleId,
      authorId: uid,
      nickname: p.nickname,
      title: p.title,
      body: p.body,
      kind: p.kind,
      createdAt: DateTime.now().add(Duration(microseconds: ++clock)),
      verseId: p.verseId,
      verseReference: p.verseReference,
      promptKey: p.promptKey,
    );
    emit();
    return id;
  }

  SanghaPost revise(
    SanghaPost p, {
    String? title,
    String? body,
    bool? removed,
    bool? locked,
    bool? pinned,
    bool? edited,
  }) => SanghaPost(
    id: p.id,
    circleId: p.circleId,
    authorId: p.authorId,
    nickname: p.nickname,
    title: title ?? p.title,
    body: body ?? p.body,
    kind: p.kind,
    createdAt: p.createdAt,
    verseId: removed == true ? '' : p.verseId,
    verseReference: removed == true ? '' : p.verseReference,
    promptKey: p.promptKey,
    edited: edited ?? p.edited,
    removed: removed ?? p.removed,
    locked: locked ?? p.locked,
    pinned: pinned ?? p.pinned,
  );
  @override
  Future<void> editPost(String id, String title, String body) async {
    check();
    posts[id] = revise(
      posts[id]!,
      title: title.trim(),
      body: body.trim(),
      edited: true,
    );
    emit();
  }

  @override
  Future<void> removePost(String id) async {
    check();
    posts[id] = revise(posts[id]!, title: '', body: '', removed: true);
    emit();
  }

  List<SanghaReply> orderedReplies(String postId) =>
      List<SanghaReply>.from(replies[postId] ?? [])
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  @override
  Stream<List<SanghaReply>> watchReplies(String postId) =>
      watch(() => orderedReplies(postId).take(30).toList());
  @override
  Future<List<SanghaReply>> moreReplies(
    String postId,
    SanghaReply after,
  ) async {
    check();
    final list = orderedReplies(postId);
    return list
        .skip(list.indexWhere((r) => r.id == after.id) + 1)
        .take(30)
        .toList();
  }

  @override
  Future<SanghaReply?> getReply(String postId, String replyId) async =>
      replies[postId]?.where((r) => r.id == replyId).firstOrNull;
  @override
  Future<void> reply(
    String uid,
    String postId,
    String nickname,
    String body, {
    String? draftId,
    SanghaReply? replyTo,
    List<SanghaMention> mentions = const [],
  }) async {
    check();
    replies
        .putIfAbsent(postId, () => [])
        .add(
          SanghaReply(
            id: draftId ?? 'reply_${++serial}',
            authorId: uid,
            nickname: nickname,
            body: body.trim(),
            createdAt: DateTime.now().add(Duration(microseconds: ++clock)),
            parentReplyId: replyTo?.id ?? '',
            replyToId: replyTo?.id ?? '',
            replyToNickname: replyTo?.nickname ?? '',
            mentions: mentions,
          ),
        );
    final recipient = posts[postId]?.authorId;
    if (recipient != null && recipient != uid) {
      activity
          .putIfAbsent(recipient, () => [])
          .insert(
            0,
            SanghaActivity(
              id: 'activity_$serial',
              actorId: uid,
              postId: postId,
              createdAt: DateTime.now().add(Duration(microseconds: ++clock)),
            ),
          );
    }
    emit();
  }

  @override
  Future<void> editReply(String postId, String replyId, String body) async {
    check();
    final list = replies[postId]!;
    final i = list.indexWhere((r) => r.id == replyId);
    final r = list[i];
    list[i] = SanghaReply(
      id: r.id,
      authorId: r.authorId,
      nickname: r.nickname,
      body: body.trim(),
      createdAt: r.createdAt,
      edited: true,
    );
    emit();
  }

  @override
  Future<void> removeReply(String postId, String replyId) async {
    check();
    final list = replies[postId]!;
    final i = list.indexWhere((r) => r.id == replyId);
    final r = list[i];
    list[i] = SanghaReply(
      id: r.id,
      authorId: r.authorId,
      nickname: r.nickname,
      body: '',
      createdAt: r.createdAt,
      removed: true,
    );
    emit();
  }

  @override
  Stream<bool> watchGratitude(String postId, String uid) =>
      watch(() => gratitude.contains('$postId:$uid'));
  @override
  Future<void> thank(String postId, String uid, bool value) async {
    check();
    value ? gratitude.add('$postId:$uid') : gratitude.remove('$postId:$uid');
    emit();
  }

  @override
  Future<void> report(
    String uid,
    String postId,
    String replyId,
    String authorId,
    String reason,
  ) async {
    check();
    final id = 'report_${++serial}';
    reports[id] = SanghaReport(
      id: id,
      postId: postId,
      replyId: replyId,
      authorId: authorId,
      reason: reason,
      createdAt: DateTime.now().add(Duration(microseconds: ++clock)),
    );
    emit();
  }

  @override
  Stream<List<SanghaReport>> watchReports() =>
      watch(() => reports.values.toList());
  @override
  Future<void> dismissReport(String reportId) async {
    check();
    reports.remove(reportId);
    emit();
  }

  @override
  Future<void> moderate(
    String postId,
    String action, {
    String replyId = '',
  }) async {
    check();
    if (action == 'hide') {
      replyId.isEmpty
          ? await removePost(postId)
          : await removeReply(postId, replyId);
    } else {
      final p = posts[postId]!;
      posts[postId] = revise(
        p,
        locked: action == 'locked' ? !p.locked : null,
        pinned: action == 'pinned' ? !p.pinned : null,
      );
      emit();
    }
  }

  Future<void> close() => changes.close();
  @override
  Stream<List<SanghaActivity>> watchActivity(String uid) =>
      watch(() => activity[uid] ?? []);
  @override
  Future<void> markActivitySeen(String uid, String id) async {
    check();
    final list = activity[uid]!;
    final i = list.indexWhere((a) => a.id == id);
    final a = list[i];
    list[i] = SanghaActivity(
      id: a.id,
      actorId: a.actorId,
      postId: a.postId,
      createdAt: a.createdAt,
      seen: true,
    );
    emit();
  }
}
