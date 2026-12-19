import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data/curriculum_models.dart';
import '../../core/data/curriculum_repository.dart';
import '../../core/services/speech_service.dart';
import '../../core/theme/app_theme.dart';
import '../voice/voice_selector_sheet.dart';

/// Interactive **పద్య రత్నాలు (Padya Ratnalu — Yogi Vemana Satakam)** Reciter &
/// Sing-Along screen extracted from `1_Telugu_Textbook.pdf` pages 94–95.
///
/// Features:
/// - Real circular artwork cropped from pages 94–95 for each of the 8 verses.
/// - **🎵 Recite / Sing Poem:** Plays each poetic line's bundled Telugu MP3 in
///   sequence and highlights **every word in real time** as it is read/sung.
/// - **🐢 Word-by-Word Mode:** Speaks each individual word's MP3 while lighting
///   up that exact word for beginner reading practice.
/// - **Tap Any Word:** Tap any word in the verse to hear and highlight it.
class PadyaRatnaluScreen extends ConsumerStatefulWidget {
  const PadyaRatnaluScreen({super.key, required this.verses});

  final List<PadyaRatnam> verses;

  @override
  ConsumerState<PadyaRatnaluScreen> createState() => _PadyaRatnaluScreenState();
}

class _PadyaRatnaluScreenState extends ConsumerState<PadyaRatnaluScreen> {
  late final TeluguSpeechService _speech;
  int _selectedIdx = 0;
  bool _isPlaying = false;
  bool _wordByWordMode = false;
  bool _slowPace = false;
  bool _showMeaning = true;
  int _activeLineIdx = -1;
  int _activeWordIdx = -1;

  Timer? _ticker;
  int _playSessionId = 0;

  PadyaRatnam get _verse => widget.verses[_selectedIdx];

  @override
  void initState() {
    super.initState();
    _speech = ref.read(speechServiceProvider);
  }

  @override
  void dispose() {
    _stopPlayback(updateState: false);
    super.dispose();
  }

  void _stopPlayback({bool updateState = true}) {
    _playSessionId++;
    _ticker?.cancel();
    _ticker = null;
    _speech.stop();
    if (updateState && mounted) {
      setState(() {
        _isPlaying = false;
        _activeLineIdx = -1;
        _activeWordIdx = -1;
      });
    }
  }

  void _selectVerse(int idx) {
    _stopPlayback();
    setState(() => _selectedIdx = idx);
  }

  /// Plays the entire poem line-by-line (flowing recitation/sing-along) and
  /// highlights each word in sync with the audio's measured duration.
  void _playPoemRecitation({bool wordByWord = false}) {
    _stopPlayback(updateState: false);
    final session = ++_playSessionId;
    final verse = _verse;

    setState(() {
      _isPlaying = true;
      _wordByWordMode = wordByWord;
      _activeLineIdx = 0;
      _activeWordIdx = 0;
    });

    if (wordByWord) {
      _playWordStep(verse, session, 0, 0);
    } else {
      _playLineStep(verse, session, 0);
    }
  }

