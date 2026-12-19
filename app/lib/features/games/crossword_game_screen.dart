import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data/curriculum_models.dart';
import '../../core/data/curriculum_repository.dart';
import '../../core/theme/app_theme.dart';

/// Playable 5-Level Telugu Akshara-grid Crossword (`పదకేళి / గళ్ళనుడికట్టు`).
///
/// Every grid cell holds one complete Telugu Akshara cluster (e.g., `తె`, `లు`, `గు`),
/// and learners can fill cells with a tap-friendly Akshara Tile Bank without
/// needing a Telugu system keyboard installed.
///
/// Smart direction-aware entry:
/// - Highlights the active word and shows a clear `→` / `↓` direction cue.
/// - Automatically advances to the next adjacent unfilled cell in the active
///   direction (and smoothly transitions to an adjacent crossing word once filled).
/// - Lets learners switch direction anytime via the Direction toggle button or
///   by tapping an intersection cell a second time.
class CrosswordGameScreen extends ConsumerStatefulWidget {
  const CrosswordGameScreen({super.key, required this.puzzles});

  final List<CrosswordPuzzle> puzzles;

  @override
  ConsumerState<CrosswordGameScreen> createState() =>
      _CrosswordGameScreenState();
}

class _CrosswordGameScreenState extends ConsumerState<CrosswordGameScreen> {
  int _selectedPuzzleIdx = 0;
  int _selectedLevelFilter = 1;
  final Map<String, String> _userGrid = {};
  final Set<String> _revealedHints = {};
  (int, int)? _selectedCell;
  String _direction = 'across'; // 'across' | 'down'
  bool _checked = false;
  bool _completedAwarded = false;

  @override
  void initState() {
    super.initState();
    final resume = ref.read(progressProvider).resume;
    if (resume.crosswordPuzzleIdx >= 0 &&
        resume.crosswordPuzzleIdx < widget.puzzles.length) {
      _selectedPuzzleIdx = resume.crosswordPuzzleIdx;
      _selectedLevelFilter = widget.puzzles[_selectedPuzzleIdx].level;
      _userGrid.addAll(resume.crosswordCells);
    } else if (widget.puzzles.isNotEmpty) {
      _selectedLevelFilter = widget.puzzles.first.level;
    }
    if (widget.puzzles.isNotEmpty) {
      _selectInitialCell();
    }
  }

  CrosswordPuzzle get _puzzle => widget.puzzles[_selectedPuzzleIdx];

  String _cellKey(int r, int c) => '$r,$c';

  String _clueKey(CrosswordClue cl) => '${cl.direction}_${cl.number}';

  bool _isPlayable(int r, int c) =>
      r >= 0 &&
      r < _puzzle.rows &&
      c >= 0 &&
      c < _puzzle.cols &&
      _puzzle.grid[r][c] != null;

  bool _isCellEmpty(int r, int c) => (_userGrid[_cellKey(r, c)] ?? '').isEmpty;

  List<(int, int)> _cellsOfClue(CrosswordClue cl) {
    final dr = cl.direction == 'across' ? 0 : 1;
    final dc = cl.direction == 'across' ? 1 : 0;
    return List.generate(
      cl.aksharas.length,
      (i) => (cl.row + dr * i, cl.col + dc * i),
    );
  }

  CrosswordClue? _clueContaining(int r, int c, String dir) {
    for (final cl in _puzzle.clues) {
      if (cl.direction != dir) continue;
      final dr = dir == 'across' ? 0 : 1;
      final dc = dir == 'across' ? 1 : 0;
      for (var i = 0; i < cl.aksharas.length; i++) {
        if (cl.row + dr * i == r && cl.col + dc * i == c) {
          return cl;
        }
      }
    }
    return null;
  }

