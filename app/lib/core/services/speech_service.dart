import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'speech_service_io.dart'
    if (dart.library.js_interop) 'speech_service_web.dart';

/// Metadata for a selectable Telugu voice pack (Built-in, AI4Bharat Indic
/// Parler-TTS / IndicF5, or Device OS TTS).
class TeluguVoiceProfile {
  const TeluguVoiceProfile({
    required this.id,
    required this.name,
    required this.teluguName,
    required this.gender,
    required this.styleTag,
    required this.engine,
    required this.modelId,
    required this.speaker,
    required this.description,
    required this.sampleText,
    required this.manifestAsset,
    required this.clipCount,
    required this.sizeKb,
    required this.ready,
  });

  final String id;
  final String name;
  final String teluguName;
  final String gender;
  final String styleTag;
  final String engine;
  final String modelId;
  final String speaker;
  final String description;
  final String sampleText;
  final String manifestAsset;
  final int clipCount;
  final double sizeKb;
  final bool ready;

  bool get isIndicNeural =>
      engine == 'indic_parler_tts' || engine == 'indicf5';

  bool get isDeviceTts => engine == 'device_tts';

  factory TeluguVoiceProfile.fromJson(Map<String, dynamic> j) =>
      TeluguVoiceProfile(
        id: (j['id'] as String?) ?? 'classic',
        name: (j['name'] as String?) ?? 'Classic Telugu',
        teluguName: (j['telugu_name'] as String?) ?? 'సాధారణ తెలుగు',
        gender: (j['gender'] as String?) ?? 'female',
        styleTag: (j['style_tag'] as String?) ?? 'Offline',
        engine: (j['engine'] as String?) ?? 'builtin',
        modelId: (j['model_id'] as String?) ?? '',
        speaker: (j['speaker'] as String?) ?? '',
        description: (j['description'] as String?) ?? '',
        sampleText: (j['sample_text'] as String?) ?? 'పడవ',
        manifestAsset: (j['manifest_asset'] as String?) ?? '',
        clipCount: (j['clip_count'] as int?) ?? 0,
        sizeKb: ((j['size_kb'] as num?) ?? 0).toDouble(),
        ready: (j['ready'] as bool?) ?? false,
      );

  static const fallbackClassic = TeluguVoiceProfile(
    id: 'classic',
    name: 'Classic Telugu (Offline)',
    teluguName: 'సాధారణ తెలుగు',
    gender: 'female',
    styleTag: 'Built-in Offline',
    engine: 'builtin',
    modelId: 'bundled-offline-pack',
    speaker: 'Classic',
    description: 'Pre-bundled offline Telugu audio pack.',
    sampleText: 'పడవ',
    manifestAsset: 'assets/curriculum/audio_manifest.json',
    clipCount: 534,
    sizeKb: 4980,
    ready: true,
  );
}

/// Cross-platform multi-voice Telugu audio & pronunciation playback service.
///
/// Preloads `assets/curriculum/voice_catalog.json` + all bundled voice
/// manifests so every Telugu MP3 clip (Classic or AI4Bharat Indic Parler-TTS /
/// IndicF5) plays synchronously inside the user's tap gesture on iPadOS &
/// macOS Safari PWA.
class TeluguSpeechService {
  TeluguSpeechService() : _backend = PlatformSpeechBackend() {
    _backend.init();
  }

  final PlatformSpeechBackend _backend;

  /// Map of `voiceId -> { teluguText -> assetPath }`.
  final Map<String, Map<String, String>> _voiceManifests = {};
  List<TeluguVoiceProfile> _voices = const [TeluguVoiceProfile.fallbackClassic];
  String _defaultVoiceId = 'classic';
  String _selectedVoiceId = 'classic';
  double _speechRate = 1.0;
  String _colabNotebookUrl =
      'https://colab.research.google.com/github/ibex-tahr/AksharaVarnam/blob/main/data_pipeline/Generate_Indic_Telugu_Voices_Colab.ipynb';
  bool _manifestLoaded = false;

  List<TeluguVoiceProfile> get voices => _voices;
  String get defaultVoiceId => _defaultVoiceId;
  String get selectedVoiceId => _selectedVoiceId;
  double get speechRate => _speechRate;
  String get colabNotebookUrl => _colabNotebookUrl;

  TeluguVoiceProfile get activeVoice => _voices.firstWhere(
        (v) => v.id == _selectedVoiceId,
        orElse: () => _voices.first,
      );

