import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../content_catalog.dart';
import '../services/cloud_asset_manager.dart';
import 'quiz_question.dart';

/// Exact app passages, including offline source text for references absent from
/// older reader fixtures. The asset is cached in App Data from GitHub cloud.
class QuizReferences {
  QuizReferences._(this.references, this.passages);

  final Map<String, dynamic> references;
  final Map<String, Passage> passages;
  static Future<QuizReferences>? _loading;

  static Future<QuizReferences> load() =>
      _loading ??= _load().catchError((Object error) {
        _loading = null;
        throw error;
      });

  static Future<QuizReferences> _load() async {
    String? raw;
    if (!kIsWeb) {
      raw =
          await CloudAssetManager.instance.loadTextAsset(
            CloudAssetManager.quizReferencesAssetKey,
            downloadIfMissing: true,
          ) ??
          await CloudAssetManager.instance.loadTextAsset(
            'assets/content/quiz_references.json',
          );
    } else {
      raw = await rootBundle.loadString('assets/content/quiz_references.json');
    }
    if (raw == null || raw.isEmpty) {
      throw StateError('Quiz reference archive is unavailable offline.');
    }
    final data = await compute(_decodeReferences, raw);
    return QuizReferences._(
      Map<String, dynamic>.from(data['references'] as Map),
      {
        for (final raw in data['verses'] as List)
          (raw as Map)['id'] as String: Passage(Map<String, dynamic>.from(raw)),
      },
    );
  }

  Passage resolve(QuizQuestion question, ContentCatalog catalog) {
    final ref = references[question.id] as Map?;
    if (ref == null ||
        ref['scriptureId'] != question.scriptureId ||
        ref['address'] != question.location) {
      throw StateError('Quiz reference does not match its source passage.');
    }
    final source = passages[ref['verseId']];
    if (source == null || source.original.trim().isEmpty) {
      throw StateError('Quiz source passage is unavailable.');
    }
    final fingerprint = _sourceText(source.original);
    bool matches(Passage verse) =>
        verse.scriptureId == question.scriptureId &&
        _sourceText(
          verse.original,
        ).startsWith(fingerprint.substring(0, fingerprint.length.clamp(0, 48)));
    final existing = catalog.findPassage(source.id);
    if (existing != null && matches(existing)) return existing;
    // Prose sections and legacy editions can use another internal ID. Match
    // their actual Sanskrit, never a superficially similar chapter number.
    final equivalents = catalog
        .versesFor(question.scriptureId)
        .where(matches)
        .toList();
    if (equivalents.length == 1) return equivalents.single;
    return source;
  }
}

Map<String, dynamic> _decodeReferences(String raw) =>
    jsonDecode(raw) as Map<String, dynamic>;

String _sourceText(String text) => text.replaceAll(
  RegExp(r'[\s\d०-९।॥.,:;()\[\]\u0951-\u0954\u200c\u200d]'),
  '',
);
