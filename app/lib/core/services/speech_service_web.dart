import 'dart:js_interop';

import 'package:flutter/foundation.dart';
import 'package:web/web.dart' as web;

/// Web / iPadOS Safari synchronous audio player.
///
/// Plays bundled Telugu MP3 clips (Classic or AI4Bharat Indic Parler-TTS /
/// IndicF5 packs) via HTMLAudioElement synchronously inside the user tap
/// gesture, and supports direct Device Native Telugu Web Speech playback.
class PlatformSpeechBackend {
  web.HTMLAudioElement? _audio;

  void init() {
    // Warm up voice list in Safari/Chrome so voices are ready synchronously.
    try {
      web.window.speechSynthesis.getVoices();
    } catch (_) {}
  }

  /// Returns names of any Telugu (`te-*`) voices installed on the user's browser/OS.
  List<String> listDeviceTeluguVoices() {
    try {
      final voices = web.window.speechSynthesis.getVoices().toDart;
      return voices
          .where((v) => v.lang.toLowerCase().startsWith('te'))
          .map((v) => '${v.name} (${v.lang})')
          .toList();
    } catch (_) {
      return const [];
    }
  }

  /// Plays [assetPath] (e.g. `assets/audio/indic_lalitha/te_xxxx.mp3`) or speaks [text].
  /// Must NOT await before invoking `audio.play()` or `speechSynthesis.speak()`.
  void speak({
    required String text,
    String? assetPath,
    String? fallbackTranslit,
    bool slow = false,
    double rate = 1.0,
    bool forceSystemTts = false,
  }) {
    final effectiveRate =
        (slow ? rate * 0.78 : rate).clamp(0.55, 1.35).toDouble();

    if (!forceSystemTts && assetPath != null && assetPath.isNotEmpty) {
      try {
        stop();
        // Flutter Web serves pubspec asset `assets/audio/...` at `assets/assets/audio/...`
        final resolvedUrl = Uri.base.resolve('assets/$assetPath').toString();
        final audio = _audio ?? web.HTMLAudioElement();
        _audio = audio;
        audio.src = resolvedUrl;
        audio.playbackRate = effectiveRate;
        audio.currentTime = 0;
        // Fire-and-forget play inside synchronous click gesture; if blocked or
        // missing, fall back to Web Speech API.
        audio.play().toDart.catchError((Object err) {
          debugPrint('HTMLAudio play fallback ($resolvedUrl): $err');
          _speakWebSpeech(
            text,
            fallbackTranslit: fallbackTranslit,
            rate: effectiveRate,
          );
          return null;
        });
        return;
      } catch (e) {
        debugPrint('HTMLAudio init fallback: $e');
      }
    }

    _speakWebSpeech(
      text,
      fallbackTranslit: fallbackTranslit,
      rate: effectiveRate,
    );
  }

  void _speakWebSpeech(
    String text, {
    String? fallbackTranslit,
    double rate = 1.0,
  }) {
    try {
      final synth = web.window.speechSynthesis;
      synth.cancel();

      final voices = synth.getVoices().toDart;
      web.SpeechSynthesisVoice? teluguVoice;
      web.SpeechSynthesisVoice? indianEnglishVoice;
      for (final v in voices) {
        final lang = v.lang.toLowerCase();
        if (lang.startsWith('te')) {
          teluguVoice ??= v;
        } else if (lang == 'en-in' || lang.startsWith('hi')) {
          indianEnglishVoice ??= v;
        }
      }

      // If the browser/iPad has no Telugu system voice installed and we have
      // a romanized transliteration, speak the transliteration instead of silence.
      final useFallbackText =
          teluguVoice == null && (fallbackTranslit?.isNotEmpty ?? false);
      final spokenText = useFallbackText ? fallbackTranslit! : text;

      final utterance = web.SpeechSynthesisUtterance(spokenText);
      if (teluguVoice != null) {
        utterance.voice = teluguVoice;
        utterance.lang = teluguVoice.lang;
      } else if (useFallbackText && indianEnglishVoice != null) {
        utterance.voice = indianEnglishVoice;
        utterance.lang = indianEnglishVoice.lang;
      } else {
        utterance.lang = useFallbackText ? 'en-IN' : 'te-IN';
      }
      utterance.rate = (rate * 0.95).clamp(0.55, 1.35).toDouble();
      utterance.pitch = 1.0;
      synth.speak(utterance);
    } catch (e) {
      debugPrint('Web Speech fallback error: $e');
    }
  }

  void stop() {
    try {
      _audio?.pause();
    } catch (_) {}
    try {
      web.window.speechSynthesis.cancel();
    } catch (_) {}
  }
}