  ({bool across, bool down}) _availableDirectionsAt(int r, int c) {
    final hasAcross = _clueContaining(r, c, 'across') != null ||
        _isPlayable(r, c + 1) ||
        _isPlayable(r, c - 1);
    final hasDown = _clueContaining(r, c, 'down') != null ||
        _isPlayable(r + 1, c) ||
        _isPlayable(r - 1, c);
    return (across: hasAcross, down: hasDown);
  }

  CrosswordClue? get _activeClue {
    if (_selectedCell == null) return null;
    final (r, c) = _selectedCell!;
    return _clueContaining(r, c, _direction) ??
        _clueContaining(r, c, _direction == 'across' ? 'down' : 'across');
  }

  Set<String> _activeWordCellKeys() {
    if (_selectedCell == null) return const {};
    final (r, c) = _selectedCell!;
    final clue = _clueContaining(r, c, _direction);
    if (clue != null) {
      return _cellsOfClue(clue).map((cell) => _cellKey(cell.$1, cell.$2)).toSet();
    }
    // Contiguous playable run along active direction
    final dr = _direction == 'across' ? 0 : 1;
    final dc = _direction == 'across' ? 1 : 0;
    final keys = <String>{_cellKey(r, c)};
    var nr = r - dr;
    var nc = c - dc;
    while (_isPlayable(nr, nc)) {
      keys.add(_cellKey(nr, nc));
      nr -= dr;
      nc -= dc;
    }
    nr = r + dr;
    nc = c + dc;
    while (_isPlayable(nr, nc)) {
      keys.add(_cellKey(nr, nc));
      nr += dr;
      nc += dc;
    }
    return keys;
  }

  void _selectInitialCell() {
    for (final cl in _puzzle.clues) {
      for (final cell in _cellsOfClue(cl)) {
        if (_isCellEmpty(cell.$1, cell.$2)) {
          _selectedCell = cell;
          _direction = cl.direction;
          return;
        }
      }
    }
    if (_puzzle.clues.isNotEmpty) {
      final first = _puzzle.clues.first;
      _selectedCell = (first.row, first.col);
      _direction = first.direction;
    }
  }

