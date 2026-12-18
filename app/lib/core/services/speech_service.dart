import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'speech_service_io.dart'
    if (dart.library.js_interop) 'speech_service_web.dart';

/// Cross-platform Telugu audio & pronunciation playback service.
///
/// Preloads `assets/curriculum/audio_manifest.json` so every bundled Telugu
/// MP3 clip plays synchronously inside the user's tap gesture (100% reliable
/// on iPadOS & macOS Safari PWA without needing OS Telugu voices installed).
class TeluguSpeechService {
  TeluguSpeechService() : _backend = PlatformSpeechBackend() {
    _backend.init();
  }

  final PlatformSpeechBackend _backend;
  Map<String, String> _manifest = const {};
  bool _manifestLoaded = false;

  Future<void> preloadManifest() async {
    if (_manifestLoaded) return;
    _manifestLoaded = true;
    try {
      final raw =
          await rootBundle.loadString('assets/curriculum/audio_manifest.json');
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      _manifest = decoded.map((k, v) => MapEntry(k, v as String));
    } catch (e) {
      debugPrint('Audio manifest preload skipped: $e');
    }
  }

  bool hasBundledAudio(String teluguText) =>
      _manifest.containsKey(teluguText.trim());

  /// Speaks [teluguText] synchronously (no `await` before audio trigger).
  void speak(
    String teluguText, {
    bool slow = false,
    String? fallbackTranslit,
  }) {
    final trimmed = teluguText.trim();
    if (trimmed.isEmpty) return;
    final assetPath = _manifest[trimmed];
    _backend.speak(
      text: trimmed,
      assetPath: assetPath,
      fallbackTranslit: fallbackTranslit,
      slow: slow,
    );
  }

  void stop() => _backend.stop();
}
