import 'dart:math';

import 'package:flutter/material.dart';

import '../app_localizations.dart';

const sanghaName = 'AtmaDeep Vedanta Sangha';
const sanghaAgreementVersion = 1;

/// Unpublished writing kept in memory while moving between community screens.
class SanghaDraft {
  const SanghaDraft({
    required this.id,
    required this.text,
    this.verseId = '',
    this.replyTo,
    this.quotedPost,
    this.quotedMessage,
    this.mentions = const [],
  });
  final String id, text, verseId;
  final SanghaPost? quotedPost;
  final SanghaChatMessage? quotedMessage;
  final SanghaReply? replyTo;
  final List<SanghaMention> mentions;
}

const _inviteAlphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

/// Generates an 8-character unambiguous room invitation code matching `^[A-Z2-9]{8}$`.
String generateSanghaInviteCode() {
  final random = Random.secure();
  return List.generate(
    8,
    (_) => _inviteAlphabet[random.nextInt(_inviteAlphabet.length)],
  ).join();
}

/// Formats an 8-character invite code as `XXXX-XXXX` for display, or returns
/// other codes (e.g., `SANGHA-GITA`) unchanged.
String formatSanghaInviteCode(String code) {
  final clean = code.trim().toUpperCase();
  if (RegExp(r'^[A-Z2-9]{8}$').hasMatch(clean)) {
    return '${clean.substring(0, 4)}-${clean.substring(4)}';
  }
  return clean;
}

/// Builds a canonical QR payload for inviting someone to a circle or friend chat.
String buildSanghaQrPayload(String code) {
  final trimmed = code.trim();
  if (trimmed.toUpperCase().startsWith('ATMADEEPA:')) return trimmed;
  return 'atmadeepa://sangha/join?code=${Uri.encodeComponent(trimmed)}';
}

/// Extracts an invitation code from raw text, `atmadeepa://` URL, or QR payload.
String parseSanghaInviteInput(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return '';
  final uri = Uri.tryParse(trimmed);
  if (uri != null && uri.queryParameters.containsKey('code')) {
    return _normalizeCode(uri.queryParameters['code'] ?? '');
  }
  if (trimmed.toUpperCase().startsWith('ATMADEEPA-JOIN:')) {
    return _normalizeCode(trimmed.substring('ATMADEEPA-JOIN:'.length));
  }
  return _normalizeCode(trimmed);
}

String _normalizeCode(String value) {
  final trimmed = value.trim();
  final upper = trimmed.toUpperCase();
  if (upper.startsWith('SANGHA-')) return upper;
  final compact = upper.replaceAll(RegExp(r'[\s\-_]+'), '');
  if (RegExp(r'^[A-Z2-9]{8}$').hasMatch(compact)) return compact;
  if (RegExp(r'^[A-Za-z0-9]{20}$').hasMatch(trimmed)) return trimmed;
  return upper;
}

String newSanghaDraftId() {
  final random = Random.secure();
  const alphabet = 'abcdefghijklmnopqrstuvwxyz0123456789';
  return 'd${DateTime.now().microsecondsSinceEpoch}_${List.generate(12, (_) => alphabet[random.nextInt(alphabet.length)]).join()}';
}

String _fitCharacters(String value, int limit) {
  final result = StringBuffer();
  var count = 0;
  for (final character in value.characters) {
    count += character.runes.length;
    if (count > limit) break;
    result.write(character);
  }
  return result.toString();
}

/// Formats any chat message into a Firestore-valid title (3..120 Unicode characters).
String formatSanghaMessageTitle(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return 'Message';
  final lines = trimmed
      .split('\n')
      .map((l) => l.trim())
      .where((l) => l.isNotEmpty)
      .toList();
  var candidate = lines.isNotEmpty ? lines.first : trimmed;
  if (candidate.length < 3) {
    candidate = '$candidate · ';
  }
  if (candidate.runes.length <= 120) return candidate;
  return '${_fitCharacters(candidate, 117).trimRight()}...';
}

/// Reject oversized writing before a write; never silently cut a seeker's text.
String? validateSanghaWriting(
  String value, {
  required int maxCharacters,
  bool allowEmpty = false,
}) {
  if (!allowEmpty && value.trim().isEmpty) {
    return 'Write a few words before sharing.';
  }
  if (value.trim().runes.length > maxCharacters) {
    return maxCharacters == 120
        ? 'Please shorten the title. All scripts are welcome.'
        : 'Please shorten your contribution or share it in smaller parts.';
  }
  return null;
}

