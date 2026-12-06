import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../widgets/atma_loading_indicator.dart';
import '../widgets/atma_skeletons.dart';
import 'cloud_asset_manifest.g.dart';

/// Summary of a delta asset sync against remote `cloud_data/manifest.json`.
class AssetSyncResult {
  const AssetSyncResult({
    this.added = 0,
    this.updated = 0,
    this.deleted = 0,
    this.unchanged = 0,
    this.changedKeys = const <String>{},
  });

  final int added;
  final int updated;
  final int deleted;
  final int unchanged;
  final Set<String> changedKeys;

  bool get hasChanges => added > 0 || updated > 0 || deleted > 0;
}

/// Byte-accurate download progress snapshot for [CloudAssetManager].
class CloudDownloadProgress {
  const CloudDownloadProgress({
    required this.downloadedBytes,
    required this.totalBytes,
    required this.completedFiles,
    required this.totalFiles,
    required this.currentAssetLabel,
  });

  final int downloadedBytes;
  final int totalBytes;
  final int completedFiles;
  final int totalFiles;
  final String currentAssetLabel;

  double get downloadedMb => downloadedBytes / (1024 * 1024);
  double get totalMb => totalBytes / (1024 * 1024);

  double get fraction =>
      totalBytes > 0 ? (downloadedBytes / totalBytes).clamp(0.0, 1.0) : 0.0;

  String get formattedMbProgress =>
      '${downloadedMb.toStringAsFixed(2)} MB / ${totalMb.toStringAsFixed(2)} MB';
}

/// CloudAssetManager streams and caches scripture data and optional media from
/// GitHub cloud storage into the device's App Data directory. Scripture is the
/// only initial download; covers, artwork, and audio load when requested.
///
/// Only lightweight icons, fonts, and essential UI elements stay inside the APK
/// bundle, while all heavy data lives in App Data and works 100% offline once
/// downloaded.
class CloudAssetManager {
  CloudAssetManager._();
  static final CloudAssetManager instance = CloudAssetManager._();

  static const String githubRawBaseUrl =
      'https://raw.githubusercontent.com/zen-z-neur/AtmaDeepa-Vedanta-Mobile-Application/main/cloud_data';

  static const String legacyGithubRawBaseUrl =
      'https://raw.githubusercontent.com/zen-z-neur/AtmaDeepa-Vedanta-Mobile-Application/main/atmadeepa';

  static const String cachePrefKey = 'atmadeepa_cloud_assets_cached_v2';

  static const String scriptureCorpusAssetKey =
      'assets/content/ui_fixture.json.gz';
  static const String splitCatalogIndexAssetKey =
      'assets/content/catalog_index.json.gz';
  static const String splitSearchIndexAssetKey =
      'assets/content/search_index.json.gz';
  static String splitScriptureAssetKey(String scriptureId) =>
      'assets/content/scriptures/$scriptureId.json.gz';
  static const String quizReferencesAssetKey =
      'assets/content/quiz_references.json.gz';
  static const String tanpuraAssetKey = 'assets/audio/tanpura_chant_bg.mp3';

  http.Client _client = http.Client();
  SharedPreferencesAsync? _prefs;
  String? _cacheDirPath;
  bool _initialized = false;
  final Map<String, Future<File?>> _activeDownloads = {};
  final Map<String, File> _fileMemo = {};
  final Set<String> _missingMemo = {};
  final Map<String, int> _negativeCooldownMs = {};

  /// Monotonically incremented whenever delta sync adds, updates, or deletes
  /// an asset so widgets using [CloudAssetImage] or cover thumbnails rebuild.
  final ValueNotifier<int> assetRevision = ValueNotifier<int>(0);

  /// Compressed scripture & quiz corpora hosted in cloud_data/
  static const List<String> contentAssets = [
    scriptureCorpusAssetKey,
    quizReferencesAssetKey,
  ];

  /// All scripture covers hosted on GitHub
  static const List<String> scriptureCovers = [
    'assets/covers/aitareya.webp',
    'assets/covers/aparokshanubhuti.webp',
    'assets/covers/ashtavakra_gita.webp',
    'assets/covers/atmabodha.webp',
    'assets/covers/avadhuta_gita.webp',
    'assets/covers/bhaja_govindam.webp',
    'assets/covers/brahma_sutras.webp',
    'assets/covers/brihadaranyaka.webp',
    'assets/covers/category_gita.webp',
    'assets/covers/category_prakarana.webp',
    'assets/covers/category_sutras.webp',
    'assets/covers/category_upanishads.webp',
    'assets/covers/chandogya.webp',
    'assets/covers/cover_default.webp',
    'assets/covers/drik_drishya_viveka.webp',
    'assets/covers/gita.webp',
    'assets/covers/isha.webp',
    'assets/covers/kaivalya.webp',
    'assets/covers/katha.webp',
    'assets/covers/kena.webp',
    'assets/covers/mandukya.webp',
    'assets/covers/mundaka.webp',
    'assets/covers/nirvana_shatkam.webp',
    'assets/covers/prashna.webp',
    'assets/covers/shvetashvatara.webp',
    'assets/covers/taittiriya.webp',
    'assets/covers/tattvabodha.webp',
    'assets/covers/vivekachudamani.webp',
  ];

