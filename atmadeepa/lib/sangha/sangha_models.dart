import 'dart:math';

import '../app_localizations.dart';

const sanghaName = 'AtmaDeep Vedanta Sangha';
const sanghaAgreementVersion = 1;

String newSanghaDraftId() {
  final random = Random.secure();
  const alphabet = 'abcdefghijklmnopqrstuvwxyz0123456789';
  return 'd${DateTime.now().microsecondsSinceEpoch}_${List.generate(12, (_) => alphabet[random.nextInt(alphabet.length)]).join()}';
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
  const SanghaCircle(this.id, this.title, this.description, this.code);
  final String id, title, description, code;

  static const all = [
    SanghaCircle(
      'welcome',
      'Welcome & Introductions',
      'Meet fellow seekers and share what brings you to Vedanta.',
      'SANGHA-WELCOME',
    ),
    SanghaCircle(
      'gita',
      'Bhagavad Gita',
      'Study the Gita together, one question and verse at a time.',
      'SANGHA-GITA',
    ),
    SanghaCircle(
      'upanishads',
      'Upanishads',
      'Explore the teachings on the Self through attentive enquiry.',
      'SANGHA-UPANISHADS',
    ),
    SanghaCircle(
      'questions',
      'Vedanta Questions',
      'A welcoming place for sincere questions, including the first ones.',
      'SANGHA-QUESTIONS',
    ),
    SanghaCircle(
      'sadhana',
      'Daily Sadhana',
      'Share practical insights from study, contemplation and daily life.',
      'SANGHA-SADHANA',
    ),
    SanghaCircle(
      'contemplation',
      'Weekly Contemplation',
      'One shared question. Space to listen, reflect and return.',
      'SANGHA-CONTEMPLATION',
    ),
  ];

  static SanghaCircle? find(String? id) =>
      all.where((c) => c.id == id).firstOrNull;
  static SanghaCircle? fromInvitation(String input) {
    final code = input.trim().toUpperCase();
    return all.where((c) => c.code == code).firstOrNull;
  }
}

const sanghaNicknames = <(String, String)>[
  ('Jijnasu', 'One who wishes to know'),
  ('Mumukshu', 'One who seeks liberation'),
  ('Sadhaka', 'One devoted to practice'),
  ('Viveka', 'Discernment'),
  ('Shraddha', 'Trust in the path of enquiry'),
  ('Shanti', 'Peace'),
  ('Maitri', 'Friendliness'),
  ('Dhyana', 'Meditation'),
];

String? validateSanghaNickname(String value) {
  final nickname = value.trim();
  if (nickname.length < 2 || nickname.length > 32) {
    return 'Use 2–32 characters for your nickname.';
  }
  if (!RegExp(r'^[A-Za-zÀ-žḀ-ỿऀ-ॿ0-9 ._\-]+$').hasMatch(nickname) ||
      !RegExp(r'[A-Za-zÀ-žḀ-ỿऀ-ॿ]').hasMatch(nickname)) {
    return 'Use letters, numbers, spaces, dots, hyphens or underscores.';
  }
  return null;
}

String? validateSanghaProfileName(String value) {
  final name = value.trim();
  if (name.length < 2 ||
      name.length > 100 ||
      !RegExp(r'\p{L}', unicode: true).hasMatch(name) ||
      RegExp(r'[@\x00-\x1f\x7f]').hasMatch(name)) {
    return 'Add a nickname or a valid profile name before joining.';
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

  /// Empty for a first-level comment; otherwise the first-level comment ID.
  /// Replying to a second-level reply keeps the same parent (never level 3).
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

/// Exact Unicode word search, including Devanagari vowel marks and verse
/// addresses. Shared by publishing, editing and query filtering.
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
  return [
    for (final root in ordered.where(
      (r) => r.parentReplyId.isEmpty || !ids.contains(r.parentReplyId),
    )) ...[root, ...ordered.where((r) => r.parentReplyId == root.id)],
  ];
}

class SanghaReport {
  const SanghaReport({
    required this.id,
    required this.postId,
    required this.replyId,
    required this.authorId,
    required this.reason,
    required this.createdAt,
  });
  final String id, postId, replyId, authorId, reason;
  final DateTime createdAt;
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

/// A stable Monday-based UTC week avoids different threads across time zones.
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
