// Explicit opt-in, read-only verification of the configured public release.
// flutter test --no-pub --dart-define=VERIFY_LIVE_RELEASE=true test/live_scripture_release_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/firebase_options.dart';
import 'package:atmadeepa/services/content_release_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

dynamic decodeValue(Json value) {
  if (value.containsKey('nullValue')) return null;
  if (value.containsKey('integerValue')) {
    return int.parse(value['integerValue'] as String);
  }
  if (value.containsKey('doubleValue')) return value['doubleValue'];
  if (value.containsKey('booleanValue')) return value['booleanValue'];
  if (value.containsKey('arrayValue')) {
    return [
      for (final item in (value['arrayValue'] as Map)['values'] as List? ?? [])
        decodeValue(Map<String, dynamic>.from(item as Map)),
    ];
  }
  if (value.containsKey('mapValue')) {
    return decodeFields(
      Map<String, dynamic>.from(
        (value['mapValue'] as Map)['fields'] as Map? ?? {},
      ),
    );
  }
  return value['stringValue'] ?? value['timestampValue'];
}

Json decodeFields(Json fields) => fields.map(
  (key, value) =>
      MapEntry(key, decodeValue(Map<String, dynamic>.from(value as Map))),
);

class LiveHttpOverrides extends HttpOverrides {}

class PublicReleaseSource implements ContentReleaseSource {
  final client = http.Client();
  final tokens = <String, String>{};
  String get base =>
      'https://firestore.googleapis.com/v1/projects/'
      '${DefaultFirebaseOptions.android.projectId}/databases/(default)/documents/content_releases';
  Future<Json> get(Uri url) async {
    final response = await client.get(url).timeout(const Duration(seconds: 30));
    if (response.statusCode != 200) {
      throw StateError('Public read failed: ${response.statusCode}');
    }
    return jsonDecode(response.body) as Json;
  }

  @override
  Future<Json?> latest() async =>
      decodeFields((await get(Uri.parse('$base/latest')))['fields'] as Json);
  @override
  Future<List<Json>> page(
    String version,
    String collection,
    String? after,
  ) async {
    final key = '$version/$collection';
    if (after != null && !tokens.containsKey(key)) return [];
    final result = await get(
      Uri.parse('$base/$version/$collection').replace(
        queryParameters: {
          'pageSize': '250',
          'orderBy': '__name__',
          if (after != null) 'pageToken': tokens[key]!,
        },
      ),
    );
    final token = result['nextPageToken'] as String?;
    if (token != null && token.isNotEmpty) {
      tokens[key] = token;
    } else {
      tokens.remove(key);
    }
    return [
      for (final raw in result['documents'] as List? ?? [])
        {
          ...decodeFields(
            Map<String, dynamic>.from(raw['fields'] as Map? ?? {}),
          ),
          'id': (raw['name'] as String).split('/').last,
        },
    ];
  }

  @override
  Stream<String?> watchVersions() => const Stream.empty();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'published cloud edition downloads, verifies and reopens offline without authentication',
    () => HttpOverrides.runWithHttpOverrides(() async {
      final directory = await Directory.systemTemp.createTemp(
        'atmadeepa-live-release-',
      );
      final file = File('${directory.path}/content.json');
      final source = PublicReleaseSource();
      final service = ContentReleaseService(
        source: source,
        cacheFile: () async => file,
      );
      ContentReleaseService? offline;
      try {
        await service.load();
        await service.checkForUpdates();
        expect(
          service.status,
          ScriptureSyncStatus.ready,
          reason: service.failureMessage,
        );
        expect(service.pendingCatalog!.passages, isNotEmpty);
        offline = ContentReleaseService(cacheFile: () async => file);
        final restored = await offline.load();
        expect(offline.installedVersion, service.downloadedVersion);
        expect(
          restored.passages.length,
          service.pendingCatalog!.passages.length,
        );
        // Only public counts/edition are logged; there are no account credentials.
        // ignore: avoid_print
        print(
          'Verified public edition ${service.downloadedVersion}: '
          '${restored.scriptures.length} scriptures, ${restored.passages.length} verses.',
        );
      } finally {
        offline?.dispose();
        service.dispose();
        source.client.close();
        await directory.delete(recursive: true);
      }
    }, LiveHttpOverrides()),
    skip: !const bool.fromEnvironment('VERIFY_LIVE_RELEASE'),
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
