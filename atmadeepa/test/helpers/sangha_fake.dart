import 'dart:async';

import 'package:atmadeepa/sangha/sangha_models.dart';
import 'package:atmadeepa/sangha/circle_practice.dart';
import 'package:atmadeepa/sangha/sangha_repository.dart';

/// Only injected by tests and screenshot journeys. Never used by the app.
class TestSanghaRepository implements SanghaRepository {
  final privateCircles = <String, Map<String, String>>{};
  final circleMessages = <String, List<SanghaChatMessage>>{};
  final privateRooms = <String, SanghaPrivateRoom>{};
  final roomMessages = <String, List<SanghaChatMessage>>{};
  final invites = <String, Map<String, dynamic>>{};

  @override
  Stream<Map<String, String>> watchPrivateCircles(String uid) => watch(
    () => {
      ...(privateCircles[uid] ?? const {}),
      for (final room in privateRooms.values)
        if (room.isCircle && !room.closed && room.members.contains(uid))
          room.id: room.name,
    },
  );
  final practice = <String, Map<String, Map<String, dynamic>>>{};
  @override
  Stream<List<CirclePractice>> watchCirclePractice(String circle) => watch(
    () => (practice[circle] ?? {}).entries
        .map((e) => CirclePractice.fromMap(e.key, e.value))
        .toList(),
  );

  @override
  Future<void> syncCirclePractice(
    String uid,
    List<String> circles,
    Map<String, dynamic> summary, {
    SharedMilestone? share,
  }) async {
    check();
    for (final circle in circles) {
      final members = practice.putIfAbsent(circle, () => {});
      final data = members.putIfAbsent(uid, () => {});
      data.addAll(summary);
      if (share != null) {
        (data['shared'] ??= <String, dynamic>{})[share.key] = share.value;
      }
    }
    emit();
  }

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
  Future<void> savePublicIdentity(
    String uid,
    String displayName,
    String avatarUrl,
  ) => saveNickname(
    uid,
    displayName,
    displayName,
    avatarUrl,
    usesProfileName: true,
  );