/// True when a post was created from a single-input chat message so the UI
/// renders it once instead of repeating a separate title and body.
bool isSameSanghaTitleAndBody(String title, String body) {
  final t = title.trim();
  final b = body.trim();
  if (b.isEmpty || t == b) return true;
  if (t == formatSanghaMessageTitle(b)) return true;
  return false;
}

class SanghaPublicProfile {
  const SanghaPublicProfile({
    required this.nickname,
    this.displayName = '',
    this.avatarUrl = '',
  });
  final String nickname, displayName, avatarUrl;
}

class SanghaCircle {
  const SanghaCircle(
    this.id,
    this.title,
    this.description,
    this.code, {
    this.category = 'General',
    this.icon = Icons.spa_outlined,
    this.color = const Color(0xFFE78B77),
  });
  final String id, title, description, code, category;
  final IconData icon;
  final Color color;

  static const all = [
    SanghaCircle(
      'welcome',
      'Welcome & Introductions',
      'Meet fellow seekers on the Vedantic path.',
      'SANGHA-WELCOME',
      category: 'General',
      icon: Icons.waving_hand_outlined,
      color: Color(0xFF699B79),
    ),
    SanghaCircle(
      'gita',
      'Bhagavad Gita',
      'Verses, context & daily living teachings.',
      'SANGHA-GITA',
      category: 'Scriptures',
      icon: Icons.menu_book_outlined,
      color: Color(0xFFE78B77),
    ),
    SanghaCircle(
      'upanishads',
      'Upanishads',
      'Self-enquiry, Mahavakyas & contemplation.',
      'SANGHA-UPANISHADS',
      category: 'Scriptures',
      icon: Icons.auto_stories_outlined,
      color: Color(0xFF9A7DDD),
    ),
    SanghaCircle(
      'questions',
      'Vedanta Questions',
      'Inquire, reflect & clarify doubts freely.',
      'SANGHA-QUESTIONS',
      category: 'Philosophy',
      icon: Icons.question_answer_outlined,
      color: Color(0xFF5B8DEF),
    ),
    SanghaCircle(
      'sadhana',
      'Daily Sadhana',
      'Practice, meditation & mindful routine.',
      'SANGHA-SADHANA',
      category: 'Sadhana',
      icon: Icons.self_improvement_rounded,
      color: Color(0xFFD97706),
    ),
    SanghaCircle(
      'contemplation',
      'Weekly Contemplation',
      'Shared weekly question & inward reflection.',
      'SANGHA-CONTEMPLATION',
      category: 'Contemplation',
      icon: Icons.wb_sunny_outlined,
      color: Color(0xFFD67353),
    ),
  ];

  static SanghaCircle? find(String? id) =>
      all.where((c) => c.id == id).firstOrNull;
  static SanghaCircle? fromInvitation(String input) {
    final code = parseSanghaInviteInput(input);
    return all.where((c) => c.code == code).firstOrNull;
  }
}

String? validateSanghaProfileName(String value) {
  final name = value.trim();
  if (name.length < 2 ||
      name.length > 100 ||
      !RegExp(r'\p{L}', unicode: true).hasMatch(name) ||
      RegExp(r'[@\x00-\x1f\x7f]').hasMatch(name)) {
    return 'Add a valid profile name before joining.';
  }
  return null;
}

class SanghaMember {
  const SanghaMember({
    required this.nickname,
    this.joined = const [],
    this.saved = const [],
    this.blocked = const [],
    this.agreementVersion = 0,
    this.usesProfileName = false,
  });
  final String nickname;
  final List<String> joined, saved, blocked;
  final int agreementVersion;
  final bool usesProfileName;
  bool get ready =>
      nickname.isNotEmpty && agreementVersion == sanghaAgreementVersion;

  SanghaMember copyWith({
    String? nickname,
    List<String>? joined,
    List<String>? saved,
    List<String>? blocked,
    int? agreementVersion,
    bool? usesProfileName,
  }) => SanghaMember(
    nickname: nickname ?? this.nickname,
    joined: joined ?? this.joined,
    saved: saved ?? this.saved,
    blocked: blocked ?? this.blocked,
    agreementVersion: agreementVersion ?? this.agreementVersion,
    usesProfileName: usesProfileName ?? this.usesProfileName,
  );

