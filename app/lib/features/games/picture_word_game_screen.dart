import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/data/curriculum_models.dart';
import '../../core/data/curriculum_repository.dart';
import '../../core/fsrs/fsrs_engine.dart';
import '../../core/theme/app_theme.dart';

/// 4-Mode Match Picture to Word (`చిత్రం – పదం జతపరచడం`) Game.
///
/// Modes:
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
  int _selectedMode = 1;
  int _cardIdx = 0;
  int _streak = 0;
  String? _selectedAnswer;
  bool _isSpeaking = false;

  List<PictureWordCard> get _modeCards =>
      widget.cards.where((c) => c.mode == _selectedMode).toList();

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
      _streak = correct ? _streak + 1 : 0;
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
    });
  }

  @override
  Widget build(BuildContext context) {
    final progress = ref.watch(progressProvider);
    final card = _currentCard;
    final options = _optionsFor(card);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final (m, label) in [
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
                    }),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Row(
                  children: [
                    Chip(label: Text('Grade ${card.grade} · ${card.nodeId}')),
                    const Spacer(),
                    Chip(
                      avatar: const Text('🔥'),
                      label: Text('Streak: $_streak'),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(card.emoji, style: const TextStyle(fontSize: 72)),
                const SizedBox(height: 10),
                Text(
                  card.meaning,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.deepIndigo,
                      ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: () => _playHint(card, slow: false),
                      icon: Icon(_isSpeaking ? Icons.graphic_eq : Icons.volume_up),
                      label: Text(_isSpeaking ? 'Playing…' : 'Listen Hint'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _playHint(card, slow: true),
                      icon: const Icon(Icons.slow_motion_video, size: 18),
                      label: const Text('Slow'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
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
                      '${card.word} (${card.translit})',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _nextCard,
                    icon: const Icon(Icons.arrow_forward),
                    label: const Text('Next Picture'),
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
