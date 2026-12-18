import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/data/curriculum_models.dart';
import '../../core/data/curriculum_repository.dart';
import '../../core/fsrs/fsrs_engine.dart';
import '../../core/theme/app_theme.dart';
import '../handwriting/word_scribe_pad_screen.dart';

/// Match Picture to Word (`చిత్రం – పదం జతపరచడం`) Quiz Game.
///
/// Modes:
/// 0: Class 1 Telugu Textbook Pictures (95 illustrations extracted from pp. 10–21)
/// 1: Grade 1–2 Visual Anchors
/// 2: Minimal-Pair Picture Traps (`కల/కాలం`, `కప్ప/కప్పు`, `మల/మాల`)
/// 3: Action & Tense Scene Match
/// 4: Idiom Scene Match
class PictureWordGameScreen extends ConsumerStatefulWidget {
  const PictureWordGameScreen({super.key, required this.cards});

  final List<PictureWordCard> cards;

  @override
  ConsumerState<PictureWordGameScreen> createState() =>
      _PictureWordGameScreenState();
}

class _PictureWordGameScreenState extends ConsumerState<PictureWordGameScreen> {
  static const String _kAllSections = 'All';

  late int _selectedMode;
  String _selectedSection = _kAllSections;
  bool _shuffled = true;
  int _shuffleSeed = 42;
  int _cardIdx = 0;
  int _streak = 0;
  int _correctCount = 0;
  int _attemptedCount = 0;
  String? _selectedAnswer;
  bool _hintRevealed = false;
  bool _isSpeaking = false;

  @override
  void initState() {
    super.initState();
    final hasTextbook = widget.cards.any((c) => c.mode == 0);
    _selectedMode = hasTextbook ? 0 : 1;
  }

  List<String> get _textbookSections {
    final seen = <String>[];
    for (final c in widget.cards.where((c) => c.mode == 0)) {
      final sec = c.section;
      if (sec != null && sec.isNotEmpty && !seen.contains(sec)) {
        seen.add(sec);
      }
    }
    return [_kAllSections, ...seen];
  }

  List<PictureWordCard> get _modeCards {
    var list = widget.cards.where((c) => c.mode == _selectedMode).toList();
    if (_selectedMode == 0 && _selectedSection != _kAllSections) {
      list = list.where((c) => c.section == _selectedSection).toList();
    }
    if (_selectedMode == 0 && _shuffled) {
      final copy = List<PictureWordCard>.from(list);
      copy.shuffle(math.Random(_shuffleSeed));
      return copy;
    }
    return list;
  }

  PictureWordCard get _currentCard =>
      _modeCards[_cardIdx % _modeCards.length];

  List<String> _optionsFor(PictureWordCard card) {
    final list = [card.word, ...card.trapWords];
    list.sort((a, b) => a.hashCode.compareTo(b.hashCode));
    return list;
  }

  void _playHint(PictureWordCard card, {bool slow = true}) {
    ref.read(speechServiceProvider).speak(
          card.word,
          slow: slow,
          fallbackTranslit: card.translit,
        );
    setState(() => _isSpeaking = true);
    Future<void>.delayed(const Duration(milliseconds: 900), () {
      if (mounted) setState(() => _isSpeaking = false);
    });
  }

  void _pickAnswer(String choice) {
    if (_selectedAnswer != null) return;
    final correct = choice == _currentCard.word;
    setState(() {
      _selectedAnswer = choice;
      _attemptedCount++;
      if (correct) {
        _correctCount++;
        _streak++;
      } else {
        _streak = 0;
      }
    });
    ref.read(progressProvider.notifier).recordReview(
          'word_${_currentCard.word}',
          'word',
          correct ? FsrsRating.good : FsrsRating.again,
        );
    _playHint(_currentCard, slow: false);
  }

  void _nextCard() {
    setState(() {
      _cardIdx = (_cardIdx + 1) % _modeCards.length;
      _selectedAnswer = null;
      _hintRevealed = false;
    });
  }

