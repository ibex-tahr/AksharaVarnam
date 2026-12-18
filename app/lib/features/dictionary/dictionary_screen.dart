import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data/curriculum_models.dart';
import '../../core/data/curriculum_repository.dart';
import '../../core/fsrs/fsrs_engine.dart';
import '../../core/theme/app_theme.dart';
import 'telugu_read_aloud_widget.dart';

/// English-to-Telugu Dictionary (17,094 entries from uploaded EPUB) +
/// Random 4-Option English-to-Telugu Matching Quiz with Letter-by-Letter
/// Read-Aloud Highlighting.
class DictionaryScreen extends ConsumerStatefulWidget {
  const DictionaryScreen({super.key, this.initialTab = 0});

  final int initialTab; // 0: Dictionary Lookup, 1: Random 4-Option Quiz

  @override
  ConsumerState<DictionaryScreen> createState() => _DictionaryScreenState();
}

class _DictionaryScreenState extends ConsumerState<DictionaryScreen> {
  late int _tab = widget.initialTab;
  final _searchCtrl = TextEditingController();
  String _query = '';
  String? _letterFilter;
  DictionaryEntry? _selectedEntry;

  // Random 4-Option Quiz state
  final _rng = Random();
  bool _everydayOnly = true;
  DictionaryEntry? _quizTarget;
  List<DictionaryEntry> _quizOptions = const [];
  String? _pickedTelugu;
  int _quizScore = 0;
  int _quizTotal = 0;
  int _quizStreak = 0;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<DictionaryEntry> _quizPool(List<DictionaryEntry> all) {
    final ready = all.where((e) => e.quizReady).toList();
    if (!_everydayOnly) return ready;
    // Everyday pool: short common English words (<= 7 chars) with crisp 2-4 Akshara Telugu
    final easy = ready
        .where((e) => e.en.length <= 7 && e.te.length <= 12)
        .toList();
    return easy.length >= 20 ? easy : ready;
  }

  void _generateQuizQuestion(List<DictionaryEntry> all) {
    final pool = _quizPool(all);
    if (pool.length < 4) return;
    final target = pool[_rng.nextInt(pool.length)];
    final distractors = <DictionaryEntry>[];
    final seenTe = <String>{target.te};
    var attempts = 0;
    while (distractors.length < 3 && attempts < 100) {
      attempts++;
      final cand = pool[_rng.nextInt(pool.length)];
      if (!seenTe.contains(cand.te) && cand.en != target.en) {
        seenTe.add(cand.te);
        distractors.add(cand);
      }
    }
    final options = [target, ...distractors]..shuffle(_rng);
    setState(() {
      _quizTarget = target;
      _quizOptions = options;
      _pickedTelugu = null;
    });
  }

  void _answerQuiz(DictionaryEntry option) {
    if (_pickedTelugu != null || _quizTarget == null) return;
    final isCorrect = option.te == _quizTarget!.te;
    setState(() {
      _pickedTelugu = option.te;
      _quizTotal++;
      if (isCorrect) {
        _quizScore++;
        _quizStreak++;
      } else {
        _quizStreak = 0;
      }
    });
    ref.read(progressProvider.notifier).recordReview(
          'dict_${_quizTarget!.en}',
          'word',
          isCorrect ? FsrsRating.good : FsrsRating.again,
        );
  }