  List<String> listDeviceTeluguVoices() => _backend.listDeviceTeluguVoices();

  Future<void> preloadManifest() async {
    if (_manifestLoaded) return;
    _manifestLoaded = true;

    // 1. Load multi-voice catalog (AI4Bharat Indic Parler-TTS / IndicF5 + Classic + Device)
    try {
      final rawCatalog =
          await rootBundle.loadString('assets/curriculum/voice_catalog.json');
      final decoded = jsonDecode(rawCatalog) as Map<String, dynamic>;
      final list = (decoded['voices'] as List? ?? const [])
          .map((e) => TeluguVoiceProfile.fromJson(e as Map<String, dynamic>))
          .toList();
      if (list.isNotEmpty) {
        _voices = list;
      }
      _defaultVoiceId = (decoded['default_voice_id'] as String?) ?? 'classic';
      _colabNotebookUrl =
          (decoded['colab_notebook_url'] as String?) ?? _colabNotebookUrl;
      if (_selectedVoiceId == 'classic' && _defaultVoiceId.isNotEmpty) {
        _selectedVoiceId = _defaultVoiceId;
      }
    } catch (e) {
      debugPrint('Voice catalog preload fallback: $e');
    }

    // 2. Always preload classic offline manifest as guaranteed fallback
    await _loadVoiceManifest(
      'classic',
      'assets/curriculum/audio_manifest.json',
    );

    // 3. Preload every ready neural voice pack manifest (tiny JSONs, instant sync lookup)
    for (final v in _voices) {
      if (v.ready &&
          v.id != 'classic' &&
          v.manifestAsset.isNotEmpty &&
          !v.isDeviceTts) {
        await _loadVoiceManifest(v.id, v.manifestAsset);
      }
    }
  }

  Future<void> _loadVoiceManifest(String voiceId, String assetPath) async {
    if (_voiceManifests.containsKey(voiceId)) return;
    try {
      final raw = await rootBundle.loadString(assetPath);
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      _voiceManifests[voiceId] =
          decoded.map((k, v) => MapEntry(k, v as String));
    } catch (e) {
      debugPrint('Audio manifest preload skipped ($voiceId): $e');
    }
  }

  /// Selects the active Telugu voice (falls back safely if the ID isn't ready).
  void setVoice(String voiceId) {
    if (voiceId.isEmpty) {
      _selectedVoiceId = _defaultVoiceId;
      return;
    }
    final match = _voices.where((v) => v.id == voiceId);
    if (match.isNotEmpty && match.first.ready) {
      _selectedVoiceId = voiceId;
    }
  }

  void setSpeechRate(double rate) {
    _speechRate = rate.clamp(0.70, 1.25).toDouble();
  }

  /// Resolves the best bundled MP3 asset for [teluguText] under [voiceId].
  /// Checks the selected voice first, then falls back to `classic`.
  String? resolveAssetPath(String teluguText, {String? voiceId}) {
    final trimmed = teluguText.trim();
    if (trimmed.isEmpty) return null;
    final targetId = voiceId ?? _selectedVoiceId;
    if (targetId == 'device_system') return null;

    final primary = _voiceManifests[targetId]?[trimmed];
    if (primary != null && primary.isNotEmpty) return primary;
    return _voiceManifests['classic']?[trimmed];
  }

  bool hasBundledAudio(String teluguText) =>
      resolveAssetPath(teluguText) != null;

  /// Speaks [teluguText] synchronously (no `await` before audio trigger).
  void speak(
    String teluguText, {
    bool slow = false,
    String? fallbackTranslit,
    String? voiceIdOverride,
  }) {
    final trimmed = teluguText.trim();
    if (trimmed.isEmpty) return;

    final targetVoice = voiceIdOverride ?? _selectedVoiceId;
    final forceSystem = targetVoice == 'device_system';
    final assetPath =
        forceSystem ? null : resolveAssetPath(trimmed, voiceId: targetVoice);

    _backend.speak(
      text: trimmed,
      assetPath: assetPath,
      fallbackTranslit: fallbackTranslit,
      slow: slow,
      rate: _speechRate,
      forceSystemTts: forceSystem,
    );
  }

  /// Plays a quick Telugu sample using [voiceId] inside the Voice Selector.
  void previewVoice(String voiceId, {String sample = 'తెలుగు'}) {
    speak(
      sample,
      fallbackTranslit: 'telugu',
      voiceIdOverride: voiceId,
    );
  }

  void stop() => _backend.stop();
}