  /// Vedantic concept art hosted on GitHub
  static const List<String> conceptIllustrations = [
    'assets/concepts/concept_adhyasa.webp',
    'assets/concepts/concept_arundhati.webp',
    'assets/concepts/concept_avastha_traya.webp',
    'assets/concepts/concept_drik_drishya.webp',
    'assets/concepts/concept_ghatakasha.webp',
    'assets/concepts/concept_karma_ishvara.webp',
    'assets/concepts/concept_karya_karana.webp',
    'assets/concepts/concept_pancha_koshas.webp',
    'assets/concepts/concept_pratibimba.webp',
    'assets/concepts/concept_satya_mithya.webp',
    'assets/concepts/Gemini_Generated_Image_p5jtdhp5jtdhp5jt.webp',
    'assets/concepts/Gemini_Generated_Image_vk84bevk84bevk84.webp',
  ];

  /// Inner state guidance artwork hosted on GitHub
  static const List<String> innerStateIllustrations = [
    'assets/inner_states/state_anger.webp',
    'assets/inner_states/state_anger_female.webp',
    'assets/inner_states/state_anger_male.webp',
    'assets/inner_states/state_doubt.webp',
    'assets/inner_states/state_doubt_female.webp',
    'assets/inner_states/state_doubt_male.webp',
    'assets/inner_states/state_fear.webp',
    'assets/inner_states/state_fear_female.webp',
    'assets/inner_states/state_fear_male.webp',
    'assets/inner_states/state_grateful.webp',
    'assets/inner_states/state_grateful_female.webp',
    'assets/inner_states/state_grateful_male.webp',
    'assets/inner_states/state_lonely.webp',
    'assets/inner_states/state_lonely_female.webp',
    'assets/inner_states/state_lonely_male.webp',
    'assets/inner_states/state_peace.webp',
    'assets/inner_states/state_peace_female.webp',
    'assets/inner_states/state_peace_male.webp',
    'assets/inner_states/state_restless.webp',
    'assets/inner_states/state_restless_female.webp',
    'assets/inner_states/state_restless_male.webp',
    'assets/inner_states/state_sorrow.webp',
    'assets/inner_states/state_sorrow_female.webp',
    'assets/inner_states/state_sorrow_male.webp',
    'assets/inner_states/state_weary.webp',
    'assets/inner_states/state_weary_female.webp',
    'assets/inner_states/state_weary_male.webp',
  ];

  /// Required first-launch audio (tanpura drone + default classical Indian track)
  static const List<String> requiredAudioAssets = [
    tanpuraAssetKey,
    'assets/audio/sadhana/music/sources.json',
    'assets/audio/sadhana/music/classical_indian/raag_bhairav.mp3',
  ];

  /// Additional Sadhana tracks cached into App Data on demand when selected
  static const List<String> onDemandAudioAssets = kOnDemandCloudAssets;

  /// Full library inventory used by explicit full-library prefetch operations.
  /// Normal first launch fetches only [startupAssets].
  static const List<String> allAssets = kRequiredCloudAssets;

  /// Only the compressed split catalog index and initial Tattvabodha text.
  /// Remaining scriptures, images, quiz references, and music load on demand
  /// so the app opens fast.
  static const List<String> startupAssets = [
    splitCatalogIndexAssetKey,
    'assets/content/scriptures/tattvabodha.json.gz',
  ];

  static const Map<String, int> _fallbackByteSizes = {
    splitCatalogIndexAssetKey: 242085,
    'assets/content/scriptures/tattvabodha.json.gz': 64243,
  };

  static final Set<String> knownAssetKeys = {
    ...allAssets,
    ...contentAssets,
    ...onDemandAudioAssets,
    splitCatalogIndexAssetKey,
    splitSearchIndexAssetKey,
  };

  static int _expectedBytesFor(String asset) =>
      kCloudAssetByteSizes[asset] ?? _fallbackByteSizes[asset] ?? 0;

  int get totalRequiredBytes => kTotalRequiredCloudBytes;
  int get totalStartupBytes => startupAssets.fold<int>(
    0,
    (total, asset) => total + _expectedBytesFor(asset),
  );

  bool _isCached = false;
  bool _fullAssetsCacheValidated = false;
  bool? isAssetsCachedOverride;
  bool ignoreWorkspaceFiles = false;

  bool get isAssetsCached {
    if (kIsWeb) return true;
    if (isAssetsCachedOverride != null) return isAssetsCachedOverride!;
    if (!_fullAssetsCacheValidated) {
      _isCached = checkAllAssetsOnDisk();
      _fullAssetsCacheValidated = true;
    }
    return _isCached;
  }

  /// True if the primary scripture corpus is already available in App Data or
  /// workspace (safe to open Reader / Home offline).
  bool get hasScriptureCorpusCached {
    if (kIsWeb) return true;
    return hasCachedFile(splitCatalogIndexAssetKey) ||
        hasCachedFile(scriptureCorpusAssetKey) ||
        hasCachedFile('assets/content/ui_fixture.json');
  }

  bool get isStartupContentCached {
    if (kIsWeb) return true;
    if (isAssetsCachedOverride != null) return isAssetsCachedOverride!;
    if (hasCachedFile(splitCatalogIndexAssetKey)) {
      return startupAssets.every(hasCachedFile);
    }
    final hasLegacyCorpus =
        hasCachedFile(scriptureCorpusAssetKey) ||
        hasCachedFile('assets/content/ui_fixture.json');
    return hasLegacyCorpus;
  }

  bool checkAllAssetsOnDisk() {
    if (kIsWeb) return true;
    for (final asset in allAssets) {
      if (!hasCachedFile(asset)) return false;
    }
    return true;
  }

  static bool isKnownAsset(String pathOrUrl) {
    if (pathOrUrl.startsWith('http://') || pathOrUrl.startsWith('https://')) {
      return true;
    }
    final key = instance.normalizeKey(pathOrUrl);
    return knownAssetKeys.contains(key) ||
        (key.startsWith('assets/content/scriptures/') &&
            key.endsWith('.json.gz'));
  }