  @override
  Widget build(BuildContext context) {
    final dictAsync = ref.watch(dictionaryProvider);

    return dictAsync.when(
      loading: () => const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text('Loading English → Telugu Dictionary (17,000+ words)…'),
          ],
        ),
      ),
      error: (err, _) => Center(child: Text('Dictionary load error: $err')),
      data: (entries) {
        if (_quizTarget == null && entries.length >= 4) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && _quizTarget == null) {
              _generateQuizQuestion(entries);
            }
          });
        }

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
              child: SegmentedButton<int>(
                segments: [
                  ButtonSegment(
                    value: 0,
                    label: Text('📖 Dictionary (${entries.length})'),
                  ),
                  const ButtonSegment(
                    value: 1,
                    label: Text('🎯 Random 4-Option Quiz'),
                  ),
                ],
                selected: {_tab},
                onSelectionChanged: (s) {
                  setState(() => _tab = s.first);
                  if (s.first == 1 && _quizTarget == null) {
                    _generateQuizQuestion(entries);
                  }
                },
              ),
            ),
            Expanded(
              child: _tab == 0
                  ? _buildDictionaryBrowser(context, entries)
                  : _buildRandomQuiz(context, entries),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDictionaryBrowser(
    BuildContext context,
    List<DictionaryEntry> entries,
  ) {
    final q = _query.trim().toLowerCase();
    final filtered = entries.where((e) {
      if (_letterFilter != null && !e.en.startsWith(_letterFilter!)) {
        return false;
      }
      if (q.isEmpty) return true;
      return e.en.contains(q) || e.te.contains(q) || e.meanings.contains(q);
    }).take(120).toList();

    final featured = _selectedEntry ?? (filtered.isNotEmpty ? filtered.first : null);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: TextField(
            controller: _searchCtrl,
            onChanged: (v) => setState(() {
              _query = v;
              _selectedEntry = null;
            }),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _query.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() {
                          _query = '';
                          _selectedEntry = null;
                        });
                      },
                    )
                  : null,
              hintText: 'Search English or Telugu word (e.g. water, brick, book)…',
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ),
        // A-Z Quick Filter Bar
        SizedBox(
          height: 38,
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            scrollDirection: Axis.horizontal,
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: const Text('All'),
                  selected: _letterFilter == null,
                  onSelected: (_) => setState(() => _letterFilter = null),
                  visualDensity: VisualDensity.compact,
                ),
              ),
              for (var code = 97; code <= 122; code++)
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: ChoiceChip(
                    label: Text(String.fromCharCode(code).toUpperCase()),
                    selected: _letterFilter == String.fromCharCode(code),
                    onSelected: (_) => setState(
                        () => _letterFilter = String.fromCharCode(code)),
                    visualDensity: VisualDensity.compact,
                  ),
                ),
            ],
          ),
        ),
        // Interactive Read-Aloud Spotlight Card for selected word
        if (featured != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
            child: Card(
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            featured.en,
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.terracotta,
                                ),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () {
                            ref.read(progressProvider.notifier).recordReview(
                                  'dict_${featured.en}',
                                  'word',
                                  FsrsRating.good,
                                );
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                  content: Text(
                                      'Saved "${featured.en} → ${featured.te}" to FSRS!')),
                            );
                          },
                          icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                          label: const Text('Save'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    TeluguReadAloudHighlighter(
                      teluguWord: featured.te,
                      fontSize: 30,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      featured.meanings,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade700,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        // Results list
        Expanded(
          child: filtered.isEmpty
              ? const Center(child: Text('No matching words found.'))
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  itemCount: filtered.length,
                  itemBuilder: (ctx, i) {
                    final item = filtered[i];
                    final selected = featured?.en == item.en;
                    return Card(
                      color: selected
                          ? AppTheme.turmeric.withValues(alpha: 0.14)
                          : Colors.white,
                      margin: const EdgeInsets.only(bottom: 6),
                      child: ListTile(
                        dense: true,
                        title: Text(
                          item.en,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          item.meanings,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: Text(
                          item.te,
                          style: AppTheme.teluguBody(context, size: 18),
                        ),
                        onTap: () {
                          setState(() => _selectedEntry = item);
                        },
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildRandomQuiz(
    BuildContext context,
    List<DictionaryEntry> entries,
  ) {
    final target = _quizTarget;
    if (target == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Score & Pool Filter Row
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Wrap(
              spacing: 6,
              children: [
                ChoiceChip(
                  label: const Text('Everyday Words'),
                  selected: _everydayOnly,
                  onSelected: (_) {
                    setState(() => _everydayOnly = true);
                    _generateQuizQuestion(entries);
                  },
                ),
                ChoiceChip(
                  label: const Text('Full Dictionary (9,400+)'),
                  selected: !_everydayOnly,
                  onSelected: (_) {
                    setState(() => _everydayOnly = false);
                    _generateQuizQuestion(entries);
                  },
                ),
              ],
            ),
            Chip(
              avatar: const Text('🎯'),
              label: Text('$_quizScore/$_quizTotal • 🔥 $_quizStreak'),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // English Prompt Card
        Card(
          color: AppTheme.deepIndigo,
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              children: [
                const Text(
                  'Match the English word to Telugu:',
                  style: TextStyle(color: Colors.white70, fontSize: 14),
                ),
                const SizedBox(height: 8),
                Text(
                  target.en,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // 4 Telugu Word Options (each with tap-to-read + letter highlighting!)
        ..._quizOptions.map((opt) {
          final isPicked = _pickedTelugu == opt.te;
          final isRight = opt.te == target.te;
          Color cardColor = Colors.white;
          if (_pickedTelugu != null) {
            if (isRight) {
              cardColor = AppTheme.leafGreen.withValues(alpha: 0.16);
            } else if (isPicked) {
              cardColor = Colors.red.withValues(alpha: 0.14);
            }
          }

          return Card(
            color: cardColor,
            margin: const EdgeInsets.only(bottom: 10),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => _answerQuiz(opt),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: TeluguReadAloudHighlighter(
                        teluguWord: opt.te,
                        fontSize: 22,
                        compact: true,
                      ),
                    ),
                    if (_pickedTelugu != null && isRight)
                      const Icon(Icons.check_circle,
                          color: AppTheme.leafGreen, size: 28),
                    if (_pickedTelugu != null && isPicked && !isRight)
                      const Icon(Icons.cancel, color: Colors.red, size: 28),
                  ],
                ),
              ),
            ),
          );
        }),

        // Answer Reveal with Full Letter-by-Letter Reader & Next Question
        if (_pickedTelugu != null) ...[
          const SizedBox(height: 8),
          Card(
            color: AppTheme.warmIvory,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text(
                    _pickedTelugu == target.te
                        ? 'శభాష్! Correct (+10 XP)'
                        : 'Correct Telugu for "${target.en}":',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 10),
                  TeluguReadAloudHighlighter(
                    teluguWord: target.te,
                    fontSize: 32,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Meanings: ${target.meanings}',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey.shade700),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: () => _generateQuizQuestion(entries),
                    icon: const Icon(Icons.shuffle),
                    label: const Text('Next Random Word'),
                  ),
                ],
              ),
            ),
          ),
        ] else ...[
          const SizedBox(height: 6),
          Center(
            child: TextButton.icon(
              onPressed: () => _generateQuizQuestion(entries),
              icon: const Icon(Icons.skip_next),
              label: const Text('Skip / New Random Word'),
            ),
          ),
        ],
      ],
    );
  }
}