  List<int> _indicesForLevel(int level) {
    final indices = <int>[];
    for (var i = 0; i < widget.puzzles.length; i++) {
      if (widget.puzzles[i].level == level) indices.add(i);
    }
    return indices;
  }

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
      _selectedLevelFilter = widget.puzzles[idx].level;
      _userGrid.clear();
      _revealedHints.clear();
      _selectedCell = null;
      _direction = 'across';
      _checked = false;
      _completedAwarded = false;
      _selectInitialCell();
    });
    _saveResume();
  }

  void _selectLevelFilter(int level) {
    final indices = _indicesForLevel(level);
    if (indices.isEmpty) return;
    if (widget.puzzles[_selectedPuzzleIdx].level == level) {
      setState(() => _selectedLevelFilter = level);
    } else {
      _selectPuzzle(indices.first);
    }
  }

  void _onCellTap(int r, int c) {
    setState(() {
      final avail = _availableDirectionsAt(r, c);
      if (_selectedCell == (r, c)) {
        // Re-tapping an intersection cell flips direction (Across <-> Down)
        if (avail.across && avail.down) {
          _direction = _direction == 'across' ? 'down' : 'across';
        }
        return;
      }

      _selectedCell = (r, c);
      final currentValid =
          _direction == 'across' ? avail.across : avail.down;
      if (!currentValid) {
        if (avail.across) {
          _direction = 'across';
        } else if (avail.down) {
          _direction = 'down';
        }
      }
    });
  }

  void _toggleDirection() {
    setState(() {
      final targetDir = _direction == 'across' ? 'down' : 'across';
      if (_selectedCell != null) {
        final (r, c) = _selectedCell!;
        final avail = _availableDirectionsAt(r, c);
        final targetValidHere =
            targetDir == 'across' ? avail.across : avail.down;
        if (targetValidHere) {
          _direction = targetDir;
          return;
        }
        // If current cell only runs in one direction, look for an intersection
        // inside the active word first, or jump to an incomplete clue in targetDir.
        final currentClue = _clueContaining(r, c, _direction);
        if (currentClue != null) {
          for (final cell in _cellsOfClue(currentClue)) {
            if (_clueContaining(cell.$1, cell.$2, targetDir) != null) {
              _selectedCell = cell;
              _direction = targetDir;
              return;
            }
          }
        }
      }

      // Jump to the first incomplete clue in targetDir (or first clue in targetDir)
      CrosswordClue? fallbackClue;
      for (final cl in _puzzle.clues) {
        if (cl.direction != targetDir) continue;
        fallbackClue ??= cl;
        for (final cell in _cellsOfClue(cl)) {
          if (_isCellEmpty(cell.$1, cell.$2)) {
            _selectedCell = cell;
            _direction = targetDir;
            return;
          }
        }
      }
      if (fallbackClue != null) {
        _selectedCell = (fallbackClue.row, fallbackClue.col);
        _direction = targetDir;
      } else {
        _direction = targetDir;
      }
    });
  }

  void _selectClue(CrosswordClue cl) {
    setState(() {
      _direction = cl.direction;
      final cells = _cellsOfClue(cl);
      _selectedCell = cells.firstWhere(
        (cell) => _isCellEmpty(cell.$1, cell.$2),
        orElse: () => (cl.row, cl.col),
      );
    });
  }

  void _placeTile(String akshara) {
    if (_selectedCell == null) {
      _selectInitialCell();
    }
    if (_selectedCell == null) return;
    final (r, c) = _selectedCell!;
    setState(() {
      _userGrid[_cellKey(r, c)] = akshara;
      _checked = false;
      final next = _advanceAfterFill(r, c);
      if (next != null) {
        _selectedCell = next.$1;
        _direction = next.$2;
      }
    });
    _saveResume();
  }

  void _clearSelectedCell() {
    if (_selectedCell == null) return;
    final (r, c) = _selectedCell!;
    setState(() {
      _checked = false;
      if (!_isCellEmpty(r, c)) {
        _userGrid.remove(_cellKey(r, c));
        return;
      }
      // If current cell is already empty, step back one adjacent cell along _direction
      final dr = _direction == 'across' ? 0 : 1;
      final dc = _direction == 'across' ? 1 : 0;
      final prevR = r - dr;
      final prevC = c - dc;
      if (_isPlayable(prevR, prevC)) {
        _selectedCell = (prevR, prevC);
        _userGrid.remove(_cellKey(prevR, prevC));
      }
    });
    _saveResume();
  }

  /// Advances cursor to the next adjacent unfilled cell in the active word/direction.
  ///
  /// Priority:
  /// 1. Next empty cell forward along the active word (never skipping across gaps).
  /// 2. Any earlier empty cell in the same active word.
  /// 3. Adjacent empty cell in a crossing word at `(r, c)` or orthogonal neighbor
  ///    (auto-updating direction to match).
  /// 4. First empty cell of the next incomplete clue in the puzzle.
  ((int, int), String)? _advanceAfterFill(int r, int c) {
    final activeDir = _direction;
    final otherDir = activeDir == 'across' ? 'down' : 'across';

    // 1 & 2. Continue along the active clue/word first
    final activeClue = _clueContaining(r, c, activeDir);
    if (activeClue != null) {
      final cells = _cellsOfClue(activeClue);
      final idx = cells.indexOf((r, c));
      for (var i = idx + 1; i < cells.length; i++) {
        if (_isCellEmpty(cells[i].$1, cells[i].$2)) {
          return (cells[i], activeDir);
        }
      }
      for (var i = 0; i < idx; i++) {
        if (_isCellEmpty(cells[i].$1, cells[i].$2)) {
          return (cells[i], activeDir);
        }
      }
    } else {
      // Contiguous adjacent walk along active direction (stops at blocked cells)
      final dr = activeDir == 'across' ? 0 : 1;
      final dc = activeDir == 'across' ? 1 : 0;
      var nr = r + dr;
      var nc = c + dc;
      while (_isPlayable(nr, nc)) {
        if (_isCellEmpty(nr, nc)) return ((nr, nc), activeDir);
        nr += dr;
        nc += dc;
      }
    }

    // 3a. Active word is filled: check crossing clue right at (r, c)
    final crossingClue = _clueContaining(r, c, otherDir);
    if (crossingClue != null) {
      final cells = _cellsOfClue(crossingClue);
      final idx = cells.indexOf((r, c));
      for (var i = idx + 1; i < cells.length; i++) {
        if (_isCellEmpty(cells[i].$1, cells[i].$2)) {
          return (cells[i], otherDir);
        }
      }
      for (var i = 0; i < idx; i++) {
        if (_isCellEmpty(cells[i].$1, cells[i].$2)) {
          return (cells[i], otherDir);
        }
      }
    }

    // 3b. Check immediately adjacent orthogonal cells (preferring forward flow)
    final neighbors = activeDir == 'across'
        ? [(r, c + 1), (r + 1, c), (r - 1, c), (r, c - 1)]
        : [(r + 1, c), (r, c + 1), (r, c - 1), (r - 1, c)];
    for (final (nr, nc) in neighbors) {
      if (_isPlayable(nr, nc) && _isCellEmpty(nr, nc)) {
        final avail = _availableDirectionsAt(nr, nc);
        final nextDir = (activeDir == 'across' && avail.across) ||
                (activeDir == 'down' && avail.down)
            ? activeDir
            : (avail.across ? 'across' : 'down');
        return ((nr, nc), nextDir);
      }
    }

    // 4. Move to the first empty cell of the next incomplete clue
    for (final preferredDir in [activeDir, otherDir]) {
      for (final cl in _puzzle.clues) {
        if (cl.direction != preferredDir) continue;
        for (final cell in _cellsOfClue(cl)) {
          if (_isCellEmpty(cell.$1, cell.$2)) {
            return (cell, cl.direction);
          }
        }
      }
    }

    return null;
  }

  void _revealHintCell() {
    if (_selectedCell == null) {
      _selectInitialCell();
    }
    final target = _selectedCell;
    if (target == null) return;
    final (r, c) = target;
    final solution = _puzzle.grid[r][c];
    if (solution == null) return;
    setState(() {
      _userGrid[_cellKey(r, c)] = solution;
      final next = _advanceAfterFill(r, c);
      if (next != null) {
        _selectedCell = next.$1;
        _direction = next.$2;
      }
    });
    _saveResume();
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
    final levels = widget.puzzles.map((p) => p.level).toSet().toList()..sort();
    final levelIndices = _indicesForLevel(_selectedLevelFilter);
    final posInLevel = levelIndices.indexOf(_selectedPuzzleIdx);
    final activeWordCells = _activeWordCellKeys();
    final activeClue = _activeClue;
    final isIntersection = _selectedCell != null &&
        (() {
          final avail = _availableDirectionsAt(
            _selectedCell!.$1,
            _selectedCell!.$2,
          );
          return avail.across && avail.down;
        })();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Level Filter Tabs (Beginner L1 with many sets, plus L2–L5)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: levels.map((lvl) {
              final count = _indicesForLevel(lvl).length;
              final label = lvl == 1
                  ? 'Beginner · Sarala Padalu ($count)'
                  : 'Level $lvl ($count)';
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(label),
                  selected: _selectedLevelFilter == lvl,
                  onSelected: (_) => _selectLevelFilter(lvl),
                ),
              );
            }).toList(),
          ),
        ),

        // Set Selector Strip when the chosen level has multiple puzzles
        if (levelIndices.length > 1) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              IconButton(
                tooltip: 'Previous puzzle',
                onPressed: posInLevel > 0
                    ? () => _selectPuzzle(levelIndices[posInLevel - 1])
                    : null,
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: List.generate(levelIndices.length, (i) {
                      final idx = levelIndices[i];
                      final p = widget.puzzles[idx];
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: FilterChip(
                          label: Text(p.gradeRange),
                          selected: _selectedPuzzleIdx == idx,
                          onSelected: (_) => _selectPuzzle(idx),
                        ),
                      );
                    }),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Next puzzle',
                onPressed: posInLevel >= 0 && posInLevel < levelIndices.length - 1
                    ? () => _selectPuzzle(levelIndices[posInLevel + 1])
                    : null,
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
        ],

        const SizedBox(height: 10),
        Text(
          _puzzle.titleTe,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: AppTheme.deepIndigo,
              ),
        ),
        Text(
          '${_puzzle.titleEn} • ${_puzzle.rows}×${_puzzle.cols} Akshara Grid • ${_puzzle.clues.length} words',
          style: TextStyle(color: Colors.grey.shade700),
        ),
        const SizedBox(height: 14),

        // Akshara Grid with Active Word & Direction Highlighting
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
                    final cKey = _cellKey(r, c);
                    final val = _userGrid[cKey] ?? '';
                    final isSelected = _selectedCell == (r, c);
                    final isInActiveWord = activeWordCells.contains(cKey);
                    final numLabel = clueNums[cKey];
                    Color bg = Colors.white;
                    if (_checked && val.isNotEmpty) {
                      bg = val == sol
                          ? AppTheme.leafGreen.withValues(alpha: 0.22)
                          : Colors.red.withValues(alpha: 0.18);
                    } else if (isSelected) {
                      bg = AppTheme.turmeric.withValues(alpha: 0.34);
                    } else if (isInActiveWord) {
                      bg = (_direction == 'across'
                              ? AppTheme.terracotta
                              : AppTheme.deepIndigo)
                          .withValues(alpha: 0.10);
                    }

                    return GestureDetector(
                      key: Key('cw_cell_${r}_$c'),
                      onTap: () => _onCellTap(r, c),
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
                                : isInActiveWord
                                    ? (_direction == 'across'
                                            ? AppTheme.terracotta
                                            : AppTheme.deepIndigo)
                                        .withValues(alpha: 0.65)
                                    : AppTheme.deepIndigo
                                        .withValues(alpha: 0.32),
                            width: isSelected
                                ? 2.4
                                : (isInActiveWord ? 1.5 : 1.1),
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
                            if (isSelected)
                              Positioned(
                                bottom: 1,
                                right: 3,
                                child: Text(
                                  _direction == 'across' ? '→' : '↓',
                                  key: const Key('cw_cell_dir_arrow'),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w900,
                                    color: AppTheme.terracotta,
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

        // Active Clue + Direction Switcher Banner
        Card(
          color: (_direction == 'across'
                  ? AppTheme.terracotta
                  : AppTheme.deepIndigo)
              .withValues(alpha: 0.08),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: (_direction == 'across'
                      ? AppTheme.terracotta
                      : AppTheme.deepIndigo)
                  .withValues(alpha: 0.3),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _direction == 'across'
                            ? AppTheme.terracotta
                            : AppTheme.deepIndigo,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _direction == 'across'
                            ? 'Filling: → Across (అడ్డం)'
                            : 'Filling: ↓ Down (నిలువు)',
                        key: const Key('cw_direction_indicator'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const Spacer(),
                    FilledButton.tonalIcon(
                      key: const Key('crossword_direction_toggle'),
                      style: FilledButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                      ),
                      onPressed: _toggleDirection,
                      icon: Icon(
                        _direction == 'across'
                            ? Icons.arrow_downward
                            : Icons.arrow_forward,
                        size: 16,
                      ),
                      label: Text(
                        _direction == 'across'
                            ? 'Switch to ↓ Down'
                            : 'Switch to → Across',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
                if (activeClue != null) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${activeClue.number}${activeClue.direction == 'across' ? '→' : '↓'}  '
                          '${activeClue.pictureEmoji} ${activeClue.clueEn} · ${activeClue.clueTe} '
                          '(${activeClue.aksharas.length} Aksharas)',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.deepIndigo,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Listen to active word',
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.volume_up_outlined, size: 18),
                        onPressed: () => speech.speak(activeClue.word),
                      ),
                    ],
                  ),
                ],
                if (isIntersection)
                  Text(
                    'Tip: Tap the highlighted square again (or press Switch) to change between Across → and Down ↓.',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey.shade700,
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),

        // Controls
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              key: const Key('crossword_clear_cell_btn'),
              onPressed: _clearSelectedCell,
              icon: const Icon(Icons.backspace_outlined, size: 18),
              label: const Text('Clear Cell'),
            ),
            OutlinedButton.icon(
              onPressed: _revealHintCell,
              icon: const Icon(Icons.lightbulb_outline, size: 18),
              label: const Text('Hint 1 Akshara'),
            ),
            OutlinedButton.icon(
              onPressed: () => setState(() {
                _userGrid.clear();
                _revealedHints.clear();
                _checked = false;
                _selectInitialCell();
              }),
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Reset'),
            ),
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
                Text(
                  'Akshara Tile Bank (Next entry advances ${_direction == 'across' ? '→ Across' : '↓ Down'}):',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _puzzle.tileBank
                      .map(
                        (ak) => ActionChip(
                          key: Key('cw_tile_$ak'),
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

        // Across & Down Clues (letter hints hidden until explicitly asked)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Clues (ఆధారాలు)',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.deepIndigo,
                  ),
            ),
            Text(
              'Letter hints hidden until tapped',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ..._puzzle.clues.map((cl) {
          final key = _clueKey(cl);
          final hintVisible = _revealedHints.contains(key);
          final isActiveClueCard = activeClue != null &&
              activeClue.direction == cl.direction &&
              activeClue.number == cl.number;
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(
                color: isActiveClueCard
                    ? (cl.direction == 'across'
                        ? AppTheme.terracotta
                        : AppTheme.deepIndigo)
                    : Colors.transparent,
                width: isActiveClueCard ? 1.8 : 0,
              ),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _selectClue(cl),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: cl.direction == 'across'
                              ? AppTheme.terracotta
                              : AppTheme.deepIndigo,
                          foregroundColor: Colors.white,
                          child: Text(
                            '${cl.number}${cl.direction == 'across' ? '→' : '↓'}',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${cl.pictureEmoji}  ${cl.clueEn}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${cl.clueTe}  •  ${cl.aksharas.length} Aksharas',
                                style: TextStyle(
                                  color: Colors.grey.shade700,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        TextButton.icon(
                          key: Key('clue_hint_btn_$key'),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            visualDensity: VisualDensity.compact,
                          ),
                          onPressed: () {
                            setState(() {
                              if (hintVisible) {
                                _revealedHints.remove(key);
                              } else {
                                _revealedHints.add(key);
                              }
                            });
                          },
                          icon: Icon(
                            hintVisible
                                ? Icons.visibility_off_outlined
                                : Icons.lightbulb_outline,
                            size: 16,
                          ),
                          label: Text(hintVisible ? 'Hide' : 'Hint'),
                        ),
                        IconButton(
                          tooltip: 'Listen to word (audio hint)',
                          icon: const Icon(Icons.volume_up_outlined),
                          onPressed: () => speech.speak(cl.word),
                        ),
                      ],
                    ),
                    if (hintVisible) ...[
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.turmeric.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppTheme.turmeric.withValues(alpha: 0.6),
                          ),
                        ),
                        child: Text(
                          '💡 Hint: ${cl.hint}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.deepIndigo,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}