  @visibleForTesting
  void resetForTesting({
    http.Client? httpClient,
    String? cacheDirPath,
    bool ignoreWorkspace = false,
  }) {
    _client = httpClient ?? http.Client();
    _cacheDirPath = cacheDirPath;
    _initialized = false;
    _isCached = false;
    _fullAssetsCacheValidated = false;
    isAssetsCachedOverride = null;
    ignoreWorkspaceFiles = ignoreWorkspace;
    _activeDownloads.clear();
    _activeManifestSync = null;
    _fileMemo.clear();
    _missingMemo.clear();
    _negativeCooldownMs.clear();
  }

  /// Initialize the manager. Safe to call multiple times.
  Future<void> initialize({
    http.Client? client,
    SharedPreferencesAsync? prefs,
    String? customCacheDirPath,
  }) async {
    if (client != null) _client = client;
    if (prefs != null) _prefs = prefs;
    if (customCacheDirPath != null) {
      if (_cacheDirPath != customCacheDirPath) {
        _fileMemo.clear();
        _missingMemo.clear();
        _isCached = false;
        _fullAssetsCacheValidated = false;
      }
      _cacheDirPath = customCacheDirPath;
    } else if (!kIsWeb && _cacheDirPath == null) {
      try {
        final docs = await getApplicationDocumentsDirectory();
        final dir = Directory(p.join(docs.path, 'atmadeepa_assets'));
        if (!await dir.exists()) {
          await dir.create(recursive: true);
        }
        _cacheDirPath = dir.path;
      } catch (e) {
        final tempDir = Directory(
          p.join(Directory.systemTemp.path, 'atmadeepa_assets'),
        );
        if (!await tempDir.exists()) {
          await tempDir.create(recursive: true);
        }
        _cacheDirPath = tempDir.path;
      }
    }
    _fullAssetsCacheValidated = false;
    try {
      _prefs ??= SharedPreferencesAsync();
      _isCached = await _prefs!.getBool(cachePrefKey) ?? false;
    } catch (_) {}
    _initialized = true;
  }

  /// Normalizes an asset path or URL to its canonical relative key
  /// (e.g. 'assets/covers/gita.webp' or 'assets/audio/tanpura_chant_bg.mp3').
  String normalizeKey(String pathOrUrl) {
    var clean = pathOrUrl.trim().replaceAll('\\', '/');
    if (clean.startsWith('http://') || clean.startsWith('https://')) {
      final uri = Uri.tryParse(clean);
      if (uri != null && uri.pathSegments.isNotEmpty) {
        final assetsIdx = uri.pathSegments.indexOf('assets');
        final cloudIdx = uri.pathSegments.indexOf('cloud_data');
        if (assetsIdx != -1) {
          clean = uri.pathSegments.sublist(assetsIdx).join('/');
        } else if (cloudIdx != -1 && cloudIdx + 1 < uri.pathSegments.length) {
          clean = 'assets/${uri.pathSegments.sublist(cloudIdx + 1).join('/')}';
        } else {
          clean = 'assets/covers/${uri.pathSegments.last}';
        }
      }
    } else if (clean.contains('atmadeepa/assets/')) {
      clean = clean.substring(clean.indexOf('assets/'));
    } else if (clean.contains('cloud_data/')) {
      clean = 'assets/${clean.substring(clean.indexOf('cloud_data/') + 11)}';
    }
    while (clean.startsWith('/')) {
      clean = clean.substring(1);
    }
    if (!clean.startsWith('assets/')) {
      clean = 'assets/$clean';
    }
    return clean;
  }

  String _cloudRelativePath(String normalizedKey) {
    return normalizedKey.startsWith('assets/')
        ? normalizedKey.substring('assets/'.length)
        : normalizedKey;
  }

  /// Converts any asset path or ID to its corresponding GitHub cloud URL.
  String getCloudUrl(String pathOrUrl) {
    if (pathOrUrl.startsWith('http://') || pathOrUrl.startsWith('https://')) {
      return pathOrUrl;
    }
    final key = normalizeKey(pathOrUrl);
    return '$githubRawBaseUrl/${_cloudRelativePath(key)}';
  }

  String _legacyCloudUrl(String pathOrUrl) {
    final key = normalizeKey(pathOrUrl);
    return '$legacyGithubRawBaseUrl/$key';
  }

  File? _existingNonEmptyFile(String path) {
    final file = File(path);
    if (file.existsSync() && file.lengthSync() > 0) {
      return file;
    }
    return null;
  }

  File? _lookupKeyOnDisk(String key) {
    // 1. App Data directory (primary production location)
    if (_cacheDirPath != null) {
      final cached = _existingNonEmptyFile(p.join(_cacheDirPath!, key));
      if (cached != null) return cached;
    }

    // 2. Local workspace fallback (for flutter test & dev workspace runs)
    if (!ignoreWorkspaceFiles &&
        (_cacheDirPath == null ||
            kDebugMode ||
            Platform.environment.containsKey('FLUTTER_TEST'))) {
      final cloudRel = _cloudRelativePath(key);
      for (final candidate in <String>[
        'cloud_data/$cloudRel',
        '../cloud_data/$cloudRel',
        key,
        'atmadeepa/$key',
      ]) {
        final found = _existingNonEmptyFile(candidate);
        if (found != null) return found;
      }
    }
    return null;
  }

  static const List<String> _imageExtensions = [
    '.jpg',
    '.jpeg',
    '.png',
    '.webp',
    '.gif',
    '.avif',
    '.bmp',
  ];

  /// Removes [pathOrUrl] from the in-memory file memo (e.g. if evicted from disk).
  void invalidateCachedFile(String pathOrUrl) {
    if (kIsWeb || pathOrUrl.trim().isEmpty) return;
    _fileMemo.remove(normalizeKey(pathOrUrl));
  }

