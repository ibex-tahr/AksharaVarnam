import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/data/curriculum_models.dart';
import '../../core/data/curriculum_repository.dart';
import '../../core/theme/app_theme.dart';

/// Playable 5-Level Telugu Akshara-grid Crossword (`పదకేళి / గళ్ళనుడికట్టు`).
///
/// Every grid cell holds one complete Telugu Akshara cluster (e.g., `తె`, `లు`, `గు`),
/// and learners can fill cells with a tap-friendly Akshara Tile Bank without
/// needing a Telugu system keyboard installed.
class CrosswordGameScreen extends ConsumerStatefulWidget {
  const CrosswordGameScreen({super.key, required this.puzzles});

  final List<CrosswordPuzzle> puzzles;

  @override
  ConsumerState<CrosswordGameScreen> createState() =>
      _CrosswordGameScreenState();
}

class _CrosswordGameScreenState extends ConsumerState<CrosswordGameScreen> {
  int _selectedPuzzleIdx = 0;
  final Map<String, String> _userGrid = {};
  (int, int)? _selectedCell;
  bool _checked = false;
  bool _completedAwarded = false;

  @override
  void initState() {
    super.initState();
    final resume = ref.read(progressProvider).resume;
    if (resume.crosswordPuzzleIdx >= 0 &&
        resume.crosswordPuzzleIdx < widget.puzzles.length) {
      _selectedPuzzleIdx = resume.crosswordPuzzleIdx;
      _userGrid.addAll(resume.crosswordCells);
    }
  }

  CrosswordPuzzle get _puzzle => widget.puzzles[_selectedPuzzleIdx];

  String _cellKey(int r, int c) => '$r,$c';

  void _saveResume() {
    ref.read(progressProvider.notifier).updateResume(
          (r) => r.copyWith(
            tabIndex: 2,
            subIndex: 0,
            activityLabel: 'Crossword L${_puzzle.level} · ${_puzzle.titleTe}',
            lastNodeId: _puzzle.nodeId,
            crosswordPuzzleIdx: _selectedPuzzleIdx,
            crosswordCells: Map<String, String>.from(_userGrid),
          ),
        );
  }

  void _selectPuzzle(int idx) {
    setState(() {
      _selectedPuzzleIdx = idx;
      _userGrid.clear();
      _selectedCell = null;
      _checked = false;
      _completedAwarded = false;
    });
    _saveResume();
  }

  void _placeTile(String akshara) {
    if (_selectedCell == null) {
      // Auto-select first empty playable cell
      for (var r = 0; r < _puzzle.rows; r++) {
        for (var c = 0; c < _puzzle.cols; c++) {
          if (_puzzle.grid[r][c] != null &&
              (_userGrid[_cellKey(r, c)] ?? '').isEmpty) {
            _selectedCell = (r, c);
            break;
          }
        }
        if (_selectedCell != null) break;
      }
    }
    if (_selectedCell == null) return;
    final (r, c) = _selectedCell!;
    setState(() {
      _userGrid[_cellKey(r, c)] = akshara;
      _checked = false;
      // Advance cursor to next empty cell
      _selectedCell = _findNextEmptyCell(r, c) ?? _selectedCell;
    });
    _saveResume();
  }

  (int, int)? _findNextEmptyCell(int startR, int startC) {
    for (var c = startC + 1; c < _puzzle.cols; c++) {
      if (_puzzle.grid[startR][c] != null &&
          (_userGrid[_cellKey(startR, c)] ?? '').isEmpty) {
        return (startR, c);
      }
    }
    for (var r = startR + 1; r < _puzzle.rows; r++) {
      if (_puzzle.grid[r][startC] != null &&
          (_userGrid[_cellKey(r, startC)] ?? '').isEmpty) {
        return (r, startC);
      }
    }
    for (var r = 0; r < _puzzle.rows; r++) {
      for (var c = 0; c < _puzzle.cols; c++) {
        if (_puzzle.grid[r][c] != null &&
            (_userGrid[_cellKey(r, c)] ?? '').isEmpty) {
          return (r, c);
        }
      }
    }
    return null;
  }

  void _revealHintCell() {
    final target = _selectedCell ?? _findNextEmptyCell(0, -1);
    if (target == null) return;
    final (r, c) = target;
    final solution = _puzzle.grid[r][c];
    if (solution == null) return;
    setState(() {
      _userGrid[_cellKey(r, c)] = solution;
      _selectedCell = _findNextEmptyCell(r, c);
    });
  }

