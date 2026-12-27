import 'dart:async';
import 'dart:collection';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:path_provider/path_provider.dart';

/// Fast, cancellable, RAM + disk cached tile provider for [FlutterMap].
/// Adapted from the battle-tested Hunarmand map stack:
/// - Sharded Google Streets (`lyrs=m`) & single-layer Hybrid Satellite (`lyrs=y`)
/// - Whole-layer circuit-breaker failover to OpenStreetMap / Esri imagery
/// - Immediate HTTP abort on rapid pinch-zooms so stale tiles never clog sockets
/// - 500-tile hot RAM LRU + 2,400-tile disk cache (`hostel_finder_map_tiles`)
class CachedMapTileProvider extends TileProvider {
  static final HttpClient? _sharedHttpClient = _buildHttpClient();
  static Future<Directory?>? _cacheDirFuture;
  static Directory? _resolvedCacheDir;
  static bool _prunedThisSession = false;

  static HttpClient? _buildHttpClient() {
    if (kIsWeb || Platform.environment.containsKey('FLUTTER_TEST')) {
      return null;
    }
    return HttpClient()
      ..maxConnectionsPerHost = 12
      ..connectionTimeout = const Duration(seconds: 4)
      ..idleTimeout = const Duration(seconds: 20);
  }

  static const Duration _primaryTimeout = Duration(seconds: 6);
  static const Duration _fallbackTimeout = Duration(seconds: 6);
  static const int _maxCachedFiles = 2400;
  static const int _maxMemoryTiles = 500;

  static final LinkedHashMap<String, Uint8List> _memoryCache =
      LinkedHashMap<String, Uint8List>();
  static final Map<String, int> _primaryFailureStreak = {};
  static final Map<String, DateTime> _preferFallbackUntil = {};

  final String layerKey;

  CachedMapTileProvider({
    required this.layerKey,
    Map<String, String>? headers,
  }) : super(
          headers: Map<String, String>.from(
            headers ??
                const {
                  'User-Agent':
                      'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Mobile Safari/537.36',
                  'Accept': 'image/png,image/webp,image/jpeg,*/*;q=0.8',
                },
          ),
        );

  @override
  bool get supportsCancelLoading => true;

  static bool get _canUseDiskCache =>
      !kIsWeb && !Platform.environment.containsKey('FLUTTER_TEST');

  static void warmUp() {
    if (_canUseDiskCache) {
      unawaited(_getCacheDir());
    }
  }

  static void _putMemory(String key, Uint8List bytes) {
    _memoryCache.remove(key);
    _memoryCache[key] = bytes;
    while (_memoryCache.length > _maxMemoryTiles) {
      _memoryCache.remove(_memoryCache.keys.first);
    }
  }

  static Uint8List? _getMemory(String key) {
    final hit = _memoryCache.remove(key);
    if (hit != null) {
      _memoryCache[key] = hit;
    }
    return hit;
  }

  static bool _shouldPreferFallback(String layerKey) {
    final until = _preferFallbackUntil[layerKey];
    if (until == null) return false;
    if (DateTime.now().isAfter(until)) {
      _preferFallbackUntil.remove(layerKey);
      _primaryFailureStreak[layerKey] = 0;
      return false;
    }
    return true;
  }

  static void _recordPrimarySuccess(String layerKey) {
    _primaryFailureStreak[layerKey] = 0;
    _preferFallbackUntil.remove(layerKey);
  }

  static void _recordPrimaryFailure(String layerKey) {
    final streak = (_primaryFailureStreak[layerKey] ?? 0) + 1;
    _primaryFailureStreak[layerKey] = streak;
    if (streak >= 8) {
      _preferFallbackUntil[layerKey] = DateTime.now().add(const Duration(seconds: 45));
    }
  }

  static Future<Directory?> _getCacheDir() {
    if (!_canUseDiskCache) return Future.value(null);
    if (_resolvedCacheDir != null) return Future.value(_resolvedCacheDir);
    return _cacheDirFuture ??= () async {
      try {
        final base = await getTemporaryDirectory();
        final dir = Directory('${base.path}/hostel_finder_map_tiles');
        if (!await dir.exists()) {
          await dir.create(recursive: true);
        }
        _resolvedCacheDir = dir;
        if (!_prunedThisSession) {
          _prunedThisSession = true;
          unawaited(_pruneCacheDir(dir));
        }
        return dir;
      } catch (_) {
        return null;
      }
    }();
  }

  static Future<void> _pruneCacheDir(Directory dir) async {
    try {
      final entities = await dir.list(followLinks: false).toList();
      final files = entities.whereType<File>().toList();
      if (files.length <= _maxCachedFiles) return;

      final entries = <MapEntry<File, DateTime>>[];
      for (final f in files) {
        try {
          final stat = await f.stat();
          entries.add(MapEntry(f, stat.modified));
        } catch (_) {}
      }
      entries.sort((a, b) => a.value.compareTo(b.value));
      final deleteCount = entries.length - (_maxCachedFiles * 3 ~/ 4);
      for (var i = 0; i < deleteCount; i++) {
        try {
          await entries[i].key.delete();
        } catch (_) {}
      }
    } catch (_) {}
  }

