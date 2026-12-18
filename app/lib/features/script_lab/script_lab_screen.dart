import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/data/curriculum_models.dart';
import '../../core/data/curriculum_repository.dart';
import '../../core/fsrs/fsrs_engine.dart';
import '../../core/theme/app_theme.dart';
import '../handwriting/handwriting_pad.dart';
import '../handwriting/word_scribe_pad_screen.dart';

/// Interactive Script Lab: Varnamala Explorer, Word Scribe Pad, Gunintalu
/// Matrix, AP SCERT Padabandham Box Combinatorics, and 4-Line Handwriting Canvas.
class ScriptLabScreen extends ConsumerStatefulWidget {
  const ScriptLabScreen({super.key, required this.bundle});

  final CurriculumBundle bundle;

  @override
  ConsumerState<ScriptLabScreen> createState() => _ScriptLabScreenState();
}

class _ScriptLabScreenState extends ConsumerState<ScriptLabScreen> {
  int _mode = 0; // 0: Varnamala + Write, 3: Word Scribe Pad, 1: Gunintalu, 2: Padabandham
  String _selectedGlyph = 'ప';
  String _selectedTranslit = 'pa';
  int _selectedConsonantIdx = 0;
  int _selectedPadabandhamIdx = 0;
  final List<int> _tappedBoxIndices = [];
  bool _isDrawingCanvas = false;

