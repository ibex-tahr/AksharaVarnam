import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Cross-platform Telugu audio & pronunciation playback service.
///
/// Wraps `flutter_tts` (`te-IN`) with graceful fallback in headless or test
/// environments where OS speech engines are unavailable.
class TeluguSpeechService {
  TeluguSpeechService() : _tts = FlutterTts();

  final FlutterTts _tts;
  bool _initialized = false;

  Future<void> _ensureInit() async {
    if (_initialized) return;
    _initialized = true;
    try {
      await _tts.setLanguage('te-IN');
      await _tts.setPitch(1.0);
    } catch (e) {
      debugPrint('TeluguSpeechService init fallback: $e');
    }
  }

  Future<void> speak(String teluguText, {bool slow = false}) async {
    await _ensureInit();
    try {
      await _tts.stop();
      await _tts.setSpeechRate(slow ? 0.38 : 0.50);
      await _tts.speak(teluguText);
    } catch (e) {
      debugPrint('TeluguSpeechService speak fallback for "$teluguText": $e');
    }
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }
}