  /// Synchronously checks if an asset exists in App Data (or local dev workspace).
  File? getCachedFile(String pathOrUrl) {
    if (kIsWeb || pathOrUrl.trim().isEmpty) return null;
    final key = normalizeKey(pathOrUrl);
    final memo = _fileMemo[key];
    if (memo != null) {
      final allowedByScope =
          !ignoreWorkspaceFiles ||
          _cacheDirPath == null ||
          p.isWithin(_cacheDirPath!, memo.path);
      if (allowedByScope) {
        return memo;
      }
      _fileMemo.remove(key);
    }
    if (_missingMemo.contains(key)) {
      return null;
    }

    final exact = _lookupKeyOnDisk(key);
    if (exact != null) {
      _fileMemo[key] = exact;
      return exact;
    }

    // Check alternate image extensions (.jpg, .png, .webp, .avif, .gif, .bmp, etc.)
    final dotIdx = key.lastIndexOf('.');
    if (dotIdx > key.lastIndexOf('/')) {
      final currentExt = key.substring(dotIdx).toLowerCase();
      if (_imageExtensions.contains(currentExt)) {
        final stem = key.substring(0, dotIdx);
        for (final ext in _imageExtensions) {
          if (ext == currentExt) continue;
          final alt = _lookupKeyOnDisk('$stem$ext');
          if (alt != null) {
            _fileMemo[key] = alt;
            return alt;
          }
        }
      }
    }

    _missingMemo.add(key);
    return null;
  }

  /// Triggers a deduplicated non-blocking background download into App Data
  /// when a cloud/network asset is not yet cached locally.
  void cacheAssetInBackground(String pathOrUrl) {
    if (kIsWeb || pathOrUrl.trim().isEmpty) return;
    if (Platform.environment.containsKey('FLUTTER_TEST')) return;
    final key = normalizeKey(pathOrUrl);
    if (_activeDownloads.containsKey(key) || getCachedFile(pathOrUrl) != null) {
      return;
    }
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final blockedUntil = _negativeCooldownMs[key] ?? 0;
    if (nowMs < blockedUntil) return;
    unawaited(downloadAsset(pathOrUrl));
  }

  /// Returns true if the file is cached locally on device.
  bool hasCachedFile(String pathOrUrl) {
    return getCachedFile(pathOrUrl) != null;
  }

  /// Streams and caches an asset from GitHub cloud into App Data.
  /// Deduplicates parallel requests for the same asset and avoids buffering
  /// large files in RAM. Set [forceRefresh] to overwrite an updated file.
  Future<File?> downloadAsset(
    String pathOrUrl, {
    bool forceRefresh = false,
    bool notifyRevision = true,
    String? cacheBuster,
    void Function(int deltaBytes)? onBytesReceived,
  }) async {
    if (kIsWeb) return null;
    if (!forceRefresh) {
      final cached = getCachedFile(pathOrUrl);
      if (cached != null) {
        return cached;
      }
    }
    _fullAssetsCacheValidated = false;

    final key = normalizeKey(pathOrUrl);
    if (!forceRefresh && _activeDownloads.containsKey(key)) {
      return _activeDownloads[key];
    }

    final completer = Completer<File?>();
    _activeDownloads[key] = completer.future;

    try {
      if (!_initialized || _cacheDirPath == null) {
        await initialize();
      }
      final dest = File(p.join(_cacheDirPath!, key));
      final parent = dest.parent;
      if (!parent.existsSync()) {
        parent.createSync(recursive: true);
      }

      Uri buildUri(String rawUrl) {
        final uri = Uri.parse(rawUrl);
        if (cacheBuster == null || cacheBuster.isEmpty) return uri;
        return uri.replace(
          queryParameters: {...uri.queryParameters, 'v': cacheBuster},
        );
      }

      final trimmedInput = pathOrUrl.trim();
      final isDirectHttp =
          trimmedInput.startsWith('http://') ||
          trimmedInput.startsWith('https://');
      final wasAlreadyCached = !forceRefresh && getCachedFile(key) != null;

      File? downloaded;
      if (isDirectHttp) {
        try {
          downloaded = await _streamToFile(
            buildUri(trimmedInput),
            dest,
            onBytesReceived: onBytesReceived,
          );
        } catch (_) {}
      }

      downloaded ??= await _streamToFile(
        buildUri(getCloudUrl(key)),
        dest,
        onBytesReceived: onBytesReceived,
      );

      // Fallback to legacy path if cloud_data returned 404 for older assets
      if (downloaded == null && !key.endsWith('.gz')) {
        final legacyUri = buildUri(_legacyCloudUrl(key));
        if (legacyUri.toString() != buildUri(getCloudUrl(key)).toString()) {
          downloaded = await _streamToFile(
            legacyUri,
            dest,
            onBytesReceived: onBytesReceived,
          );
        }
      }

      if (downloaded != null && downloaded.existsSync()) {
        _fullAssetsCacheValidated = false;
        _fileMemo[key] = downloaded;
        _missingMemo.remove(key);
        final dotIdx = key.lastIndexOf('.');
        if (dotIdx > key.lastIndexOf('/')) {
          final stem = key.substring(0, dotIdx);
          for (final ext in _imageExtensions) {
            _missingMemo.remove('$stem$ext');
          }
        }
        _negativeCooldownMs.remove(key);
        if (forceRefresh) {
          try {
            FileImage(downloaded).evict();
          } catch (_) {}
        }
        if (notifyRevision && (!wasAlreadyCached || forceRefresh)) {
          assetRevision.value++;
        }
      } else {
        _negativeCooldownMs[key] =
            DateTime.now().millisecondsSinceEpoch + 60000;
      }

      completer.complete(downloaded);
      return downloaded;
    } catch (e) {
      debugPrint('CloudAssetManager download notice for $pathOrUrl: $e');
      completer.complete(null);
      return null;
    } finally {
      _activeDownloads.remove(key);
    }
  }

