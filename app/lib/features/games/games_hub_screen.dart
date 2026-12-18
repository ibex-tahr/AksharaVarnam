import 'package:material_ui/material_ui.dart';

import '../../core/data/curriculum_models.dart';
import 'crossword_game_screen.dart';
import 'picture_word_game_screen.dart';

/// Unified Games Hub: 5-Level Telugu Crosswords + 4-Mode Match Picture to Word.
class GamesHubScreen extends StatefulWidget {
  const GamesHubScreen({super.key, required this.bundle});

  final CurriculumBundle bundle;

  @override
  State<GamesHubScreen> createState() => _GamesHubScreenState();
}

class _GamesHubScreenState extends State<GamesHubScreen> {
  int _selectedGame = 0;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: SegmentedButton<int>(
            segments: const [
              ButtonSegment(
                value: 0,
                label: Text('పదకేళి (Crosswords L1–5)'),
                icon: Icon(Icons.grid_on),
              ),
              ButtonSegment(
                value: 1,
                label: Text('చిత్రం–పదం (Pic Match)'),
                icon: Icon(Icons.image_search),
              ),
            ],
            selected: {_selectedGame},
            onSelectionChanged: (s) => setState(() => _selectedGame = s.first),
          ),
        ),
        Expanded(
          child: _selectedGame == 0
              ? CrosswordGameScreen(puzzles: widget.bundle.crosswords)
              : PictureWordGameScreen(cards: widget.bundle.pictureWords),
        ),
      ],
    );
  }
}
