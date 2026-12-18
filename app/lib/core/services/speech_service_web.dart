import 'dart:js_interop';

import 'package:flutter/foundation.dart';
import 'package:web/web.dart' as web;

/// Web / iPadOS Safari synchronous audio player.
///
/// Plays bundled Telugu MP3 clips via HTMLAudioElement synchronously inside
/// the user tap gesture (preventing iOS/iPadOS Safari autoplay blocks), and
/// falls back to synchronous Web Speech API for custom/dynamic Telugu text.
class PlatformSpeechBackend {
  web.HTMLAudioElement? _audio;

  void init() {
    // Warm up voice list in Safari/Chrome so voices are ready synchronously.
    try {
      web.window.speechSynthesis.getVoices();
    } catch (_) {}
  }

  /// Plays [assetPath] (e.g. `assets/audio/te_xxxx.mp3`) or speaks [text].
  /// Must NOT await before invoking `audio.play()` or `speechSynthesis.speak()`.
  void speak({
    required String text,
    String? assetPath,
    String? fallbackTranslit,
    bool slow = false,
  }) {
    if (assetPath != null && assetPath.isNotEmpty) {
      try {
        stop();
        // Flutter Web serves pubspec asset `assets/audio/x.mp3` at `assets/assets/audio/x.mp3`
        final resolvedUrl = Uri.base.resolve('assets/$assetPath').toString();
        final audio = _audio ?? web.HTMLAudioElement();
        _audio = audio;
        audio.src = resolvedUrl;
        audio.playbackRate = slow ? 0.78 : 1.0;
        audio.currentTime = 0;
        // Fire-and-forget play inside synchronous click gesture; if blocked or
        // missing, fall back to Web Speech API.
        audio.play().toDart.catchError((Object err) {
          debugPrint('HTMLAudio play fallback ($resolvedUrl): $err');
          _speakWebSpeech(text, fallbackTranslit: fallbackTranslit, slow: slow);
          return null;
        });
        return;
      } catch (e) {
        debugPrint('HTMLAudio init fallback: $e');
      }
    }

    _speakWebSpeech(text, fallbackTranslit: fallbackTranslit, slow: slow);
  }

  void _speakWebSpeech(
    String text, {
    String? fallbackTranslit,
    bool slow = false,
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
      utterance.rate = slow ? 0.75 : 0.95;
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
