import 'dart:convert';
import 'dart:js_interop';

import 'package:flutter/foundation.dart';
import 'package:web/web.dart' as web;

import 'app_update_service.dart';

/// Web / iPadOS Safari PWA update backend.
///
/// Checks `version.json` with `cache: no-store` and clears ONLY `window.caches`
/// before navigating to a cache-busted URL (`?v=<buildId>`) so Safari fetches
/// the fresh bundle while preserving `localStorage` learner progress.
class PlatformUpdateBackend {
  bool _listenerRegistered = false;

  void registerResumeListener(VoidCallback onResume) {
    if (_listenerRegistered) return;
    _listenerRegistered = true;
    try {
      web.document.addEventListener(
        'visibilitychange',
        (web.Event _) {
          if (web.document.visibilityState == 'visible') {
            onResume();
          }
        }.toJS,
      );
    } catch (_) {}
  }

  Future<RemoteVersionInfo?> fetchRemoteVersion() async {
    try {
      final ts = DateTime.now().millisecondsSinceEpoch;
      final url = Uri.base.resolve('version.json?t=$ts').toString();
      final response = await web.window
          .fetch(url.toJS, web.RequestInit(cache: 'no-store'))
          .toDart;
      if (!response.ok) return null;
      final text = (await response.text().toDart).toDart;
      final map = jsonDecode(text) as Map<String, dynamic>;
      return RemoteVersionInfo(
        version: (map['version'] as String?) ?? AppBuildInfo.version,
        buildId: (map['build'] as String?) ?? '',
        builtAt: (map['builtAt'] as String?) ?? '',
      );
    } catch (e) {
      debugPrint('fetchRemoteVersion skipped: $e');
      return null;
    }
  }

  /// Clears ONLY CacheStorage asset caches and unregisters old service workers,
  /// then navigates to a cache-busted URL so Safari bypasses HTTP cache.
  /// `localStorage` (user progress) is NEVER cleared.
  Future<void> clearAssetCachesAndReload({required String targetBuild}) async {
    try {
      final cacheKeys = (await web.window.caches.keys().toDart).toDart;
      for (final key in cacheKeys) {
        await web.window.caches.delete(key.toDart).toDart;
      }
    } catch (e) {
      debugPrint('Cache clear fallback: $e');
    }

    try {
      final sw = web.window.navigator.serviceWorker;
      final regs = (await sw.getRegistrations().toDart).toDart;
      for (final reg in regs) {
        await reg.unregister().toDart;
      }
    } catch (e) {
      debugPrint('SW unregister fallback: $e');
    }

    try {
      final nextUri = Uri.base.replace(queryParameters: {'v': targetBuild});
      web.window.location.replace(nextUri.toString());
    } catch (_) {
      try {
        web.window.location.reload();
      } catch (_) {}
    }
  }
}
