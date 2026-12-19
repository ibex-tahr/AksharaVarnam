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

  List<String> listDeviceTeluguVoices() => const [];

  void speak({
    required String text,
    String? assetPath,
    String? fallbackTranslit,
    bool slow = false,
    double rate = 1.0,
    bool forceSystemTts = false,
  }) {
    init();
    final effectiveRate =
        ((slow ? rate * 0.78 : rate) * 0.50).clamp(0.28, 0.70).toDouble();
    _speakAsync(text, ttsRate: effectiveRate);
  }

  Future<void> _speakAsync(String text, {required double ttsRate}) async {
    try {
      await _tts.stop();
      await _tts.setSpeechRate(ttsRate);
      await _tts.speak(text);
    } catch (e) {
      debugPrint('Native TTS fallback for "$text": $e');
    }
  }

  void stop() {
    _tts.stop().catchError((_) {});
  }
}