  Future<File?> _streamToFile(
    Uri uri,
    File dest, {
    void Function(int deltaBytes)? onBytesReceived,
  }) async {
    final temp = File('${dest.path}.tmp');
    final backup = File('${dest.path}.bak');
    var movedOriginalToBackup = false;
    IOSink? sink;
    try {
      final request = http.Request('GET', uri);
      final response = await _client
          .send(request)
          .timeout(const Duration(seconds: 30));
      if (response.statusCode != 200) {
        await response.stream.drain<void>();
        return null;
      }

      sink = temp.openWrite();
      var bytesWritten = 0;
      await for (final chunk in response.stream.timeout(
        const Duration(seconds: 30),
      )) {
        if (chunk.isEmpty) continue;
        sink.add(chunk);
        bytesWritten += chunk.length;
        onBytesReceived?.call(chunk.length);
      }
      await sink.flush();
      await sink.close();
      sink = null;

      if (bytesWritten == 0 || !temp.existsSync() || temp.lengthSync() == 0) {
        if (temp.existsSync()) temp.deleteSync();
        return null;
      }

      if (dest.existsSync()) {
        if (backup.existsSync()) backup.deleteSync();
        await dest.rename(backup.path);
        movedOriginalToBackup = true;
      }
      await temp.rename(dest.path);
      if (movedOriginalToBackup && backup.existsSync()) {
        try {
          backup.deleteSync();
        } catch (_) {}
      }
      return dest;
    } catch (e) {
      try {
        await sink?.close();
      } catch (_) {}
      try {
        if (temp.existsSync()) temp.deleteSync();
      } catch (_) {}
      if (movedOriginalToBackup && !dest.existsSync() && backup.existsSync()) {
        try {
          backup.renameSync(dest.path);
        } catch (_) {}
      }
      rethrow;
    }
  }

  /// Reads a text/JSON asset from App Data (or workspace fallback),
  /// transparently decompressing `.gz` files on a background isolate.
  Future<String?> loadTextAsset(
    String pathOrUrl, {
    bool downloadIfMissing = false,
  }) async {
    if (kIsWeb) return null;
    final key = normalizeKey(pathOrUrl);
    File? file = getCachedFile(key);

    if (file == null && !key.endsWith('.gz')) {
      file = getCachedFile('$key.gz');
    }
    if (file == null && key.endsWith('.gz')) {
      file = getCachedFile(key.substring(0, key.length - 3));
    }

    if (file == null && downloadIfMissing) {
      file = await downloadAsset(key);
      if (file == null && !key.endsWith('.gz')) {
        file = await downloadAsset('$key.gz');
      }
    }

    if (file == null) return null;
    final filePath = file.path;
    return Isolate.run(() => _readTextFileSync(filePath));
  }

  /// Ensures an audio asset is stored in App Data, downloading it on demand
  /// if not yet cached.
  Future<File?> ensureAudioFile(String assetPath) async {
    if (kIsWeb) return null;
    final key = normalizeKey(assetPath);
    final cached = getCachedFile(key);
    if (cached != null) return cached;
    return downloadAsset(key);
  }

