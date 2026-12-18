import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data/curriculum_models.dart';
import '../../core/data/curriculum_repository.dart';
import '../dictionary/dictionary_screen.dart';
import '../grammar/grammar_labs_screen.dart';
import '../padya/padya_ratnalu_screen.dart';
import 'akshara_rain_game.dart';
import 'crossword_game_screen.dart';
import 'picture_word_game_screen.dart';

/// Unified Games, Padya Ratnalu, Dictionary & Grammar Labs Hub:
/// Crosswords (L1–5), Picture–Word Match, Padya Ratnalu Sing-Along,
/// Dictionary & Random 4-Option Quiz, Akshara Rain, and Grade 3–10 Grammar Labs.
class GamesHubScreen extends ConsumerStatefulWidget {
  const GamesHubScreen({super.key, required this.bundle});

  final CurriculumBundle bundle;

  @override
  ConsumerState<GamesHubScreen> createState() => _GamesHubScreenState();
}

class _GamesHubScreenState extends ConsumerState<GamesHubScreen> {
  int _selectedGame = 0;

  @override
  Widget build(BuildContext context) {
    final progress = ref.watch(progressProvider);
    final mergedPictureWords = [
      ...progress.publishedPictureWords,
      ...widget.bundle.pictureWords,
    ];

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SegmentedButton<int>(
              segments: const [
                ButtonSegment(
                  value: 0,
                  label: Text('Crosswords L1–5'),
                  icon: Icon(Icons.grid_on),
                ),
                ButtonSegment(
                  value: 1,
                  label: Text('Picture Match'),
                  icon: Icon(Icons.image_search),
                ),
                ButtonSegment(
                  value: 5,
                  label: Text('పద్య రత్నాలు'),
                  icon: Icon(Icons.music_note),
                ),
                ButtonSegment(
                  value: 2,
                  label: Text('Dictionary & Quiz'),
                  icon: Icon(Icons.menu_book),
                ),
                ButtonSegment(
                  value: 3,
                  label: Text('Akshara Rain'),
                  icon: Icon(Icons.water_drop_outlined),
                ),
                ButtonSegment(
                  value: 4,
                  label: Text('Grammar Labs'),
                  icon: Icon(Icons.auto_stories),
                ),
              ],
              selected: {_selectedGame},
              onSelectionChanged: (s) {
                setState(() => _selectedGame = s.first);
                ref.read(progressProvider.notifier).updateResume(
                      (r) => r.copyWith(
                        tabIndex: 2,
                        subIndex: s.first,
                        activityLabel: switch (s.first) {
                          0 => 'Games · Telugu Akshara Crosswords',
                          1 => 'Games · Match Picture to Word',
                          2 => 'Dictionary & Random 4-Option Quiz',
                          3 => 'Games · Akshara Rain',
                          5 => 'పద్య రత్నాలు · Padya Ratnalu Sing-Along',
                          _ => 'Grammar Labs · Sentence Train & Sandhi',
                        },
                      ),
                    );
              },
            ),
          ),
        ),
        Expanded(
          child: switch (_selectedGame) {
            0 => CrosswordGameScreen(puzzles: widget.bundle.crosswords),
            1 => PictureWordGameScreen(cards: mergedPictureWords),
            2 => const DictionaryScreen(),
            3 => AksharaRainGame(varnamala: widget.bundle.varnamala),
            5 => PadyaRatnaluScreen(verses: widget.bundle.padyaRatnalu),
            _ => GrammarLabsScreen(labs: widget.bundle.grammarLabs),
          },
        ),
      ],
    );
  }
}