  void _prevCard() {
    setState(() {
      _cardIdx = (_cardIdx - 1 + _modeCards.length) % _modeCards.length;
      _selectedAnswer = null;
      _hintRevealed = false;
    });
  }

  void _reshuffle() {
    setState(() {
      _shuffled = true;
      _shuffleSeed = DateTime.now().millisecondsSinceEpoch & 0x7FFFFFFF;
      _cardIdx = 0;
      _selectedAnswer = null;
      _hintRevealed = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final progress = ref.watch(progressProvider);
    final deck = _modeCards;
    if (deck.isEmpty) {
      return const Center(child: Text('No picture cards available.'));
    }
    final card = _currentCard;
    final options = _optionsFor(card);
    final textbookCount = widget.cards.where((c) => c.mode == 0).length;
    final isTextbookImage = card.imageAsset != null;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Mode Selector
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final (m, label) in [
                if (textbookCount > 0)
                  (0, '📖 Textbook Pictures ($textbookCount)'),
                (1, 'Mode 1 · Anchors'),
                (2, 'Mode 2 · Minimal Pairs'),
                (3, 'Mode 3 · Action/Tense'),
                (4, 'Mode 4 · Idioms'),
              ])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(label),
                    selected: _selectedMode == m,
                    onSelected: (_) => setState(() {
                      _selectedMode = m;
                      _cardIdx = 0;
                      _selectedAnswer = null;
                      _hintRevealed = false;
                    }),
                  ),
                ),
            ],
          ),
        ),

        // Textbook Section Filter & Shuffle Bar (Mode 0)
        if (_selectedMode == 0) ...[
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _textbookSections.map((sec) {
                final count = sec == _kAllSections
                    ? textbookCount
                    : widget.cards
                        .where((c) => c.mode == 0 && c.section == sec)
                        .length;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: FilterChip(
                    label: Text('$sec ($count)',
                        style: const TextStyle(fontSize: 12)),
                    visualDensity: VisualDensity.compact,
                    selected: _selectedSection == sec,
                    onSelected: (_) => setState(() {
                      _selectedSection = sec;
                      _cardIdx = 0;
                      _selectedAnswer = null;
                      _hintRevealed = false;
                    }),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                'Card ${(_cardIdx % deck.length) + 1} / ${deck.length}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppTheme.deepIndigo,
                ),
              ),
              if (_attemptedCount > 0) ...[
                const SizedBox(width: 10),
                Text(
                  'Score: $_correctCount/$_attemptedCount',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppTheme.leafGreen,
                  ),
                ),
              ],
              const Spacer(),
              TextButton.icon(
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
                onPressed: () => setState(() {
                  _shuffled = !_shuffled;
                  _cardIdx = 0;
                  _selectedAnswer = null;
                  _hintRevealed = false;
                }),
                icon: Icon(
                  _shuffled ? Icons.shuffle : Icons.format_list_numbered,
                  size: 16,
                ),
                label: Text(_shuffled ? 'Shuffled' : 'Book Order'),
              ),
              IconButton(
                tooltip: 'New random order',
                visualDensity: VisualDensity.compact,
                onPressed: _reshuffle,
                icon: const Icon(Icons.refresh, size: 18),
              ),
            ],
          ),
        ],

        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Row(
                  children: [
                    Chip(
                      label: Text(
                        card.page != null
                            ? 'Class 1 Textbook · p.${card.page}'
                            : 'Grade ${card.grade} · ${card.nodeId}',
                      ),
                    ),
                    const Spacer(),
                    Chip(
                      avatar: const Text('🔥'),
                      label: Text('Streak: $_streak'),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Picture display: real extracted textbook artwork OR emoji
                if (isTextbookImage)
                  Container(
                    key: Key('textbook_picture_${card.id}'),
                    width: double.infinity,
                    height: 190,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppTheme.deepIndigo.withValues(alpha: 0.2),
                        width: 1.5,
                      ),
                    ),
                    child: Image.asset(
                      card.imageAsset!,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => Center(
                        child: Text(
                          card.emoji,
                          style: const TextStyle(fontSize: 64),
                        ),
                      ),
                    ),
                  )
                else
                  Text(card.emoji, style: const TextStyle(fontSize: 72)),

                const SizedBox(height: 12),

                // For Textbook Picture Quiz, keep English meaning hidden until answered or Hint tapped
                if (!isTextbookImage)
                  Text(
                    card.meaning,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppTheme.deepIndigo,
                        ),
                    textAlign: TextAlign.center,
                  )
                else if (_selectedAnswer != null || _hintRevealed)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppTheme.turmeric.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      card.letter != null
                          ? '💡 ${card.meaning}  •  Letter: ${card.letter}'
                          : '💡 ${card.meaning}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppTheme.deepIndigo,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  )
                else
                  Text(
                    'చిత్రాన్ని చూసి సరైన తెలుగు పదాన్ని ఎంచుకోండి',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade700,
                    ),
                    textAlign: TextAlign.center,
                  ),

                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: () => _playHint(card, slow: false),
                      icon: Icon(
                          _isSpeaking ? Icons.graphic_eq : Icons.volume_up),
                      label: Text(_isSpeaking ? 'Playing…' : 'Listen Hint'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _playHint(card, slow: true),
                      icon: const Icon(Icons.slow_motion_video, size: 18),
                      label: const Text('Slow'),
                    ),
                    if (isTextbookImage && _selectedAnswer == null)
                      OutlinedButton.icon(
                        key: const Key('picture_quiz_hint_btn'),
                        onPressed: () =>
                            setState(() => _hintRevealed = !_hintRevealed),
                        icon: Icon(
                          _hintRevealed
                              ? Icons.visibility_off_outlined
                              : Icons.lightbulb_outline,
                          size: 18,
                        ),
                        label: Text(_hintRevealed ? 'Hide Hint' : 'Hint'),
                      ),
                  ],
                ),
                const SizedBox(height: 16),

                // 4-Option Telugu Word Choices
                ...options.map((opt) {
                  final isPicked = _selectedAnswer == opt;
                  final isRight = opt == card.word;
                  Color? bg;
                  if (_selectedAnswer != null) {
                    if (isRight) {
                      bg = AppTheme.leafGreen.withValues(alpha: 0.18);
                    } else if (isPicked) {
                      bg = Colors.red.withValues(alpha: 0.16);
                    }
                  }
                  return Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 10),
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        backgroundColor: bg,
                        padding: const EdgeInsets.symmetric(
                            vertical: 16, horizontal: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () => _pickAnswer(opt),
                      child: Text(
                        opt,
                        style: AppTheme.teluguBody(context, size: 22),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }),

                if (_selectedAnswer != null) ...[
                  const SizedBox(height: 8),
                  if (progress.showTransliteration)
                    Text(
                      '${card.word} (${card.translit}) — ${card.meaning}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                      textAlign: TextAlign.center,
                    ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      if (isTextbookImage)
                        OutlinedButton.icon(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => WordScribePadView(
                                  cards: widget.cards,
                                  initialWord: card.word,
                                  embedded: false,
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.edit_note, size: 18),
                          label: const Text('Write Word'),
                        ),
                      FilledButton.icon(
                        onPressed: _nextCard,
                        icon: const Icon(Icons.arrow_forward),
                        label: const Text('Next Picture'),
                      ),
                    ],
                  ),
                ] else if (deck.length > 1) ...[
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton.icon(
                        onPressed: _prevCard,
                        icon: const Icon(Icons.chevron_left),
                        label: const Text('Previous'),
                      ),
                      TextButton.icon(
                        onPressed: _nextCard,
                        icon: const Icon(Icons.chevron_right),
                        label: const Text('Skip'),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
