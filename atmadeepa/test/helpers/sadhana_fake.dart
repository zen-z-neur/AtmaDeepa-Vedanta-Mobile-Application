import 'dart:async';

import 'package:atmadeepa/services/sadhana_experience_repository.dart';

class TestSadhanaExperienceRepository implements SadhanaExperienceRepository {
  final Map<String, SadhanaExperience> items = {};
  final StreamController<void> _changes = StreamController<void>.broadcast();

  bool fail = false;
  int watchCalls = 0;
  int loadMoreCalls = 0;
  SadhanaExperience? lastCursor;

  List<SadhanaExperience> _matching(String practiceId) {
    final list = items.values.where((e) => e.practiceId == practiceId).toList()
      ..sort((a, b) {
        final cmp = b.createdAt.compareTo(a.createdAt);
        return cmp == 0 ? b.id.compareTo(a.id) : cmp;
      });
    return list;
  }

  void _emit() {
    if (!_changes.isClosed) _changes.add(null);
  }

  void seed(SadhanaExperience experience) {
    items[experience.id] = experience;
    _emit();
  }

  @override
  Stream<List<SadhanaExperience>> watchLatest(
    String practiceId, {
    int limit = 15,
  }) async* {
    watchCalls++;
    if (fail) throw StateError('Experiences unavailable.');
    yield _matching(practiceId).take(limit).toList(growable: false);
    await for (final _ in _changes.stream) {
      yield _matching(practiceId).take(limit).toList(growable: false);
    }
  }

  @override
  Future<List<SadhanaExperience>> loadMore(
    String practiceId,
    SadhanaExperience after, {
    int limit = 15,
  }) async {
    loadMoreCalls++;
    lastCursor = after;
    if (fail) throw StateError('Could not load more.');
    final sorted = _matching(practiceId);
    final idx = sorted.indexWhere((e) => e.id == after.id);
    if (idx == -1) return const [];
    return sorted.skip(idx + 1).take(limit).toList(growable: false);
  }

  @override
  Future<String> share(String uid, SadhanaExperience experience) async {
    if (fail) throw StateError('Share failed.');
    final validation = validateSadhanaExperience(experience.body);
    if (validation != null) throw StateError(validation);
    final id = experience.id.isEmpty ? newSadhanaExperienceId() : experience.id;
    items[id] = SadhanaExperience(
      id: id,
      practiceId: experience.practiceId,
      authorId: uid,
      authorName: experience.authorName,
      authorAvatarUrl: experience.authorAvatarUrl,
      body: experience.body.trim(),
      createdAt: experience.createdAt,
    );
    _emit();
    return id;
  }

  @override
  Future<void> edit(String id, String body) async {
    if (fail) throw StateError('Edit failed.');
    final existing = items[id]!;
    items[id] = existing.copyWith(
      body: body.trim(),
      edited: true,
      updatedAt: DateTime.now(),
    );
    _emit();
  }

  @override
  Future<void> remove(String id) async {
    if (fail) throw StateError('Delete failed.');
    final existing = items[id]!;
    items[id] = existing.copyWith(
      body: '',
      removed: true,
      updatedAt: DateTime.now(),
    );
    _emit();
  }

  Future<void> close() => _changes.close();
}