  @override
  Widget build(BuildContext context) {
    final progress = ref.watch(progressProvider);
    final speech = ref.read(speechServiceProvider);
    final varna = widget.bundle.varnamala;

    return ListView(
      physics: _isDrawingCanvas
          ? const NeverScrollableScrollPhysics()
          : const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SegmentedButton<int>(
            segments: const [
              ButtonSegment(
                  value: 0, label: Text('వర్ణమాల'), icon: Icon(Icons.abc)),
              ButtonSegment(
                  value: 3,
                  label: Text('పద లేఖనం (Words)'),
                  icon: Icon(Icons.edit_note)),
              ButtonSegment(
                  value: 1,
                  label: Text('గుణింతాలు'),
                  icon: Icon(Icons.grid_view)),
              ButtonSegment(
                  value: 2,
                  label: Text('పదబంధం'),
                  icon: Icon(Icons.view_module)),
            ],
            selected: {_mode},
            onSelectionChanged: (s) => setState(() => _mode = s.first),
          ),
        ),
        const SizedBox(height: 16),
        if (_mode == 3) ...[
          WordScribePadView(
            cards: widget.bundle.pictureWords,
            embedded: true,
            onDrawingChanged: (drawing) =>
                setState(() => _isDrawingCanvas = drawing),
          ),
        ] else if (_mode == 0) ...[
          // Achulu
          Text(
            'అచ్చులు (Vowels) — Tap to Listen & Practice Writing',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppTheme.deepIndigo,
                ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: varna.achulu.map((a) {
              final selected = _selectedGlyph == a.char;
              return InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () {
                  setState(() {
                    _selectedGlyph = a.char;
                    _selectedTranslit = '${a.translit} (${a.ipa})';
                  });
                  speech.speak(a.char, slow: true);
                },
                child: Container(
                  width: 66,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: selected ? AppTheme.terracotta : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppTheme.deepIndigo.withValues(alpha: 0.15),
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        a.char,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: selected ? Colors.white : AppTheme.deepIndigo,
                        ),
                      ),
                      if (progress.showTransliteration)
                        Text(
                          a.translit,
                          style: TextStyle(
                            fontSize: 12,
                            color: selected ? Colors.white70 : Colors.black54,
                          ),
                        ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          Text(
            'హల్లులు (Consonants — Tap to Speak & Trace)',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppTheme.deepIndigo,
                ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: varna.hallulu.take(25).map((h) {
              final selected = _selectedGlyph == h.char;
              return InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () {
                  setState(() {
                    _selectedGlyph = h.char;
                    _selectedTranslit =
                        '${h.translit} · ${h.retroflex ? "Retroflex" : h.aspirated ? "Aspirated" : "Plain"}';
                  });
                  speech.speak(h.char, slow: true);
                },
                child: Container(
                  width: 62,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: selected ? AppTheme.deepIndigo : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppTheme.deepIndigo.withValues(alpha: 0.15),
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        h.char,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: selected ? Colors.white : AppTheme.deepIndigo,
                        ),
                      ),
                      if (progress.showTransliteration)
                        Text(
                          h.translit,
                          style: TextStyle(
                            fontSize: 11,
                            color: selected ? Colors.white70 : Colors.black54,
                          ),
                        ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          TeluguHandwritingPad(
            targetGlyph: _selectedGlyph,
            transliteration: _selectedTranslit,
            onDrawingChanged: (drawing) =>
                setState(() => _isDrawingCanvas = drawing),
            onScored: (score) {
              ref.read(progressProvider.notifier).recordReview(
                    'glyph_$_selectedGlyph',
                    'glyph',
                    score >= 80 ? FsrsRating.good : FsrsRating.hard,
                  );
            },
          ),
        ] else if (_mode == 1) ...[
          // Gunintalu Matrix
          Text(
            'గుణింతాల పట్టిక (Interactive Gunintalu Matrix)',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppTheme.deepIndigo,
                ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 46,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: varna.hallulu.length,
              separatorBuilder: (_, _) => const SizedBox(width: 6),
              itemBuilder: (_, idx) {
                final h = varna.hallulu[idx];
                return ChoiceChip(
                  label: Text('${h.char} (${h.translit})'),
                  selected: _selectedConsonantIdx == idx,
                  onSelected: (_) => setState(() => _selectedConsonantIdx = idx),
                );
              },
            ),
          ),
          const SizedBox(height: 14),
          Builder(builder: (context) {
            final consonant = varna.hallulu[_selectedConsonantIdx];
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${consonant.char} — ${consonant.varga} • Dvitva Ottu: ${consonant.dvitvaExample} (Tier ${consonant.ottuTier})',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 10),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    childAspectRatio: 1.3,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                  ),
                  itemCount: consonant.gunintam.length,
                  itemBuilder: (_, idx) {
                    final g = consonant.gunintam[idx];
                    return Card(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () {
                          speech.speak(g.form, slow: true);
                          setState(() {
                            _selectedGlyph = g.form;
                            _selectedTranslit = '${g.translit} (${g.signNameTe})';
                          });
                        },
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              g.form,
                              style: AppTheme.teluguDisplay(context, size: 28),
                            ),
                            Text(
                              g.signNameTe,
                              style: const TextStyle(fontSize: 11),
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (progress.showTransliteration)
                              Text(
                                g.translit,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            );
          }),
        ] else ...[
          // AP SCERT Padabandham Box Combinatorics
          Text(
            'AP SCERT గళ్ళలో అక్షరాలు — Padabandham Word Builder',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppTheme.deepIndigo,
                ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: List.generate(varna.padabandhamLessons.length, (i) {
              final pb = varna.padabandhamLessons[i];
              return ChoiceChip(
                label: Text('Ch.${pb.chapter}: ${pb.lessonTe}'),
                selected: _selectedPadabandhamIdx == i,
                onSelected: (_) => setState(() {
                  _selectedPadabandhamIdx = i;
                  _tappedBoxIndices.clear();
                }),
              );
            }),
          ),
          const SizedBox(height: 14),
          Builder(builder: (context) {
            final pb = varna.padabandhamLessons[_selectedPadabandhamIdx];
            final builtWord =
                _tappedBoxIndices.map((idx) => pb.boxes[idx]).join();
            final matchedCombo = pb.combos.where((c) => c.word == builtWord);

            return Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Tap numbered boxes in sequence to combine letters into Telugu words:',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: List.generate(pb.boxes.length, (i) {
                        return ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 18, vertical: 14),
                          ),
                          onPressed: () {
                            speech.speak(pb.boxes[i], slow: true);
                            setState(() => _tappedBoxIndices.add(i));
                          },
                          child: Column(
                            children: [
                              Text('${i + 1}',
                                  style: const TextStyle(fontSize: 11)),
                              Text(
                                pb.boxes[i],
                                style: const TextStyle(
                                    fontSize: 24, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppTheme.warmIvory,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              builtWord.isEmpty
                                  ? 'Tap boxes above...'
                                  : builtWord,
                              style: AppTheme.teluguDisplay(context, size: 32),
                            ),
                          ),
                          if (builtWord.isNotEmpty)
                            IconButton(
                              icon: const Icon(Icons.volume_up),
                              onPressed: () => speech.speak(builtWord),
                            ),
                          if (builtWord.isNotEmpty)
                            IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () =>
                                  setState(() => _tappedBoxIndices.clear()),
                            ),
                        ],
                      ),
                    ),
                    if (matchedCombo.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Chip(
                        backgroundColor:
                            AppTheme.leafGreen.withValues(alpha: 0.15),
                        avatar: const Icon(Icons.check_circle,
                            color: AppTheme.leafGreen),
                        label: Text(
                          'Word Found! ${matchedCombo.first.word} (${matchedCombo.first.translit}) = ${matchedCombo.first.meaning}',
                        ),
                      ),
                    ],
                    const Divider(height: 24),
                    const Text(
                      'Target Textbook Combinations:',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    ...pb.combos.map(
                      (c) => ListTile(
                        dense: true,
                        leading: CircleAvatar(
                          radius: 14,
                          child: Text(c.indices.join('+'),
                              style: const TextStyle(fontSize: 10)),
                        ),
                        title: Text('${c.word}  (${c.translit})'),
                        subtitle: Text(c.meaning),
                        trailing: IconButton(
                          icon: const Icon(Icons.volume_up_outlined),
                          onPressed: () => speech.speak(c.word),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ],
    );
  }
}