  ImageProvider _buildImageProvider(
    TileCoordinates coordinates,
    TileLayer options,
    Future<void>? cancelLoading,
  ) {
    final primaryUrl = getTileUrl(coordinates, options);
    final fallbackUrl = options.fallbackUrl != null
        ? getTileFallbackUrl(coordinates, options)
        : null;
    final safeKey = '${layerKey}_${coordinates.z}_${coordinates.x}_${coordinates.y}.tile';

    return _CachedTileImageProvider(
      layerKey: layerKey,
      url: primaryUrl,
      fallbackUrl: fallbackUrl,
      cacheFileName: safeKey,
      headers: headers,
      cancelLoading: cancelLoading,
    );
  }

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) =>
      _buildImageProvider(coordinates, options, null);

  @override
  ImageProvider getImageWithCancelLoadingSupport(
    TileCoordinates coordinates,
    TileLayer options,
    Future<void> cancelLoading,
  ) =>
      _buildImageProvider(coordinates, options, cancelLoading);
}

@immutable
class _CachedTileImageProvider extends ImageProvider<_CachedTileImageProvider> {
  final String layerKey;
  final String url;
  final String? fallbackUrl;
  final String cacheFileName;
  final Map<String, String> headers;
  final Future<void>? cancelLoading;

  const _CachedTileImageProvider({
    required this.layerKey,
    required this.url,
    required this.fallbackUrl,
    required this.cacheFileName,
    required this.headers,
    this.cancelLoading,
  });