  @override
  Future<void> syncPublicIdentity(
    String uid,
    String displayName,
    String avatarUrl,
  ) async {
    check();
    final old = members[uid];
    if (old != null) {
      members[uid] = old.copyWith(nickname: displayName, usesProfileName: true);
      profiles[uid] = SanghaPublicProfile(
        nickname: displayName,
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
      if (field == "joined") practice[value]?.remove(uid);
    }
    members[uid] = SanghaMember(
      nickname: m.nickname,
      joined: field == 'joined' ? values : m.joined,
      saved: field == 'saved' ? values : m.saved,
      blocked: field == 'blocked' ? values : m.blocked,
      agreementVersion: 1,
      usesProfileName: m.usesProfileName,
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

  List<SanghaPost> _filterDiscussions({
    String verseId = '',
    String search = '',
    String topicId = '',
  }) {
    final terms = sanghaSearchTokens(search);
    return posts.values.where((p) {
      if (verseId.isNotEmpty && p.verseId != verseId) return false;
      if (topicId.isNotEmpty && p.circleId != topicId) return false;
      if (terms.isNotEmpty) {
        final tokens = sanghaSearchTokens(
          '${p.title} ${p.body} ${p.nickname} ${p.verseReference} ${p.verseId}',
        );
        if (!terms.every(tokens.contains)) return false;
      }
      return true;
    }).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Stream<List<SanghaPost>> watchDiscussions({
    String verseId = '',
    String search = '',
    String topicId = '',
  }) {
    lastDiscoverySearch = search;
    return watch(
      () => _filterDiscussions(
        verseId: verseId,
        search: search,
        topicId: topicId,
      ).take(20).toList(),
    );
  }

  @override
  Future<List<SanghaPost>> moreDiscussions(
    SanghaPost after, {
    String verseId = '',
    String search = '',
    String topicId = '',
  }) async {
    check();
    final list = _filterDiscussions(
      verseId: verseId,
      search: search,
      topicId: topicId,
    );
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
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  @override
  Stream<List<SanghaReply>> watchReplies(String postId) =>
      watch(() => orderedReplies(postId).take(30).toList());
  @override
  Future<List<SanghaReply>> moreReplies(
    String postId,
    SanghaReply after,
  ) async {
    check();
    lastReplyCursor = after.id;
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
    final replyId = draftId ?? 'reply_${++serial}';
    final list = replies.putIfAbsent(postId, () => []);
    if (list.any((r) => r.id == replyId)) return;
    list.add(
      SanghaReply(
        id: replyId,
        authorId: uid,
        nickname: nickname,
        body: body.trim(),
        createdAt: DateTime.now().add(Duration(microseconds: ++clock)),
        parentReplyId: replyTo == null
            ? ''
            : (replyTo.parentReplyId.isEmpty
                  ? replyTo.id
                  : replyTo.parentReplyId),
        replyToId: replyTo?.id ?? '',
        replyToNickname: replyTo?.nickname ?? '',
        mentions: mentions,
      ),
    );
    final recipients = <String>{
      if (posts[postId]?.authorId case final String id) id,
      if (replyTo != null) replyTo.authorId,
      ...mentions.map((m) => m.uid),
    }..remove(uid);
    for (final recipient in recipients) {
      activity
          .putIfAbsent(recipient, () => [])
          .insert(
            0,
            SanghaActivity(
              id: 'activity_${++serial}',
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
    String reason, {
    String circleId = '',
    String roomId = '',
    String messageId = '',
    String messagePreview = '',
  }) async {
    check();
    final id = 'report_${++serial}';
    reports[id] = SanghaReport(
      id: id,
      postId: postId,
      replyId: replyId,
      authorId: authorId,
      reason: reason,
      createdAt: DateTime.now().add(Duration(microseconds: ++clock)),
      circleId: circleId,
      roomId: roomId,
      messageId: messageId,
      messagePreview: messagePreview,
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
    String circleId = '',
    String roomId = '',
    String messageId = '',
  }) async {
    check();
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

  @override
  Stream<List<SanghaChatMessage>> watchCircleMessages(
    String circleId, {
    int limit = 40,
  }) => watch(() {
    final list = List<SanghaChatMessage>.from(
      circleMessages[circleId] ?? const [],
    )..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    if (list.length <= limit) return list;
    return list.sublist(list.length - limit);
  });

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
    check();
    final id = draftId ?? 'cmsg_${++serial}';
    final list = circleMessages.putIfAbsent(circleId, () => []);
    if (list.any((m) => m.id == id)) return;
    list.add(
      SanghaChatMessage(
        id: id,
        uid: uid,
        nickname: nickname,
        body: body.trim(),
        createdAt: DateTime.now().add(Duration(microseconds: ++clock)),
        quote: quote.trim(),
        verseId: verseId.trim(),
        verseReference: verseReference.trim(),
      ),
    );
    emit();
  }

  @override
  Future<void> deleteCircleMessage(String circleId, String messageId) async {
    check();
    circleMessages[circleId]?.removeWhere((m) => m.id == messageId);
    emit();
  }

  @override
  Stream<List<SanghaPrivateRoom>> watchPrivateRooms(String uid) => watch(
    () =>
        privateRooms.values
            .where((r) => !r.closed && r.members.contains(uid))
            .toList()
          ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt)),
  );

  @override
  Stream<SanghaPrivateRoom?> watchPrivateRoom(String roomId) =>
      watch(() => privateRooms[roomId]);

  @override
  Future<SanghaPrivateRoom> createPrivateRoom(
    String uid, {
    required String name,
    String description = '',
    required String kind,
  }) async {
    check();
    final safeName = name.trim();
    if (safeName.isEmpty || safeName.runes.length > 80) {
      throw StateError('Please add a circle name.');
    }
    final id = 'Room${(++serial).toString().padLeft(16, '0')}';
    var code = generateSanghaInviteCode();
    while (invites.containsKey(code)) {
      code = generateSanghaInviteCode();
    }
    final now = DateTime.now().add(Duration(microseconds: ++clock));
    final room = SanghaPrivateRoom(
      id: id,
      name: safeName,
      description: description.trim(),
      kind: kind,
      adminId: uid,
      members: [uid],
      inviteCode: code,
      createdAt: now,
      updatedAt: now,
    );
    privateRooms[id] = room;
    invites[code] = {
      'roomId': id,
      'kind': kind,
      'adminId': uid,
      'active': true,
    };
    emit();
    return room;
  }

  @override
  Future<SanghaPrivateRoom> joinPrivateRoomByCode(
    String uid,
    String rawCode, {
    String? expectedKind,
  }) async {
    check();
    final code = parseSanghaInviteInput(rawCode);
    late final String roomId;
    if (RegExp(r'^[A-Z2-9]{8}$').hasMatch(code)) {
      final invite = invites[code];
      if (invite == null || invite['active'] != true) {
        throw StateError('This invitation code is invalid or has expired.');
      }
      roomId = invite['roomId'] as String;
    } else if (privateRooms.containsKey(code)) {
      roomId = code;
    } else {
      throw StateError('This invitation code is invalid or has expired.');
    }
    final room = privateRooms[roomId];
    if (room == null || room.closed) {
      throw StateError('This circle was closed.');
    }
    if (expectedKind != null && room.kind != expectedKind) {
      throw StateError(
        expectedKind == 'friend'
            ? 'This code belongs to a private circle.'
            : 'This code is a friend pass, not a private circle.',
      );
    }
    if (room.banned.contains(uid)) {
      throw StateError('You cannot join this circle.');
    }
    if (room.members.contains(uid)) return room;
    if (room.isFriend && room.members.length >= 2) {
      throw StateError('This friend invite has already been used.');
    }
    if (room.isCircle && room.members.length >= 50) {
      throw StateError('This circle is full.');
    }
    final admin = members[room.effectiveAdminId];
    if (admin != null && admin.blocked.contains(uid)) {
      throw StateError('You cannot join this circle.');
    }
    if (room.inviteCode.isNotEmpty &&
        invites[room.inviteCode]?['active'] != true) {
      throw StateError('This invitation code is invalid or has expired.');
    }
    final updated = SanghaPrivateRoom(
      id: room.id,
      name: room.name,
      description: room.description,
      kind: room.kind,
      adminId: room.adminId,
      members: [...room.members, uid],
      banned: room.banned,
      inviteCode: room.inviteCode,
      closed: room.closed,
      createdAt: room.createdAt,
      updatedAt: DateTime.now().add(Duration(microseconds: ++clock)),
    );
    privateRooms[roomId] = updated;
    if (updated.isFriend && updated.inviteCode.isNotEmpty) {
      invites[updated.inviteCode]?['active'] = false;
    }
    emit();
    return updated;
  }

  @override
  Stream<List<SanghaChatMessage>> watchRoomMessages(
    String roomId, {
    int limit = 40,
  }) => watch(() {
    final list = List<SanghaChatMessage>.from(roomMessages[roomId] ?? const [])
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    if (list.length <= limit) return list;
    return list.sublist(list.length - limit);
  });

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
    check();
    final room = privateRooms[roomId];
    if (room == null || room.closed || !room.members.contains(uid)) {
      throw StateError('This action is unavailable.');
    }
    if (room.isFriend && room.members.length < 2) {
      throw StateError('Wait for your friend to join before messaging.');
    }
    final id = draftId ?? 'rmsg_${++serial}';
    final list = roomMessages.putIfAbsent(roomId, () => []);
    if (list.any((m) => m.id == id)) return;
    list.add(
      SanghaChatMessage(
        id: id,
        uid: uid,
        nickname: nickname,
        body: body.trim(),
        createdAt: DateTime.now().add(Duration(microseconds: ++clock)),
        quote: quote.trim(),
        verseId: verseId.trim(),
        verseReference: verseReference.trim(),
      ),
    );
    emit();
  }

  @override
  Future<void> deleteRoomMessage(String roomId, String messageId) async {
    check();
    roomMessages[roomId]?.removeWhere((m) => m.id == messageId);
    emit();
  }

  @override
  Future<void> leavePrivateRoom(String uid, SanghaPrivateRoom room) async {
    check();
    practice[room.id]?.remove(uid);
    final current = privateRooms[room.id];
    if (current == null || current.closed || !current.members.contains(uid)) {
      return;
    }
    final remaining = current.members.where((m) => m != uid).toList();
    final nextClosed = current.isFriend || remaining.isEmpty;
    final nextAdmin =
        current.isCircle &&
            current.effectiveAdminId == uid &&
            remaining.isNotEmpty
        ? remaining.first
        : current.effectiveAdminId;
    privateRooms[room.id] = SanghaPrivateRoom(
      id: current.id,
      name: current.name,
      description: current.description,
      kind: current.kind,
      adminId: nextAdmin,
      members: remaining,
      banned: current.banned,
      inviteCode: current.inviteCode,
      closed: nextClosed,
      createdAt: current.createdAt,
      updatedAt: DateTime.now().add(Duration(microseconds: ++clock)),
    );
    if (nextClosed && current.inviteCode.isNotEmpty) {
      invites[current.inviteCode]?['active'] = false;
    }
    emit();
  }

  @override
  Future<void> removePrivateRoomMember(
    SanghaPrivateRoom room,
    String targetUid, {
    bool ban = true,
  }) async {
    check();
    final current = privateRooms[room.id];
    if (current == null || !current.members.contains(targetUid)) return;
    practice[room.id]?.remove(targetUid);
    privateRooms[room.id] = SanghaPrivateRoom(
      id: current.id,
      name: current.name,
      description: current.description,
      kind: current.kind,
      adminId: current.adminId,
      members: current.members.where((m) => m != targetUid).toList(),
      banned: ban && !current.banned.contains(targetUid)
          ? [...current.banned, targetUid]
          : current.banned,
      inviteCode: current.inviteCode,
      closed: current.closed,
      createdAt: current.createdAt,
      updatedAt: DateTime.now().add(Duration(microseconds: ++clock)),
    );
    emit();
  }

  @override
  Future<void> unbanPrivateRoomMember(
    SanghaPrivateRoom room,
    String targetUid,
  ) async {
    check();
    final current = privateRooms[room.id];
    if (current == null) return;
    privateRooms[room.id] = SanghaPrivateRoom(
      id: current.id,
      name: current.name,
      description: current.description,
      kind: current.kind,
      adminId: current.adminId,
      members: current.members,
      banned: current.banned.where((m) => m != targetUid).toList(),
      inviteCode: current.inviteCode,
      closed: current.closed,
      createdAt: current.createdAt,
      updatedAt: DateTime.now().add(Duration(microseconds: ++clock)),
    );
    emit();
  }

  @override
  Future<void> updatePrivateRoomDetails(
    SanghaPrivateRoom room, {
    required String name,
    String description = '',
  }) async {
    check();
    final current = privateRooms[room.id];
    if (current == null) return;
    privateRooms[room.id] = SanghaPrivateRoom(
      id: current.id,
      name: name.trim(),
      description: description.trim(),
      kind: current.kind,
      adminId: current.adminId,
      members: current.members,
      banned: current.banned,
      inviteCode: current.inviteCode,
      closed: current.closed,
      createdAt: current.createdAt,
      updatedAt: DateTime.now().add(Duration(microseconds: ++clock)),
    );
    emit();
  }

  @override
  Future<String> regeneratePrivateRoomCode(
    String uid,
    SanghaPrivateRoom room,
  ) async {
    check();
    final current = privateRooms[room.id];
    if (current == null) throw StateError('This circle no longer exists.');
    if (current.inviteCode.isNotEmpty) {
      invites[current.inviteCode]?['active'] = false;
    }
    var nextCode = generateSanghaInviteCode();
    while (invites.containsKey(nextCode)) {
      nextCode = generateSanghaInviteCode();
    }
    invites[nextCode] = {
      'roomId': current.id,
      'kind': current.kind,
      'adminId': current.effectiveAdminId.isNotEmpty
          ? current.effectiveAdminId
          : uid,
      'active': true,
    };
    privateRooms[room.id] = SanghaPrivateRoom(
      id: current.id,
      name: current.name,
      description: current.description,
      kind: current.kind,
      adminId: current.effectiveAdminId.isNotEmpty
          ? current.effectiveAdminId
          : uid,
      members: current.members,
      banned: current.banned,
      inviteCode: nextCode,
      closed: current.closed,
      createdAt: current.createdAt,
      updatedAt: DateTime.now().add(Duration(microseconds: ++clock)),
    );
    emit();
    return nextCode;
  }

  @override
  Future<void> transferPrivateRoomAdmin(
    SanghaPrivateRoom room,
    String newAdminUid,
  ) async {
    check();
    final current = privateRooms[room.id];
    if (current == null || !current.members.contains(newAdminUid)) {
      throw StateError('Selected member is no longer in this circle.');
    }
    privateRooms[room.id] = SanghaPrivateRoom(
      id: current.id,
      name: current.name,
      description: current.description,
      kind: current.kind,
      adminId: newAdminUid,
      members: current.members,
      banned: current.banned,
      inviteCode: current.inviteCode,
      closed: current.closed,
      createdAt: current.createdAt,
      updatedAt: DateTime.now().add(Duration(microseconds: ++clock)),
    );
    emit();
  }

  @override
  Future<void> closePrivateRoom(SanghaPrivateRoom room) async {
    check();
    final current = privateRooms[room.id];
    if (current == null) return;
    if (current.inviteCode.isNotEmpty) {
      invites[current.inviteCode]?['active'] = false;
    }
    privateRooms[room.id] = SanghaPrivateRoom(
      id: current.id,
      name: current.name,
      description: current.description,
      kind: current.kind,
      adminId: current.adminId,
      members: current.members,
      banned: current.banned,
      inviteCode: current.inviteCode,
      closed: true,
      createdAt: current.createdAt,
      updatedAt: DateTime.now().add(Duration(microseconds: ++clock)),
    );
    emit();
  }
}