  void _playLineStep(PadyaRatnam verse, int session, int lineIdx) {
    if (!mounted || session != _playSessionId) return;
    if (lineIdx >= verse.lines.length) {
      setState(() {
        _isPlaying = false;
        _activeLineIdx = -1;
        _activeWordIdx = -1;
      });
      ref.read(progressProvider.notifier).addXp(15);
      return;
    }

    final line = verse.lines[lineIdx];
    final rateScale = _slowPace ? (1.0 / 0.78) : 1.0;
    final totalDurationMs = (line.durationMs * rateScale).round();

    setState(() {
      _activeLineIdx = lineIdx;
      _activeWordIdx = 0;
    });

    // Trigger bundled MP3 synchronously inside tap / chained timer
    ref.read(speechServiceProvider).speak(
          line.text.trim(),
          slow: _slowPace,
          fallbackTranslit: line.translit,
        );

    final startedAt = DateTime.now();
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(milliseconds: 45), (timer) {
      if (!mounted || session != _playSessionId) {
        timer.cancel();
        return;
      }
      final elapsedMs = DateTime.now().difference(startedAt).inMilliseconds;

      // Determine active word index from scaled timing windows
      var foundIdx = line.words.length - 1;
      for (var i = 0; i < line.words.length; i++) {
        final wEnd = (line.words[i].endMs * rateScale).round();
        if (elapsedMs <= wEnd) {
          foundIdx = i;
          break;
        }
      }
      if (foundIdx != _activeWordIdx) {
        setState(() => _activeWordIdx = foundIdx);
      }

      // Brief musical breath (260ms) between poetic lines before next line
      if (elapsedMs >= totalDurationMs + 260) {
        timer.cancel();
        _playLineStep(verse, session, lineIdx + 1);
      }
    });
  }

  void _playWordStep(
    PadyaRatnam verse,
    int session,
    int lineIdx,
    int wordIdx,
  ) {
    if (!mounted || session != _playSessionId) return;
    if (lineIdx >= verse.lines.length) {
      setState(() {
        _isPlaying = false;
        _activeLineIdx = -1;
        _activeWordIdx = -1;
      });
      ref.read(progressProvider.notifier).addXp(15);
      return;
    }

    final line = verse.lines[lineIdx];
    if (wordIdx >= line.words.length) {
      _ticker?.cancel();
      _ticker = Timer(const Duration(milliseconds: 220), () {
        _playWordStep(verse, session, lineIdx + 1, 0);
      });
      return;
    }

    final word = line.words[wordIdx];
    final rateScale = _slowPace ? (1.0 / 0.78) : 1.0;
    final waitMs =
        ((word.wordDurationMs * rateScale).round() + 180).clamp(520, 2600);

    setState(() {
      _activeLineIdx = lineIdx;
      _activeWordIdx = wordIdx;
    });

    ref.read(speechServiceProvider).speak(
          word.spoken,
          slow: _slowPace,
        );

    _ticker?.cancel();
    _ticker = Timer(Duration(milliseconds: waitMs), () {
      _playWordStep(verse, session, lineIdx, wordIdx + 1);
    });
  }

  void _tapSingleWord(int lineIdx, int wordIdx, PadyaWordTiming word) {
    _stopPlayback(updateState: false);
    final session = ++_playSessionId;
    setState(() {
      _isPlaying = false;
      _activeLineIdx = lineIdx;
      _activeWordIdx = wordIdx;
    });
    ref.read(speechServiceProvider).speak(word.spoken, slow: _slowPace);
    _ticker = Timer(const Duration(milliseconds: 950), () {
      if (!mounted || session != _playSessionId) return;
      setState(() {
        _activeLineIdx = -1;
        _activeWordIdx = -1;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.verses.isEmpty) {
      return const Center(child: Text('No Padya Ratnalu verses loaded.'));
    }
    final progress = ref.watch(progressProvider);
    final verse = _verse;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Verse selector pills (1–8)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: List.generate(widget.verses.length, (i) {
              final v = widget.verses[i];
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text('పద్యం ${v.number} · ${v.titleTe}'),
                  selected: _selectedIdx == i,
                  onSelected: (_) => _selectVerse(i),
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 12),

        // Main Verse Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header with textbook circular illustration + poet metadata
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    ClipOval(
                      child: Container(
                        width: 96,
                        height: 96,
                        color: AppTheme.warmIvory,
                        child: Image.asset(
                          verse.imageAsset,
                          key: Key('padya_art_${verse.id}'),
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const Center(
                            child: Text('🎵', style: TextStyle(fontSize: 40)),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              Chip(
                                label: Text(
                                  'పద్య రత్నాలు · p.${verse.page}',
                                  style: const TextStyle(fontSize: 11),
                                ),
                                visualDensity: VisualDensity.compact,
                              ),
                              Chip(
                                label: Text(
                                  '${verse.poetTe} (${verse.poetEn})',
                                  style: const TextStyle(fontSize: 11),
                                ),
                                visualDensity: VisualDensity.compact,
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            verse.titleTe,
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.deepIndigo,
                                ),
                          ),
                          Text(
                            verse.titleEn,
                            style: TextStyle(color: Colors.grey.shade700),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Audio Recite / Sing Controls
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    FilledButton.icon(
                      key: const Key('padya_sing_btn'),
                      onPressed: () =>
                          _playPoemRecitation(wordByWord: false),
                      icon: Icon(
                        _isPlaying && !_wordByWordMode
                            ? Icons.graphic_eq
                            : Icons.music_note,
                      ),
                      label: Text(
                        _isPlaying && !_wordByWordMode
                            ? 'Reciting…'
                            : 'Recite / Sing Poem',
                      ),
                    ),
                    FilledButton.tonalIcon(
                      key: const Key('padya_word_by_word_btn'),
                      onPressed: () => _playPoemRecitation(wordByWord: true),
                      icon: Icon(
                        _isPlaying && _wordByWordMode
                            ? Icons.graphic_eq
                            : Icons.record_voice_over,
                        size: 18,
                      ),
                      label: const Text('Word-by-Word'),
                    ),
                    if (_isPlaying)
                      OutlinedButton.icon(
                        key: const Key('padya_stop_btn'),
                        onPressed: _stopPlayback,
                        icon: const Icon(Icons.stop, size: 18),
                        label: const Text('Stop'),
                      ),
                    FilterChip(
                      label: const Text('Slow Pace'),
                      selected: _slowPace,
                      onSelected: (v) => setState(() => _slowPace = v),
                    ),
                    ActionChip(
                      key: const Key('padya_voice_btn'),
                      avatar: const Icon(Icons.record_voice_over, size: 16),
                      label: Text(_speech.activeVoice.name.split('·').first.trim()),
                      onPressed: () async {
                        _stopPlayback();
                        await showTeluguVoiceSelector(context);
                        if (mounted) setState(() {});
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Poetic Lines with Live Synchronized Word Highlighting
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.warmIvory,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppTheme.deepIndigo.withValues(alpha: 0.16),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tap any word to hear it, or press Recite / Sing to follow along:',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ...List.generate(verse.lines.length, (lineIdx) {
                        final line = verse.lines[lineIdx];
                        final isLineActive = lineIdx == _activeLineIdx;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: isLineActive
                                ? AppTheme.turmeric.withValues(alpha: 0.14)
                                : Colors.white.withValues(alpha: 0.7),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isLineActive
                                  ? AppTheme.terracotta.withValues(alpha: 0.55)
                                  : Colors.transparent,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: List.generate(line.words.length, (wIdx) {
                                  final word = line.words[wIdx];
                                  final isWordActive =
                                      isLineActive && wIdx == _activeWordIdx;
                                  return GestureDetector(
                                    key: Key('padya_word_${lineIdx}_$wIdx'),
                                    onTap: () =>
                                        _tapSingleWord(lineIdx, wIdx, word),
                                    child: AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 140),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isWordActive
                                            ? AppTheme.terracotta
                                            : Colors.transparent,
                                        borderRadius: BorderRadius.circular(8),
                                        boxShadow: isWordActive
                                            ? [
                                                BoxShadow(
                                                  color: AppTheme.terracotta
                                                      .withValues(alpha: 0.35),
                                                  blurRadius: 8,
                                                  offset: const Offset(0, 2),
                                                ),
                                              ]
                                            : null,
                                      ),
                                      child: Text(
                                        word.text,
                                        style: TextStyle(
                                          fontSize: 21,
                                          height: 1.4,
                                          fontWeight: isWordActive
                                              ? FontWeight.w800
                                              : FontWeight.w600,
                                          color: isWordActive
                                              ? Colors.white
                                              : AppTheme.deepIndigo,
                                        ),
                                      ),
                                    ),
                                  );
                                }),
                              ),
                              if (progress.showTransliteration &&
                                  line.translit.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  line.translit,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontStyle: FontStyle.italic,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Collapsible Meaning (భావం + English)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'భావం (Meaning)',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.deepIndigo,
                          ),
                    ),
                    TextButton.icon(
                      onPressed: () =>
                          setState(() => _showMeaning = !_showMeaning),
                      icon: Icon(
                        _showMeaning
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        size: 16,
                      ),
                      label: Text(_showMeaning ? 'Hide' : 'Show'),
                    ),
                  ],
                ),
                if (_showMeaning)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.leafGreen.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppTheme.leafGreen.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          verse.meaningTe,
                          style: const TextStyle(
                            fontSize: 15,
                            height: 1.5,
                            color: AppTheme.deepIndigo,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          verse.meaningEn,
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.4,
                            color: Colors.grey.shade800,
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 14),

                // Previous / Next Poem Navigation
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => _selectVerse(
                        (_selectedIdx - 1 + widget.verses.length) %
                            widget.verses.length,
                      ),
                      icon: const Icon(Icons.chevron_left),
                      label: const Text('Previous'),
                    ),
                    Text(
                      'పద్యం ${verse.number} / ${widget.verses.length}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.deepIndigo,
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: () => _selectVerse(
                        (_selectedIdx + 1) % widget.verses.length,
                      ),
                      icon: const Icon(Icons.chevron_right),
                      label: const Text('Next Poem'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
