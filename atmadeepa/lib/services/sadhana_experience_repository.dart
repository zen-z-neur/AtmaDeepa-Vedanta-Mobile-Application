import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

/// Client-side generated ID for idempotent experience publishing.
String newSadhanaExperienceId() {
  final random = Random.secure();
  const alphabet = 'abcdefghijklmnopqrstuvwxyz0123456789';
  return 'sx_${DateTime.now().microsecondsSinceEpoch}_${List.generate(10, (_) => alphabet[random.nextInt(alphabet.length)]).join()}';
}

/// Validates experience copy before sending it to storage.
String? validateSadhanaExperience(String value, {int maxCharacters = 4000}) {
  final trimmed = value.trim();
  if (trimmed.isEmpty) {
    return 'Write a few words before sharing.';
  }
  if (trimmed.runes.length > maxCharacters) {
    return 'Please shorten your contribution or share it in smaller parts.';
  }
  return null;
}

/// A standalone reflection/experience shared under a Sādhana practice.
/// Kept completely separate from Community Sangha discussions, threads, or replies.
class SadhanaExperience {
  const SadhanaExperience({
    required this.id,
    required this.practiceId,
    required this.authorId,
    required this.authorName,
    this.authorAvatarUrl = '',
    required this.body,
    required this.createdAt,
    this.updatedAt,
    this.edited = false,
    this.removed = false,
  });

  final String id;
  final String practiceId;
  final String authorId;
  final String authorName;
  final String authorAvatarUrl;
  final String body;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final bool edited;
  final bool removed;

  SadhanaExperience copyWith({
    String? id,
    String? body,
    DateTime? updatedAt,
    bool? edited,
    bool? removed,
  }) => SadhanaExperience(
    id: id ?? this.id,
    practiceId: practiceId,
    authorId: authorId,
    authorName: authorName,
    authorAvatarUrl: authorAvatarUrl,
    body: body ?? this.body,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    edited: edited ?? this.edited,
    removed: removed ?? this.removed,
  );
}

abstract interface class SadhanaExperienceRepository {
  Stream<List<SadhanaExperience>> watchLatest(
    String practiceId, {
    int limit = 15,
  });

  Future<List<SadhanaExperience>> loadMore(
    String practiceId,
    SadhanaExperience after, {
    int limit = 15,
  });

  Future<String> share(String uid, SadhanaExperience experience);

  Future<void> edit(String id, String body);

  Future<void> remove(String id);
}

class FirestoreSadhanaExperienceRepository
    implements SadhanaExperienceRepository {
  FirestoreSadhanaExperienceRepository([this._firestore]);

  final FirebaseFirestore? _firestore;

  FirebaseFirestore get _db {
    if (_firestore != null) return _firestore;
    if (Firebase.apps.isEmpty) {
      throw StateError(
        'Experiences are unavailable right now. Please reconnect and try again.',
      );
    }
    return FirebaseFirestore.instance;
  }

  CollectionReference<Map<String, dynamic>> get _collection =>
      _db.collection('sadhanaExperiences');

  Query<Map<String, dynamic>> _practiceQuery(String practiceId) => _collection
      .where('practiceId', isEqualTo: practiceId)
      .orderBy('createdAt', descending: true)
      .orderBy(FieldPath.documentId, descending: true);

  SadhanaExperience _fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final m = doc.data() ?? const <String, dynamic>{};
    DateTime asDate(dynamic raw) =>
        raw is Timestamp ? raw.toDate() : DateTime.now();
    return SadhanaExperience(
      id: doc.id,
      practiceId: m['practiceId'] as String? ?? '',
      authorId: m['authorId'] as String? ?? '',
      authorName: m['authorName'] as String? ?? 'Seeker',
      authorAvatarUrl: m['authorAvatarUrl'] as String? ?? '',
      body: m['body'] as String? ?? '',
      createdAt: asDate(m['createdAt']),
      updatedAt: m['updatedAt'] is Timestamp
          ? (m['updatedAt'] as Timestamp).toDate()
          : null,
      edited: m['edited'] == true,
      removed: m['removed'] == true,
    );
  }

  @override
  Stream<List<SadhanaExperience>> watchLatest(
    String practiceId, {
    int limit = 15,
  }) =>
      _practiceQuery(practiceId)
          .limit(limit.clamp(1, 30))
          .snapshots()
          .map((snap) => snap.docs.map(_fromDoc).toList(growable: false));

  @override
  Future<List<SadhanaExperience>> loadMore(
    String practiceId,
    SadhanaExperience after, {
    int limit = 15,
  }) async {
    final snap = await _practiceQuery(practiceId)
        .startAfter([Timestamp.fromDate(after.createdAt), after.id])
        .limit(limit.clamp(1, 30))
        .get()
        .timeout(const Duration(seconds: 18));
    return snap.docs.map(_fromDoc).toList(growable: false);
  }

  @override
  Future<String> share(String uid, SadhanaExperience experience) async {
    final validation = validateSadhanaExperience(experience.body);
    if (validation != null) throw StateError(validation);
    final ref = _collection.doc(experience.id.isEmpty ? null : experience.id);
    final safeBody = experience.body.trim();
    final safeName = experience.authorName.trim().isEmpty
        ? 'Seeker'
        : experience.authorName.trim();
    final safeAvatar = experience.authorAvatarUrl.length <= 180000
        ? experience.authorAvatarUrl
        : '';

    await _db
        .runTransaction((tx) async {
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
            'practiceId': experience.practiceId,
            'authorId': uid,
            'authorName': safeName.length > 100
                ? safeName.substring(0, 100)
                : safeName,
            'authorAvatarUrl': safeAvatar,
            'body': safeBody,
            'edited': false,
            'removed': false,
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        })
        .timeout(const Duration(seconds: 18));
    return ref.id;
  }

  @override
  Future<void> edit(String id, String body) async {
    final validation = validateSadhanaExperience(body);
    if (validation != null) throw StateError(validation);
    final ref = _collection.doc(id);
    await _db
        .runTransaction((tx) async {
          await tx.get(ref);
          tx.update(ref, {
            'body': body.trim(),
            'edited': true,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        })
        .timeout(const Duration(seconds: 18));
  }

  @override
  Future<void> remove(String id) async {
    final ref = _collection.doc(id);
    await _db
        .runTransaction((tx) async {
          await tx.get(ref);
          tx.update(ref, {
            'body': '',
            'removed': true,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        })
        .timeout(const Duration(seconds: 18));
  }

  static String errorMessage(Object error) {
    if (error is TimeoutException) {
      return 'Connection timed out. Please try again.';
    }
    if (error is FirebaseException) {
      return switch (error.code) {
        'unavailable' || 'network-request-failed' =>
          'Connection lost. Please check your network.',
        'permission-denied' => 'Please sign in to share or view experiences.',
        _ => 'Could not sync right now. Please try again.',
      };
    }
    if (error is StateError) return error.message;
    return 'Something went wrong. Please try again.';
  }
}
