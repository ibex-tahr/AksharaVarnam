import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data/curriculum_models.dart';
import '../../core/data/curriculum_repository.dart';
import '../../core/fsrs/fsrs_engine.dart';
import '../../core/telugu/akshara_utils.dart';
import '../../core/theme/app_theme.dart';
import 'handwriting_pad.dart';

/// Filter categories for the Simple Words Scribe Pad.
enum ScribeWordFilter { saralaPadalu, allShortWords }

/// Interactive Word Scribe Pad (`పద లేఖన పలక`) for practicing writing the
/// simple words extracted from `1_Telugu_Textbook.pdf` and checking them
/// 100% offline with visual stroke feedback.
///
/// Supports both:
///   - **Whole Word Mode:** Write the complete word (e.g. `పడవ`) on the 4-line
///     canvas and check all strokes at once.
///   - **Letter-by-Letter Mode:** Step through each Akshara (`ప` → `డ` → `వ`)
///     individually with checkmarks per syllable.
class WordScribePadView extends ConsumerStatefulWidget {
  const WordScribePadView({
    super.key,
    required this.cards,
    this.initialWord,
    this.onDrawingChanged,
    this.embedded = true,
  });

  final List<PictureWordCard> cards;
  final String? initialWord;
  final ValueChanged<bool>? onDrawingChanged;
  final bool embedded;

  @override
  ConsumerState<WordScribePadView> createState() => _WordScribePadViewState();
}

class _WordScribePadViewState extends ConsumerState<WordScribePadView> {
  ScribeWordFilter _filter = ScribeWordFilter.saralaPadalu;
  bool _wholeWordMode = true;
  int _selectedIdx = 0;
  int _activeAksharaIdx = 0;
  bool _isDrawing = false;
  final Set<String> _masteredWords = {};
  final Set<int> _passedAksharaIndices = {};

  /// Friendly Class 1 anchor order so learners start with familiar words.
  static const List<String> _priorityWords = [
    'పడవ',
    'పనస',
    'పలక',
    'తబల',
    'అరక',
    'గంప',
    'ఉడత',
    'ఊయల',
    'ఆట',
    'ఈల',
    'ఈగ',
    'ఓడ',
    'జడ',
    'వల',
    'తల',
    'గంట',
    'దండ',
    'మంచం',
    'కడవ',
    'రథం',
    'రంపం',
    'పటం',
    'ఫలం',
    'హంస',
  ];

  List<PictureWordCard> _buildDeck(ScribeWordFilter filter) {
    final seen = <String>{};
    final out = <PictureWordCard>[];
    for (final c in widget.cards) {
      if (c.imageAsset == null) continue;
      if (seen.contains(c.word)) continue;
      final aks = AksharaUtils.tokenize(c.word);
      if (aks.length < 2 || aks.length > 4) continue;
      if (filter == ScribeWordFilter.saralaPadalu) {
        if (AksharaUtils.hasGunintamOrOttu(c.word)) continue;
      } else {
        if (aks.length > 3) continue;
      }
      seen.add(c.word);
      out.add(c);
    }

    out.sort((a, b) {
      final ia = _priorityWords.indexOf(a.word);
      final ib = _priorityWords.indexOf(b.word);
      if (ia >= 0 && ib >= 0) return ia.compareTo(ib);
      if (ia >= 0) return -1;
      if (ib >= 0) return 1;
      return (a.page ?? 99).compareTo(b.page ?? 99);
    });
    return out;
  }

  @override
  void initState() {
    super.initState();
    if (widget.initialWord != null) {
      var deck = _buildDeck(ScribeWordFilter.saralaPadalu);
      var idx = deck.indexWhere((c) => c.word == widget.initialWord);
      if (idx < 0) {
        _filter = ScribeWordFilter.allShortWords;
        deck = _buildDeck(_filter);
        idx = deck.indexWhere((c) => c.word == widget.initialWord);
      }
      if (idx >= 0) _selectedIdx = idx;
    }
  }

  void _selectWord(int idx) {
    setState(() {
      _selectedIdx = idx;
      _activeAksharaIdx = 0;
      _passedAksharaIndices.clear();
    });
  }

  void _handleDrawingChanged(bool drawing) {
    if (_isDrawing != drawing) {
      setState(() => _isDrawing = drawing);
    }
    widget.onDrawingChanged?.call(drawing);
  }