  @override
  SynchronousFuture<_CachedTileImageProvider> obtainKey(
    ImageConfiguration configuration,
  ) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    _CachedTileImageProvider key,
    ImageDecoderCallback decode,
  ) {
    return MultiFrameImageStreamCompleter(
      codec: _loadAsync(key, decode),
      scale: 1.0,
      debugLabel: url,
      informationCollector: () => [
        DiagnosticsProperty<String>('URL', url),
        if (fallbackUrl != null) DiagnosticsProperty<String>('Fallback', fallbackUrl),
      ],
    );
  }

  static bool _looksLikeValidImage(Uint8List bytes, {String targetUrl = ''}) {
    if (bytes.lengthInBytes < 100) return false;
    if (targetUrl.contains('arcgisonline.com') && bytes.lengthInBytes == 2521) {
      return false;
    }
    final isPng = bytes[0] == 0x89 && bytes[1] == 0x50 && bytes[2] == 0x4E && bytes[3] == 0x47;
    final isJpg = bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF;
    final isWebp = bytes.lengthInBytes >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50;
    return isPng || isJpg || isWebp;
  }

  Future<Uint8List?> _fetchBytesCancellable(
    String targetUrl,
    Duration timeout, {
    required bool Function() isCancelled,
    required void Function(HttpClientRequest?) setActiveRequest,
  }) async {
    final client = CachedMapTileProvider._sharedHttpClient;
    if (client == null || isCancelled()) return null;

    HttpClientRequest? req;
    try {
      req = await client.getUrl(Uri.parse(targetUrl)).timeout(timeout);
      if (isCancelled()) {
        req.abort();
        return null;
      }
      setActiveRequest(req);
      headers.forEach((k, v) => req!.headers.set(k, v));

      final res = await req.close().timeout(timeout);
      if (isCancelled()) {
        req.abort();
        return null;
      }
      if (res.statusCode != 200) {
        await res.drain<void>().catchError((_) {});
        return null;
      }
      final bytes = await consolidateHttpClientResponseBytes(res).timeout(timeout);
      if (isCancelled() || CachedMapTileProvider._sharedHttpClient == null) return null;
      if (_looksLikeValidImage(bytes, targetUrl: targetUrl)) {
        return bytes;
      }
    } catch (_) {
      // Aborted, timed out, or socket error
    } finally {
      setActiveRequest(null);
    }
    return null;
  }

  static String? _nextGoogleShardUrl(String primaryUrl) {
    final match = RegExp(r'^(https://mt)([0-3])(\.google\.com/.+)$').firstMatch(primaryUrl);
    if (match == null) return null;
    final nextShard = (int.parse(match.group(2)!) + 1) % 4;
    return '${match.group(1)}$nextShard${match.group(3)}';
  }

  Future<({Uint8List bytes, bool fromFallback})?> _fetchWithCancellation({
    required bool Function() isCancelled,
    required void Function(HttpClientRequest?) setActiveRequest,
  }) async {
    if (isCancelled() || CachedMapTileProvider._sharedHttpClient == null) return null;

    final hasFallback = fallbackUrl != null && fallbackUrl!.isNotEmpty;
    final preferFallback =
        hasFallback && CachedMapTileProvider._shouldPreferFallback(layerKey);

    Uint8List? bytes;
    var fromFallback = false;

    if (preferFallback) {
      bytes = await _fetchBytesCancellable(
        fallbackUrl!,
        CachedMapTileProvider._fallbackTimeout,
        isCancelled: isCancelled,
        setActiveRequest: setActiveRequest,
      );
      if (isCancelled() || CachedMapTileProvider._sharedHttpClient == null) return null;
      if (bytes != null) {
        fromFallback = true;
      } else {
        bytes = await _fetchBytesCancellable(
          url,
          CachedMapTileProvider._primaryTimeout,
          isCancelled: isCancelled,
          setActiveRequest: setActiveRequest,
        );
        if (bytes != null) {
          CachedMapTileProvider._recordPrimarySuccess(layerKey);
        }
      }
    } else {
      bytes = await _fetchBytesCancellable(
        url,
        CachedMapTileProvider._primaryTimeout,
        isCancelled: isCancelled,
        setActiveRequest: setActiveRequest,
      );
      if (isCancelled() || CachedMapTileProvider._sharedHttpClient == null) return null;

      if (bytes == null && !isCancelled()) {
        final altShard = _nextGoogleShardUrl(url);
        if (altShard != null) {
          await Future<void>.delayed(const Duration(milliseconds: 120));
          if (isCancelled() || CachedMapTileProvider._sharedHttpClient == null) return null;
          bytes = await _fetchBytesCancellable(
            altShard,
            CachedMapTileProvider._primaryTimeout,
            isCancelled: isCancelled,
            setActiveRequest: setActiveRequest,
          );
          if (isCancelled() || CachedMapTileProvider._sharedHttpClient == null) return null;
        }
      }

      if (bytes != null) {
        CachedMapTileProvider._recordPrimarySuccess(layerKey);
      } else {
        CachedMapTileProvider._recordPrimaryFailure(layerKey);
      }
    }
    return bytes == null ? null : (bytes: bytes, fromFallback: fromFallback);
  }

  Future<ui.Codec> _loadAsync(
    _CachedTileImageProvider key,
    ImageDecoderCallback decode,
  ) async {
    var cancelled = false;
    HttpClientRequest? activeReq;
    cancelLoading?.then((_) {
      cancelled = true;
      try {
        activeReq?.abort();
      } catch (_) {}
      activeReq = null;
    });

    final memBytes = CachedMapTileProvider._getMemory(cacheFileName);
    if (memBytes != null) {
      return decode(await ui.ImmutableBuffer.fromUint8List(memBytes));
    }

    if (cancelled) {
      scheduleMicrotask(() => PaintingBinding.instance.imageCache.evict(key));
      return decode(await ui.ImmutableBuffer.fromUint8List(TileProvider.transparentImage));
    }

    File? cacheFile;
    final dir = CachedMapTileProvider._resolvedCacheDir ??
        await CachedMapTileProvider._getCacheDir();
    if (cancelled) {
      scheduleMicrotask(() => PaintingBinding.instance.imageCache.evict(key));
      return decode(await ui.ImmutableBuffer.fromUint8List(TileProvider.transparentImage));
    }
    if (dir != null) {
      cacheFile = File('${dir.path}/$cacheFileName');
      try {
        final diskBytes = await cacheFile.readAsBytes();
        if (_looksLikeValidImage(diskBytes)) {
          CachedMapTileProvider._putMemory(cacheFileName, diskBytes);
          return await decode(await ui.ImmutableBuffer.fromUint8List(diskBytes));
        }
      } catch (_) {}
    }

    if (cancelled) {
      scheduleMicrotask(() => PaintingBinding.instance.imageCache.evict(key));
      return decode(await ui.ImmutableBuffer.fromUint8List(TileProvider.transparentImage));
    }

    final fetched = await _fetchWithCancellation(
      isCancelled: () => cancelled,
      setActiveRequest: (r) => activeReq = r,
    );

    if (cancelled) {
      scheduleMicrotask(() => PaintingBinding.instance.imageCache.evict(key));
      return decode(await ui.ImmutableBuffer.fromUint8List(TileProvider.transparentImage));
    }

    if (fetched != null) {
      CachedMapTileProvider._putMemory(cacheFileName, fetched.bytes);
      if (cacheFile != null && !fetched.fromFallback) {
        final target = cacheFile;
        unawaited(() async {
          try {
            await target.writeAsBytes(fetched.bytes, flush: false);
          } catch (_) {}
        }());
      }
      return decode(await ui.ImmutableBuffer.fromUint8List(fetched.bytes));
    }

    scheduleMicrotask(() => PaintingBinding.instance.imageCache.evict(key));
    if (!kIsWeb && Platform.environment.containsKey('FLUTTER_TEST')) {
      return decode(await ui.ImmutableBuffer.fromUint8List(TileProvider.transparentImage));
    }
    throw StateError('Tile fetch failed for $url');
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is _CachedTileImageProvider && url == other.url);

  @override
  int get hashCode => url.hashCode;
}