  void _checkPuzzle() {
    var total = 0;
    var correct = 0;
    for (var r = 0; r < _puzzle.rows; r++) {
      for (var c = 0; c < _puzzle.cols; c++) {
        final sol = _puzzle.grid[r][c];
        if (sol != null) {
          total++;
          if (_userGrid[_cellKey(r, c)] == sol) correct++;
        }
      }
    }
    setState(() => _checked = true);
    if (correct == total && !_completedAwarded) {
      _completedAwarded = true;
      ref.read(progressProvider.notifier).addXp(40);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.leafGreen,
          content: Text(
            'శభాష్! Solved ${_puzzle.titleTe} (+40 XP)',
          ),
        ),
      );
    }
  }

  Map<String, int> _clueNumbers() {
    final map = <String, int>{};
    for (final cl in _puzzle.clues) {
      map[_cellKey(cl.row, cl.col)] = cl.number;
    }
    return map;
  }

  @override
  Widget build(BuildContext context) {
    final speech = ref.read(speechServiceProvider);
    final clueNums = _clueNumbers();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Level Selector Chips (Levels 1–5)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: List.generate(widget.puzzles.length, (i) {
              final p = widget.puzzles[i];
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text('L${p.level} · ${p.gradeRange}'),
                  selected: _selectedPuzzleIdx == i,
                  onSelected: (_) => _selectPuzzle(i),
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          _puzzle.titleTe,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: AppTheme.deepIndigo,
              ),
        ),
        Text(
          '${_puzzle.titleEn} • ${_puzzle.rows}×${_puzzle.cols} Akshara Grid',
          style: TextStyle(color: Colors.grey.shade700),
        ),
        const SizedBox(height: 14),

        // Akshara Grid
        Center(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Column(
              children: List.generate(_puzzle.rows, (r) {
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(_puzzle.cols, (c) {
                    final sol = _puzzle.grid[r][c];
                    if (sol == null) {
                      return Container(
                        width: 48,
                        height: 48,
                        margin: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: AppTheme.deepIndigo.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      );
                    }
                    final val = _userGrid[_cellKey(r, c)] ?? '';
                    final isSelected = _selectedCell == (r, c);
                    final numLabel = clueNums[_cellKey(r, c)];
                    Color bg = Colors.white;
                    if (_checked && val.isNotEmpty) {
                      bg = val == sol
                          ? AppTheme.leafGreen.withValues(alpha: 0.2)
                          : Colors.red.withValues(alpha: 0.18);
                    } else if (isSelected) {
                      bg = AppTheme.turmeric.withValues(alpha: 0.25);
                    }

                    return GestureDetector(
                      onTap: () => setState(() => _selectedCell = (r, c)),
                      child: Container(
                        width: 48,
                        height: 48,
                        margin: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isSelected
                                ? AppTheme.terracotta
                                : AppTheme.deepIndigo.withValues(alpha: 0.35),
                            width: isSelected ? 2.2 : 1.1,
                          ),
                        ),
                        child: Stack(
                          children: [
                            if (numLabel != null)
                              Positioned(
                                top: 2,
                                left: 4,
                                child: Text(
                                  '$numLabel',
                                  style: const TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.deepIndigo,
                                  ),
                                ),
                              ),
                            Center(
                              child: Text(
                                val,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.deepIndigo,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                );
              }),
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Controls
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            OutlinedButton.icon(
              onPressed: _revealHintCell,
              icon: const Icon(Icons.lightbulb_outline, size: 18),
              label: const Text('Hint 1 Akshara'),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: () => setState(() {
                _userGrid.clear();
                _checked = false;
              }),
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Reset'),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              onPressed: _checkPuzzle,
              icon: const Icon(Icons.check, size: 18),
              label: const Text('Check'),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Touch-Friendly Akshara Tile Bank
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Akshara Tile Bank (Tap cell, then tap syllable):',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _puzzle.tileBank
                      .map(
                        (ak) => ActionChip(
                          label: Text(
                            ak,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          onPressed: () {
                            speech.speak(ak, slow: true);
                            _placeTile(ak);
                          },
                        ),
                      )
                      .toList(),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Across & Down Clues
        Text(
          'Clues (ఆధారాలు)',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: AppTheme.deepIndigo,
              ),
        ),
        const SizedBox(height: 6),
        ..._puzzle.clues.map(
          (cl) => Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: cl.direction == 'across'
                    ? AppTheme.terracotta
                    : AppTheme.deepIndigo,
                foregroundColor: Colors.white,
                child: Text('${cl.number}${cl.direction == 'across' ? '→' : '↓'}',
                    style: const TextStyle(fontSize: 12)),
              ),
              title: Text('${cl.pictureEmoji}  ${cl.clueEn}'),
              subtitle: Text('${cl.clueTe}  •  Hint: ${cl.hint}'),
              trailing: IconButton(
                tooltip: 'Listen to word audio',
                icon: const Icon(Icons.volume_up_outlined),
                onPressed: () => speech.speak(cl.word),
              ),
              onTap: () => setState(() => _selectedCell = (cl.row, cl.col)),
            ),
          ),
        ),
      ],
    );
  }
}