  void _handleScored(PictureWordCard card, List<String> aksharas, int score) {
    final passed = score >= 65;
    if (_wholeWordMode) {
      if (passed) {
        setState(() => _masteredWords.add(card.word));
      }
      ref.read(progressProvider.notifier).recordReview(
            'scribe_word_${card.word}',
            'word',
            score >= 80 ? FsrsRating.good : FsrsRating.hard,
          );
    } else {
      if (passed) {
        setState(() {
          _passedAksharaIndices.add(_activeAksharaIdx);
          if (_passedAksharaIndices.length == aksharas.length) {
            _masteredWords.add(card.word);
          } else if (_activeAksharaIdx + 1 < aksharas.length) {
            _activeAksharaIdx++;
          }
        });
      }
      ref.read(progressProvider.notifier).recordReview(
            'glyph_${aksharas[_activeAksharaIdx]}',
            'glyph',
            score >= 80 ? FsrsRating.good : FsrsRating.hard,
          );
    }
  }

  Widget _buildContent(BuildContext context) {
    final speech = ref.read(speechServiceProvider);
    final progress = ref.watch(progressProvider);
    final deck = _buildDeck(_filter);
    if (deck.isEmpty) {
      return const Center(child: Text('No simple words available yet.'));
    }

    final safeIdx = _selectedIdx % deck.length;
    final card = deck[safeIdx];
    final aksharas = AksharaUtils.tokenize(card.word);
    final safeAkIdx = _activeAksharaIdx.clamp(0, aksharas.length - 1);
    final targetText = _wholeWordMode ? card.word : aksharas[safeAkIdx];
    final targetTranslit = _wholeWordMode
        ? card.translit
        : 'Akshara ${safeAkIdx + 1} of ${aksharas.length}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Filter & Mode Row
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ChoiceChip(
              label: Text(
                'సరళ పదాలు · Simple (${_buildDeck(ScribeWordFilter.saralaPadalu).length})',
              ),
              selected: _filter == ScribeWordFilter.saralaPadalu,
              onSelected: (_) => setState(() {
                _filter = ScribeWordFilter.saralaPadalu;
                _selectedIdx = 0;
                _activeAksharaIdx = 0;
                _passedAksharaIndices.clear();
              }),
            ),
            ChoiceChip(
              label: Text(
                'All Short Textbook Words (${_buildDeck(ScribeWordFilter.allShortWords).length})',
              ),
              selected: _filter == ScribeWordFilter.allShortWords,
              onSelected: (_) => setState(() {
                _filter = ScribeWordFilter.allShortWords;
                _selectedIdx = 0;
                _activeAksharaIdx = 0;
                _passedAksharaIndices.clear();
              }),
            ),
            Chip(
              avatar: const Icon(
                Icons.check_circle,
                size: 16,
                color: AppTheme.leafGreen,
              ),
              label: Text('Written: ${_masteredWords.length}/${deck.length}'),
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
        const SizedBox(height: 10),

        // Quick horizontal word strip
        SizedBox(
          height: 44,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: deck.length,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (_, i) {
              final item = deck[i];
              final isSelected = i == safeIdx;
              final done = _masteredWords.contains(item.word);
              return ChoiceChip(
                avatar: done
                    ? const Icon(Icons.check, size: 15, color: AppTheme.leafGreen)
                    : null,
                label: Text(
                  item.word,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                selected: isSelected,
                onSelected: (_) {
                  _selectWord(i);
                  speech.speak(item.word, slow: true);
                },
              );
            },
          ),
        ),
        const SizedBox(height: 12),

        // Target Picture + Meaning + Audio + Akshara Breakdown Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    if (card.imageAsset != null)
                      Container(
                        width: 96,
                        height: 82,
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppTheme.deepIndigo.withValues(alpha: 0.18),
                          ),
                        ),
                        child: Image.asset(
                          card.imageAsset!,
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => Center(
                            child: Text(
                              card.emoji,
                              style: const TextStyle(fontSize: 40),
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            card.word,
                            style: AppTheme.teluguDisplay(context, size: 30),
                          ),
                          if (progress.showTransliteration)
                            Text(
                              '${card.translit} — ${card.meaning}',
                              style: TextStyle(
                                color: Colors.grey.shade700,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          if (card.page != null)
                            Text(
                              'Class 1 Textbook · p.${card.page}',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade600,
                              ),
                            ),
                        ],
                      ),
                    ),
                    Column(
                      children: [
                        IconButton.filledTonal(
                          tooltip: 'Listen to word',
                          onPressed: () => speech.speak(
                            card.word,
                            fallbackTranslit: card.translit,
                          ),
                          icon: const Icon(Icons.volume_up),
                        ),
                        const SizedBox(height: 4),
                        IconButton.outlined(
                          tooltip: 'Slow pronunciation',
                          onPressed: () => speech.speak(
                            card.word,
                            slow: true,
                            fallbackTranslit: card.translit,
                          ),
                          icon: const Icon(Icons.slow_motion_video, size: 18),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Whole Word vs Letter-by-Letter Scribe Mode Toggle
                Row(
                  children: [
                    Expanded(
                      child: SegmentedButton<bool>(
                        segments: const [
                          ButtonSegment(
                            value: true,
                            icon: Icon(Icons.edit_note, size: 18),
                            label: Text('Write Whole Word'),
                          ),
                          ButtonSegment(
                            value: false,
                            icon: Icon(Icons.spellcheck, size: 18),
                            label: Text('Letter by Letter'),
                          ),
                        ],
                        selected: {_wholeWordMode},
                        onSelectionChanged: (v) => setState(() {
                          _wholeWordMode = v.first;
                          _activeAksharaIdx = 0;
                        }),
                      ),
                    ),
                  ],
                ),

                // Akshara slots strip (tappable in Letter-by-Letter mode)
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: List.generate(aksharas.length, (i) {
                    final ak = aksharas[i];
                    final isCurrent = !_wholeWordMode && i == safeAkIdx;
                    final isDone = _passedAksharaIndices.contains(i) ||
                        _masteredWords.contains(card.word);
                    return ActionChip(
                      backgroundColor: isCurrent
                          ? AppTheme.terracotta
                          : isDone
                              ? AppTheme.leafGreen.withValues(alpha: 0.16)
                              : null,
                      avatar: isDone
                          ? Icon(
                              Icons.check_circle,
                              size: 16,
                              color: isCurrent
                                  ? Colors.white
                                  : AppTheme.leafGreen,
                            )
                          : null,
                      label: Text(
                        ak,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: isCurrent ? Colors.white : AppTheme.deepIndigo,
                        ),
                      ),
                      onPressed: () {
                        speech.speak(ak, slow: true);
                        if (!_wholeWordMode) {
                          setState(() => _activeAksharaIdx = i);
                        }
                      },
                    );
                  }),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),

        // 4-Line Offline Scribe Pad with Green/Amber/Red/Blue Validation
        TeluguHandwritingPad(
          key: Key('word_scribe_pad_${card.id}_${_wholeWordMode ? 'w' : safeAkIdx}'),
          targetGlyph: targetText,
          transliteration: targetTranslit,
          headerTitle: _wholeWordMode
              ? 'పదం రాయండి — Scribe "$targetText"'
              : 'అక్షరం ${safeAkIdx + 1}/${aksharas.length} — Scribe "$targetText"',
          onDrawingChanged: _handleDrawingChanged,
          onScored: (score) => _handleScored(card, aksharas, score),
        ),
        const SizedBox(height: 10),

        // Previous / Next Word navigation
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            OutlinedButton.icon(
              onPressed: () =>
                  _selectWord((safeIdx - 1 + deck.length) % deck.length),
              icon: const Icon(Icons.chevron_left),
              label: const Text('Previous Word'),
            ),
            Text(
              'Word ${safeIdx + 1} / ${deck.length}',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppTheme.deepIndigo,
              ),
            ),
            FilledButton.icon(
              onPressed: () => _selectWord((safeIdx + 1) % deck.length),
              icon: const Icon(Icons.chevron_right),
              label: const Text('Next Word'),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.embedded) {
      return _buildContent(context);
    }
    return Scaffold(
      appBar: AppBar(title: const Text('పద లేఖన పలక — Word Scribe Pad')),
      body: ListView(
        physics: _isDrawing
            ? const NeverScrollableScrollPhysics()
            : const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [_buildContent(context)],
      ),
    );
  }
}
