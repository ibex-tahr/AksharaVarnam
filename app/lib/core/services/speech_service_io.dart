import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Native iOS / Android / Desktop TTS backend wrapping `flutter_tts`.
class PlatformSpeechBackend {
  PlatformSpeechBackend() : _tts = FlutterTts();

  final FlutterTts _tts;
  bool _initialized = false;

  void init() {
    if (_initialized) return;
    _initialized = true;
    _tts.setLanguage('te-IN').catchError((_) {});
    _tts.setPitch(1.0).catchError((_) {});
  }

  void speak({
    required String text,
    String? assetPath,
    String? fallbackTranslit,
    bool slow = false,
  }) {
    init();
    _speakAsync(text, slow: slow);
  }

  Future<void> _speakAsync(String text, {required bool slow}) async {
    try {
      await _tts.stop();
      await _tts.setSpeechRate(slow ? 0.38 : 0.50);
      await _tts.speak(text);
    } catch (e) {
      debugPrint('Native TTS fallback for "$text": $e');
    }
  }

  void stop() {
    _tts.stop().catchError((_) {});
  }
}