  factory SanghaMember.fromMap(Map<String, dynamic> map) => SanghaMember(
    nickname: map['nickname'] as String? ?? '',
    joined: List<String>.from(map['joined'] as List? ?? []),
    saved: List<String>.from(map['saved'] as List? ?? []),
    blocked: List<String>.from(map['blocked'] as List? ?? []),
    agreementVersion: map['agreementVersion'] as int? ?? 0,
    usesProfileName: map['usesProfileName'] == true,
  );
  Map<String, dynamic> toMap() => {
    'nickname': nickname,
    'joined': joined,
    'saved': saved,
    'blocked': blocked,
    'agreementVersion': agreementVersion,
    'usesProfileName': usesProfileName,
  };
}

class SanghaPost {
  const SanghaPost({
    required this.id,
    required this.circleId,
    required this.authorId,
    required this.nickname,
    required this.title,
    required this.body,
    required this.kind,
    required this.createdAt,
    this.verseId = '',
    this.verseReference = '',
    this.promptKey = '',
    this.edited = false,
    this.removed = false,
    this.locked = false,
    this.pinned = false,
  });
  final String id, circleId, authorId, nickname, title, body, kind;
  final String verseId, verseReference, promptKey;
  final DateTime createdAt;
  final bool edited, removed, locked, pinned;
}

class SanghaReply {
  const SanghaReply({
    required this.id,
    required this.authorId,
    required this.nickname,
    required this.body,
    required this.createdAt,
    this.edited = false,
    this.removed = false,
    this.parentReplyId = '',
    this.replyToId = '',
    this.replyToNickname = '',
    this.mentions = const [],
  });
  final String id, authorId, nickname, body;
  final DateTime createdAt;
  final bool edited, removed;
  final String parentReplyId, replyToId, replyToNickname;
  final List<SanghaMention> mentions;
}

class SanghaMention {
  const SanghaMention(this.uid, this.nickname, {this.replyId = ''});
  final String uid, nickname, replyId;
  Map<String, dynamic> toMap() => {
    'uid': uid,
    'nickname': nickname,
    'replyId': replyId,
  };
  factory SanghaMention.fromMap(Map<String, dynamic> map) => SanghaMention(
    map['uid'] as String,
    map['nickname'] as String,
    replyId: map['replyId'] as String? ?? '',
  );
}

List<String> sanghaSearchTokens(String text) =>
    RegExp(r'[\p{L}\p{M}\p{N}]+', unicode: true)
        .allMatches(text.toLowerCase())
        .map((m) {
          final word = m.group(0)!;
          return String.fromCharCodes(word.runes.take(64));
        })
        .toSet()
        .toList();

List<SanghaReply> sanghaThreadOrder(List<SanghaReply> replies) {
  final ordered = List<SanghaReply>.from(replies)
    ..sort((a, b) {
      final date = a.createdAt.compareTo(b.createdAt);
      return date == 0 ? a.id.compareTo(b.id) : date;
    });
  final ids = ordered.map((r) => r.id).toSet();
  final children = <String, List<SanghaReply>>{};
  final roots = <SanghaReply>[];
  for (final reply in ordered) {
    if (reply.parentReplyId.isEmpty || !ids.contains(reply.parentReplyId)) {
      roots.add(reply);
    } else {
      children.putIfAbsent(reply.parentReplyId, () => []).add(reply);
    }
  }
  final result = <SanghaReply>[];
  final visited = <String>{};
  void visit(SanghaReply reply) {
    if (!visited.add(reply.id)) return;
    result.add(reply);
    for (final child in children[reply.id] ?? const <SanghaReply>[]) {
      visit(child);
    }
  }

  for (final root in roots) {
    visit(root);
  }
  for (final reply in ordered) {
    visit(reply);
  }
  return result;
}

class SanghaReport {
  const SanghaReport({
    required this.id,
    required this.postId,
    required this.replyId,
    required this.authorId,
    required this.reason,
    required this.createdAt,
    this.circleId = '',
    this.roomId = '',
    this.messageId = '',
    this.messagePreview = '',
  });
  final String id,
      postId,
      replyId,
      authorId,
      reason,
      circleId,
      roomId,
      messageId,
      messagePreview;
  final DateTime createdAt;