  /// Prefetches required cloud assets into App Data with real-time progress.
  /// By default this preserves the full-library behavior; startup can pass its
  /// smaller scripture-only set so optional media never delays page access.
  Future<bool> prefetchAllAssets({
    List<String>? assets,
    void Function(int completed, int total, String assetName)? onProgress,
    void Function(CloudDownloadProgress progress)? onByteProgress,
  }) async {
    if (kIsWeb) {
      _isCached = true;
      _fullAssetsCacheValidated = true;
      return true;
    }
    try {
      if (!_initialized) await initialize();
      final selectedAssets = assets ?? allAssets;
      final isFullLibrarySelection =
          selectedAssets.length == allAssets.length &&
          allAssets.every(selectedAssets.contains);
      final totalFiles = selectedAssets.length;
      var completedFiles = 0;
      var totalBytes = assets == null ? kTotalRequiredCloudBytes : 0;
      if (totalBytes <= 0) {
        totalBytes = selectedAssets.fold<int>(
          0,
          (sum, asset) => sum + _expectedBytesFor(asset),
        );
      }

      var downloadedBytes = 0;
      final missing = <String>[];
      for (final asset in selectedAssets) {
        final existing = getCachedFile(asset);
        if (existing != null) {
          completedFiles++;
          final expected = _expectedBytesFor(asset);
          final actual = existing.lengthSync();
          downloadedBytes += expected > 0 ? math.min(actual, expected) : actual;
        } else {
          missing.add(asset);
        }
      }
      if (isFullLibrarySelection && missing.isNotEmpty) {
        _isCached = false;
        _fullAssetsCacheValidated = false;
      }

      void emit(String label, {bool force = false}) {
        if (downloadedBytes > totalBytes) {
          totalBytes = downloadedBytes;
        }
        onProgress?.call(completedFiles, totalFiles, label);
        onByteProgress?.call(
          CloudDownloadProgress(
            downloadedBytes: downloadedBytes,
            totalBytes: totalBytes,
            completedFiles: completedFiles,
            totalFiles: totalFiles,
            currentAssetLabel: label,
          ),
        );
      }

      emit('Preparing sacred scriptures...', force: true);

      if (missing.isEmpty) {
        downloadedBytes = totalBytes;
        if (isFullLibrarySelection) {
          _isCached = true;
          _fullAssetsCacheValidated = true;
          try {
            await _prefs?.setBool(cachePrefKey, true);
          } catch (_) {}
        }
        emit('Your sanctuary is ready', force: true);
        return true;
      }

      var lastEmitMs = DateTime.now().millisecondsSinceEpoch;
      var nextIdx = 0;
      const workerCount = 6;
      Future<void> worker() async {
        while (nextIdx < missing.length) {
          final asset = missing[nextIdx++];
          final label = asset
              .split('/')
              .last
              .split('.')
              .first
              .replaceAll('_', ' ');
          var streamedForFile = 0;
          try {
            final file = await downloadAsset(
              asset,
              onBytesReceived: (delta) {
                streamedForFile += delta;
                downloadedBytes += delta;
                final nowMs = DateTime.now().millisecondsSinceEpoch;
                if (nowMs - lastEmitMs >= 60) {
                  lastEmitMs = nowMs;
                  emit(label);
                }
              },
            );
            if (file != null && file.existsSync()) {
              completedFiles++;
              final expected = _expectedBytesFor(asset);
              if (streamedForFile == 0) {
                downloadedBytes += expected > 0
                    ? expected
                    : file.lengthSync();
              } else if (expected > 0 && streamedForFile < expected) {
                // Align completed file with manifest total if HTTP compressed
                downloadedBytes += (expected - streamedForFile);
              }
            }
          } catch (_) {}
          lastEmitMs = DateTime.now().millisecondsSinceEpoch;
          emit(label, force: true);
        }
      }

      final activeWorkers = missing.length < workerCount
          ? missing.length
          : workerCount;
      await Future.wait([
        for (var i = 0; i < activeWorkers; i++) worker(),
      ]);

      final allOnDisk = selectedAssets.every(hasCachedFile);
      if (allOnDisk) {
        downloadedBytes = totalBytes;
        if (isFullLibrarySelection) {
          _isCached = true;
          _fullAssetsCacheValidated = true;
          try {
            await _prefs?.setBool(cachePrefKey, true);
          } catch (_) {}
        }
        emit('Your sanctuary is ready', force: true);
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('CloudAssetManager prefetch notice: $e');
      return false;
    }
  }

  Future<AssetSyncResult>? _activeManifestSync;

  /// Fast SHA-256 delta sync against remote `cloud_data/manifest.json`.
  ///
  /// - **Added assets** (e.g. a newly added scripture cover): downloaded in parallel
  ///   unless [cachedAssetsOnly] is true.
  /// - **Updated assets** (same filename, changed SHA-256): force re-downloaded & image cache evicted.
  /// - **Deleted assets** (removed from manifest): deleted from local App Data cache.
  /// - **Unchanged assets** (matching SHA-256): skipped with 0 network bytes.
  /// With [cachedAssetsOnly], absent assets stay lazy and only cached files are
  /// checked for updates.
  Future<AssetSyncResult> syncAssetsFromManifest({
    String? cacheBuster,
    bool includeContentBundles = false,
    bool cachedAssetsOnly = false,
    VoidCallback? onAssetsChanged,
  }) {
    if (kIsWeb) return Future.value(const AssetSyncResult());
    return _activeManifestSync ??= _runManifestDeltaSync(
      cacheBuster: cacheBuster,
      includeContentBundles: includeContentBundles,
      cachedAssetsOnly: cachedAssetsOnly,
      onAssetsChanged: onAssetsChanged,
    ).whenComplete(() => _activeManifestSync = null);
  }

  static Future<Map<String, String>> _hashFilesAsync(
    List<({String key, String path, String remoteSha})> items,
  ) => Isolate.run(() {
    final out = <String, String>{};
    for (final item in items) {
      try {
        out[item.key] = sha256
            .convert(File(item.path).readAsBytesSync())
            .toString();
      } catch (_) {}
    }
    return out;
  });

  Future<AssetSyncResult> _runManifestDeltaSync({
    String? cacheBuster,
    required bool includeContentBundles,
    required bool cachedAssetsOnly,
    VoidCallback? onAssetsChanged,
  }) async {
    try {
      if (!_initialized || _cacheDirPath == null) {
        await initialize();
      }
      final cacheDir = _cacheDirPath;
      if (cacheDir == null) return const AssetSyncResult();

      final bust =
          cacheBuster ?? DateTime.now().millisecondsSinceEpoch.toString();
      final manifestUri = Uri.parse('$githubRawBaseUrl/manifest.json')
          .replace(queryParameters: {'v': bust});

      final response = await _client
          .get(manifestUri, headers: const {'Cache-Control': 'no-cache'})
          .timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) {
        return const AssetSyncResult();
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) return const AssetSyncResult();
      final rawRequired = decoded['requiredAssets'];
      if (rawRequired is! List) return const AssetSyncResult();

      final indexFile = File(p.join(cacheDir, 'asset_manifest_index.json'));
      final localIndex = <String, String>{};
      if (indexFile.existsSync()) {
        try {
          final parsed = jsonDecode(await indexFile.readAsString());
          if (parsed is Map) {
            for (final e in parsed.entries) {
              if (e.key is String && e.value is String) {
                localIndex[e.key as String] = e.value as String;
              }
            }
          }
        } catch (_) {}
      }

      final remoteMap = <String, String>{};
      for (final item in rawRequired) {
        if (item is! Map) continue;
        final rawKey = item['key'] as String?;
        final sha = item['sha256'] as String?;
        if (rawKey == null || rawKey.isEmpty || sha == null || sha.isEmpty) {
          continue;
        }
        final key = normalizeKey(rawKey);
        // Keep split and quiz bundles eligible for updates, but do not download
        // absent assets during automatic cached-only refreshes.
        if (!includeContentBundles &&
            key == scriptureCorpusAssetKey) {
          continue;
        }
        remoteMap[key] = sha;
      }

      final toAdd = <MapEntry<String, String>>[];
      final toUpdate = <MapEntry<String, String>>[];
      final needsHashing = <({String key, String remoteSha, String path})>[];
      var unchanged = 0;
      var indexDirty = false;

      for (final entry in remoteMap.entries) {
        final key = entry.key;
        final remoteSha = entry.value;
        final localSha = localIndex[key];
        final exactPath = p.join(cacheDir, key);
        final exactOnDisk = _existingNonEmptyFile(exactPath);

        if (exactOnDisk == null) {
          if (!cachedAssetsOnly) toAdd.add(entry);
        } else if (localSha == null) {
          needsHashing.add((
            key: key,
            remoteSha: remoteSha,
            path: exactOnDisk.path,
          ));
        } else if (localSha != remoteSha) {
          toUpdate.add(entry);
        } else {
          unchanged++;
        }
      }

      if (needsHashing.isNotEmpty) {
        final hashed = await _hashFilesAsync(needsHashing);
        for (final item in needsHashing) {
          final localSha = hashed[item.key];
          if (localSha != item.remoteSha) {
            toUpdate.add(MapEntry(item.key, item.remoteSha));
          } else {
            localIndex[item.key] = item.remoteSha;
            indexDirty = true;
            unchanged++;
          }
        }
      }

      final staleKeys = localIndex.keys
          .where((k) => !remoteMap.containsKey(k))
          .where(
            (k) =>
                k.startsWith('assets/covers/') ||
                k.startsWith('assets/concepts/') ||
                k.startsWith('assets/inner_states/') ||
                k.startsWith('assets/audio/') ||
                k.startsWith('assets/branding/') ||
                k.startsWith('assets/illustrations/') ||
                (includeContentBundles && k.startsWith('assets/content/')),
          )
          .toList();

      if (toAdd.isEmpty && toUpdate.isEmpty && staleKeys.isEmpty) {
        if (indexDirty) {
          try {
            final tmp = File('${indexFile.path}.tmp');
            await tmp.writeAsString(jsonEncode(localIndex));
            await tmp.rename(indexFile.path);
          } catch (_) {}
        }
        return AssetSyncResult(unchanged: unchanged);
      }

      var added = 0;
      var updated = 0;
      var failedDownloads = 0;
      final changedKeys = <String>{};
      final queue = <({String key, String sha, bool isUpdate})>[
        for (final e in toAdd) (key: e.key, sha: e.value, isUpdate: false),
        for (final e in toUpdate) (key: e.key, sha: e.value, isUpdate: true),
      ];

      var queueIdx = 0;
      const concurrency = 6;
      Future<void> syncWorker() async {
        while (queueIdx < queue.length) {
          final item = queue[queueIdx++];
          final shortSha = item.sha.length >= 8
              ? item.sha.substring(0, 8)
              : item.sha;
          final file = await downloadAsset(
            item.key,
            forceRefresh: item.isUpdate,
            notifyRevision: false,
            cacheBuster: shortSha,
          );
          if (file != null && file.existsSync()) {
            localIndex[item.key] = item.sha;
            indexDirty = true;
            changedKeys.add(item.key);
            if (item.isUpdate) {
              updated++;
            } else {
              added++;
            }
          } else {
            failedDownloads++;
          }
        }
      }

      final activeWorkers = queue.length < concurrency
          ? queue.length
          : concurrency;
      if (activeWorkers > 0) {
        await Future.wait([
          for (var i = 0; i < activeWorkers; i++) syncWorker(),
        ]);
      }

      // Only remove stale assets after all queued additions/updates succeeded so
      // a mid-sync failure never leaves the device without previous covers.
      var deleted = 0;
      if (failedDownloads == 0) {
        for (final staleKey in staleKeys) {
          final file = File(p.join(cacheDir, staleKey));
          if (file.existsSync()) {
            try {
              FileImage(file).evict();
              file.deleteSync();
              _fileMemo.remove(staleKey);
              _missingMemo.add(staleKey);
              changedKeys.add(staleKey);
              deleted++;
            } catch (_) {}
          }
          localIndex.remove(staleKey);
          indexDirty = true;
        }
      }

      // Persist updated index atomically with backup only if it changed
      if (indexDirty || added > 0 || updated > 0 || deleted > 0) {
        try {
          final tmp = File('${indexFile.path}.tmp');
          await tmp.writeAsString(jsonEncode(localIndex), flush: true);
          if (indexFile.existsSync()) {
            await indexFile.copy('${indexFile.path}.bak');
          }
          await tmp.rename(indexFile.path);
        } catch (_) {}
      }

      final result = AssetSyncResult(
        added: added,
        updated: updated,
        deleted: deleted,
        unchanged: unchanged,
        changedKeys: Set<String>.unmodifiable(changedKeys),
      );
      if (result.hasChanges) {
        _fullAssetsCacheValidated = false;
        if (updated > 0 || deleted > 0) {
          try {
            PaintingBinding.instance.imageCache.clear();
            PaintingBinding.instance.imageCache.clearLiveImages();
          } catch (_) {}
        }
        assetRevision.value++;
        onAssetsChanged?.call();
      }
      debugPrint(
        'CloudAssetManager delta sync: +$added added, ~$updated updated, -$deleted deleted, $unchanged unchanged',
      );
      return result;
    } catch (e) {
      debugPrint('CloudAssetManager delta sync skipped: $e');
      return const AssetSyncResult();
    }
  }

  /// Backward-compatible alias
  Future<void> prefetchOnFirstLaunch({
    void Function(int completed, int total)? onProgress,
  }) async {
    await prefetchAllAssets(
      assets: startupAssets,
      onProgress: (c, t, _) => onProgress?.call(c, t),
    );
  }

  /// Builds a widget displaying the asset, checking local device cache first,
  /// streaming from GitHub cloud if not yet cached (and persisting to App Data
  /// in the background), and falling back gracefully.
  Widget buildImage({
    required String assetPath,
    BoxFit fit = BoxFit.cover,
    Alignment alignment = Alignment.center,
    double? width,
    double? height,
    int? cacheWidth,
    int? cacheHeight,
    Widget Function(BuildContext, Object, StackTrace?)? errorBuilder,
    WidgetBuilder? placeholderBuilder,
  }) {
    final effectiveCacheWidth =
        cacheWidth ??
        (width != null && width.isFinite && width > 0
            ? (((width * 2.5) / 64).ceil() * 64).clamp(128, 1024)
            : null);
    final effectiveCacheHeight =
        cacheHeight ??
        (effectiveCacheWidth == null &&
                height != null &&
                height.isFinite &&
                height > 0
            ? (((height * 2.5) / 64).ceil() * 64).clamp(128, 1024)
            : null);

    Widget loadingPlaceholderFor(BuildContext ctx) {
      if (placeholderBuilder != null) return placeholderBuilder(ctx);
      final block = AtmaSkeletonBlock(
        width: width,
        height: height ?? (width != null && width.isFinite ? width : 120),
        radius: 12,
      );
      return AtmaShimmerScope.maybeOf(ctx) != null
          ? block
          : AtmaShimmerScope(child: block);
    }

    Widget decodeBackdropFor(BuildContext ctx) =>
        placeholderBuilder?.call(ctx) ??
        AtmaImageSurfacePlaceholder(width: width, height: height, radius: 12);

    Widget buildContent(File? cached, int rev) {
      if (cached != null) {
        return Image.file(
          cached,
          key: rev > 0 ? ValueKey('cam-file-rev:$rev') : null,
          width: width,
          height: height,
          fit: fit,
          alignment: alignment,
          cacheWidth: effectiveCacheWidth,
          cacheHeight: effectiveCacheHeight,
          gaplessPlayback: true,
          excludeFromSemantics: true,
          frameBuilder: (ctx, child, frame, sync) => atmaImageFrameTransition(
            context: ctx,
            child: child,
            frame: frame,
            wasSynchronouslyLoaded: sync,
            placeholder: decodeBackdropFor,
          ),
          errorBuilder: (context, error, stackTrace) {
            invalidateCachedFile(assetPath);
            if (errorBuilder != null) {
              return errorBuilder(context, error, stackTrace);
            }
            return loadingPlaceholderFor(context);
          },
        );
      }

      cacheAssetInBackground(assetPath);
      final cloudUrl = getCloudUrl(assetPath);
      return Image.network(
        cloudUrl,
        key: ValueKey('cam-net:$cloudUrl#$rev'),
        width: width,
        height: height,
        fit: fit,
        alignment: alignment,
        cacheWidth: effectiveCacheWidth,
        cacheHeight: effectiveCacheHeight,
        gaplessPlayback: true,
        excludeFromSemantics: true,
        loadingBuilder: (context, child, progress) => progress == null
            ? child
            : loadingPlaceholderFor(context),
        frameBuilder: (ctx, child, frame, sync) => atmaImageFrameTransition(
          context: ctx,
          child: child,
          frame: frame,
          wasSynchronouslyLoaded: sync,
          placeholder: decodeBackdropFor,
        ),
        errorBuilder: (context, error, stackTrace) {
          if (errorBuilder != null) {
            return errorBuilder(context, error, stackTrace);
          }
          if (placeholderBuilder != null) {
            return placeholderBuilder(context);
          }
          return SizedBox(width: width, height: height);
        },
      );
    }

    final initialCached = getCachedFile(assetPath);
    if (initialCached != null) {
      return buildContent(initialCached, 0);
    }

    return ValueListenableBuilder<int>(
      valueListenable: assetRevision,
      builder: (context, rev, _) =>
          buildContent(getCachedFile(assetPath), rev),
    );
  }
}