  bool get isChatMessage => messageId.isNotEmpty;
}

class SanghaActivity {
  const SanghaActivity({
    required this.id,
    required this.actorId,
    required this.postId,
    required this.createdAt,
    this.seen = false,
  });
  final String id, actorId, postId;
  final DateTime createdAt;
  final bool seen;
}

class SanghaPrompt {
  SanghaPrompt.at(DateTime now) {
    final utc = now.toUtc();
    final day = DateTime.utc(utc.year, utc.month, utc.day);
    final monday = day.subtract(Duration(days: day.weekday - 1));
    key = monday.toIso8601String().substring(0, 10);
    final weeks = monday.difference(DateTime.utc(2026, 1, 5)).inDays ~/ 7;
    index = ((weeks % prompts.length) + prompts.length) % prompts.length;
  }
  late final String key;
  late final int index;
  static const prompts = [
    'Where did you notice the difference between a changing thought and the one aware of it?',
    'What does acting with care, without holding tightly to the result, look like in your day?',
    'Which teaching stayed with you after you closed the book?',
    'When did a pause help you respond with greater clarity?',
    'What is one assumption about yourself that you are ready to examine?',
    'How does listening carefully change a difficult conversation?',
    'What helped you return to study when your attention wandered?',
    'Where can kindness and discernment meet in your daily practice?',
  ];
  String text(AppLanguage language) =>
      UiCopy.translate(prompts[index], language);
}

/// Delivery state for an outgoing Sangha chat message.
enum SanghaMessageStatus { sending, sent, failed }

/// A real-time message inside either a default public circle (`sanghaCircleChats`)
/// or a private room (`sanghaMembers/_community/rooms/{id}/messages`).
class SanghaChatMessage {
  const SanghaChatMessage({
    required this.id,
    required this.uid,
    required this.nickname,
    required this.body,
    required this.createdAt,
    this.quote = '',
    this.verseId = '',
    this.verseReference = '',
    this.pending = false,
    SanghaMessageStatus? status,
    this.failureReason,
  }) : status =
           status ??
           (pending ? SanghaMessageStatus.sending : SanghaMessageStatus.sent);

  final String id, uid, nickname, body, quote, verseId, verseReference;
  final DateTime createdAt;
  final bool pending;
  final SanghaMessageStatus status;
  final String? failureReason;

  bool get isSending => status == SanghaMessageStatus.sending;
  bool get isSent => status == SanghaMessageStatus.sent;
  bool get isFailed => status == SanghaMessageStatus.failed;

  SanghaChatMessage copyWith({
    String? nickname,
    DateTime? createdAt,
    bool? pending,
    SanghaMessageStatus? status,
    String? failureReason,
    bool clearFailureReason = false,
  }) => SanghaChatMessage(
    id: id,
    uid: uid,
    nickname: nickname ?? this.nickname,
    body: body,
    createdAt: createdAt ?? this.createdAt,
    quote: quote,
    verseId: verseId,
    verseReference: verseReference,
    pending: pending ?? this.pending,
    status: status ?? this.status,
    failureReason: clearFailureReason
        ? null
        : (failureReason ?? this.failureReason),
  );
}

/// Metadata for a user-created private circle or 1:1 friend room.
class SanghaPrivateRoom {
  const SanghaPrivateRoom({
    required this.id,
    required this.name,
    this.description = '',
    required this.kind,
    required this.adminId,
    required this.members,
    this.banned = const [],
    this.inviteCode = '',
    this.closed = false,
    required this.createdAt,
    required this.updatedAt,
  });
  final String id, name, description, kind, adminId, inviteCode;
  final List<String> members, banned;
  final bool closed;
  final DateTime createdAt, updatedAt;

  bool get isCircle => kind == 'circle';
  bool get isFriend => kind == 'friend';
  String get effectiveAdminId =>
      adminId.isNotEmpty ? adminId : (members.isNotEmpty ? members.first : '');
  bool isAdmin(String? uid) =>
      uid != null && uid.isNotEmpty && effectiveAdminId == uid;
  String get shareCode => inviteCode.isNotEmpty ? inviteCode : id;
}