String _readTextFileSync(String path) {
  final file = File(path);
  final bytes = file.readAsBytesSync();
  if (path.endsWith('.gz')) {
    return utf8.decode(gzip.decode(bytes));
  }
  return utf8.decode(bytes);
}

/// A drop-in widget for loading cloud-hosted pictures that checks
/// App Data storage first, then GitHub cloud.
class CloudAssetImage extends StatelessWidget {
  const CloudAssetImage({
    super.key,
    required this.assetPath,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.width,
    this.height,
    this.cacheWidth,
    this.cacheHeight,
    this.errorBuilder,
    this.placeholderBuilder,
  });

  final String assetPath;
  final BoxFit fit;
  final Alignment alignment;
  final double? width;
  final double? height;
  final int? cacheWidth;
  final int? cacheHeight;
  final Widget Function(BuildContext, Object, StackTrace?)? errorBuilder;
  final WidgetBuilder? placeholderBuilder;

  @override
  Widget build(BuildContext context) {
    return CloudAssetManager.instance.buildImage(
      assetPath: assetPath,
      fit: fit,
      alignment: alignment,
      width: width,
      height: height,
      cacheWidth: cacheWidth,
      cacheHeight: cacheHeight,
      errorBuilder: errorBuilder,
      placeholderBuilder: placeholderBuilder,
    );
  }
}
