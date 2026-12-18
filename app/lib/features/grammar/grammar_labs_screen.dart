import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data/curriculum_models.dart';
import '../../core/data/curriculum_repository.dart';
import '../../core/theme/app_theme.dart';

/// Grade 3–10 Telugu Grammar Labs (`భాషాంశాలు`):
/// 1. Sentence Train (`వాక్య రైలు` — SOV & Vibhakti)
/// 2. Sandhi Ninja (`సంధి నింజా` — Compound Slicing)
/// 3. Verb Conjugations (`క్రియలు & కాలాలు` — Spoken vs Formal)
/// 4. Chandassu & Alankaram (`ఛందస్సు & అలంకారాలు` — Grades 9–10)
class GrammarLabsScreen extends ConsumerStatefulWidget {
  const GrammarLabsScreen({super.key, required this.labs});

  final GrammarLabsData labs;

  @override
  ConsumerState<GrammarLabsScreen> createState() => _GrammarLabsScreenState();
}

class _GrammarLabsScreenState extends ConsumerState<GrammarLabsScreen> {
  int _labTab = 0;

  // Sentence Train state
  int _stIdx = 0;
  final List<String> _builtTokens = [];

  // Sandhi Ninja state
  int _snIdx = 0;
  bool _sliced = false;
  String? _pickedRule;

  // Verb Lab state
  int _verbIdx = 0;
  bool _showFormal = false;

  // Chandassu / Alankaram state
  int _chIdx = 0;
  String? _pickedAlankaram;

  @override
  Widget build(BuildContext context) {
    final speech = ref.read(speechServiceProvider);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 0, label: Text('🚂 Sentence Train')),
              ButtonSegment(value: 1, label: Text('🥷 Sandhi Ninja')),
              ButtonSegment(value: 2, label: Text('⏱️ Verbs & Tenses')),
              ButtonSegment(value: 3, label: Text('🥁 Chandassu/Alankaram')),
            ],
            selected: {_labTab},
            onSelectionChanged: (s) => setState(() => _labTab = s.first),
          ),
        ),
        const SizedBox(height: 16),
        if (_labTab == 0) _buildSentenceTrain(context, speech),
        if (_labTab == 1) _buildSandhiNinja(context, speech),
        if (_labTab == 2) _buildVerbLab(context, speech),
        if (_labTab == 3) _buildChandassuAlankaram(context, speech),
      ],
    );
  }

  Widget _buildSentenceTrain(BuildContext context, dynamic speech) {
    final item = widget.labs.sentenceTrain[_stIdx % widget.labs.sentenceTrain.length];
    final scrambled = [...item.tokensCorrect]
      ..sort((a, b) => a.hashCode.compareTo(b.hashCode));
    final remaining = [...scrambled];
    for (final used in _builtTokens) {
      remaining.remove(used);
    }
    final isComplete = _builtTokens.length == item.tokensCorrect.length;
    final isCorrect =
        isComplete && _builtTokens.join(' ') == item.tokensCorrect.join(' ');

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Chip(label: Text('Grade ${item.grade} · ${item.nodeId}')),
                const Spacer(),
                Text('${_stIdx + 1} / ${widget.labs.sentenceTrain.length}'),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'Build the Telugu SOV sentence:',
              style: TextStyle(color: Colors.grey.shade700),
            ),
            Text(
              '"${item.english}"',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.deepIndigo,
                  ),
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.warmIvory,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isComplete
                      ? (isCorrect ? AppTheme.leafGreen : Colors.red)
                      : AppTheme.deepIndigo.withValues(alpha: 0.2),
                  width: 1.5,
                ),
              ),
              child: _builtTokens.isEmpty
                  ? const Text('🚂 Tap train cars below in Subject → Object → Verb order...')
                  : Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _builtTokens
                          .map((t) => InputChip(
                                label: Text(t,
                                    style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold)),
                                onDeleted: () =>
                                    setState(() => _builtTokens.remove(t)),
                              ))
                          .toList(),
                    ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: remaining
                  .map(
                    (t) => ActionChip(
                      avatar: const Text('🚃'),
                      label: Text(t,
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w600)),
                      onPressed: () {
                        speech.speak(t);
                        setState(() => _builtTokens.add(t));
                        if (_builtTokens.join(' ') ==
                            item.tokensCorrect.join(' ')) {
                          ref.read(progressProvider.notifier).addXp(15);
                        }
                      },
                    ),
                  )
                  .toList(),
            ),
            if (isComplete) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: (isCorrect ? AppTheme.leafGreen : Colors.red)
                      .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isCorrect
                          ? 'శభాష్! Correct SOV order (+15 XP)'
                          : 'Try again! Expected: ${item.tokensCorrect.join(" ")}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(item.vibhaktiNote),
                    const SizedBox(height: 4),
                    Text('Spoken (వ్యావహారికం): ${item.spoken}'),
                    Text('Formal (గ్రాంథికం): ${item.formal}'),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: () => speech.speak(item.spoken),
                  icon: const Icon(Icons.volume_up),
                  label: const Text('Hear Sentence'),
                ),
                const Spacer(),
                FilledButton.icon(
                  onPressed: () => setState(() {
                    _stIdx = (_stIdx + 1) % widget.labs.sentenceTrain.length;
                    _builtTokens.clear();
                  }),
                  icon: const Icon(Icons.arrow_forward),
                  label: const Text('Next Train'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSandhiNinja(BuildContext context, dynamic speech) {
    final item = widget.labs.sandhiNinja[_snIdx % widget.labs.sandhiNinja.length];
    final ruleOptions = [item.ruleTe, ...item.distractorRules]..sort();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Chip(label: Text('Grade ${item.grade} · ${item.nodeId}')),
                const Spacer(),
                Text('${_snIdx + 1} / ${widget.labs.sandhiNinja.length}'),
              ],
            ),
            const SizedBox(height: 12),
            Center(
              child: Text(
                item.compound,
                style: AppTheme.teluguDisplay(context, size: 38),
              ),
            ),
            const SizedBox(height: 10),
            Center(
              child: FilledButton.tonalIcon(
                onPressed: () {
                  speech.speak(item.compound);
                  setState(() => _sliced = true);
                },
                icon: const Icon(Icons.content_cut),
                label: Text(_sliced
                    ? '${item.part1}  +  ${item.part2}'
                    : '🥷 Slice Compound Word'),
              ),
            ),
            if (_sliced) ...[
              const SizedBox(height: 14),
              const Text('Which Sandhi rule connects these two words?',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ruleOptions.map((r) {
                  final picked = _pickedRule == r;
                  final right = r == item.ruleTe;
                  return ChoiceChip(
                    label: Text(r),
                    selected: picked,
                    selectedColor: right
                        ? AppTheme.leafGreen.withValues(alpha: 0.25)
                        : Colors.red.withValues(alpha: 0.2),
                    onSelected: (_) {
                      setState(() => _pickedRule = r);
                      if (right) {
                        ref.read(progressProvider.notifier).addXp(15);
                      }
                    },
                  );
                }).toList(),
              ),
              if (_pickedRule != null) ...[
                const SizedBox(height: 10),
                Text(
                  _pickedRule == item.ruleTe
                      ? '✓ Correct! ${item.ruleEn}'
                      : 'Rule: ${item.ruleTe} — ${item.ruleEn}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ],
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: () => setState(() {
                _snIdx = (_snIdx + 1) % widget.labs.sandhiNinja.length;
                _sliced = false;
                _pickedRule = null;
              }),
              icon: const Icon(Icons.arrow_forward),
              label: const Text('Next Sandhi'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVerbLab(BuildContext context, dynamic speech) {
    final group = widget.labs.verbConjugations[_verbIdx];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ...List.generate(widget.labs.verbConjugations.length, (i) {
              final g = widget.labs.verbConjugations[i];
              return ChoiceChip(
                label: Text('${g.verbRoot} (${g.meaning})'),
                selected: _verbIdx == i,
                onSelected: (_) => setState(() => _verbIdx = i),
              );
            }),
            FilterChip(
              label: Text(_showFormal ? 'Formal (గ్రాంథికం)' : 'Spoken (వ్యావహారికం)'),
              selected: _showFormal,
              onSelected: (v) => setState(() => _showFormal = v),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...group.forms.map(
          (row) => Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(row.pronoun,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppTheme.deepIndigo)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      ActionChip(
                        label: Text('Past: ${row.past}'),
                        onPressed: () => speech.speak(row.past),
                      ),
                      ActionChip(
                        label: Text(
                            'Present: ${_showFormal ? row.formalPresent : row.present}'),
                        onPressed: () => speech.speak(
                            _showFormal ? row.formalPresent : row.present),
                      ),
                      ActionChip(
                        label: Text('Future: ${row.future}'),
                        onPressed: () => speech.speak(row.future),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildChandassuAlankaram(BuildContext context, dynamic speech) {
    final items = widget.labs.chandassuAndAlankaram;
    final item = items[_chIdx % items.length];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Chip(
                  label: Text(
                    'Grade ${item.grade} · ${item.type == "chandassu" ? "ఛందస్సు (Meter)" : "అలంకారం (Figure of Speech)"}',
                  ),
                ),
                const Spacer(),
                Text('${_chIdx + 1} / ${items.length}'),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              item.sampleTe,
              style: AppTheme.teluguDisplay(context, size: 26),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            if (item.type == 'chandassu') ...[
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: List.generate(item.syllables.length, (i) {
                  final mark = i < item.marks.length ? item.marks[i] : '';
                  return Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppTheme.warmIvory,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: AppTheme.terracotta.withValues(alpha: 0.4)),
                    ),
                    child: Column(
                      children: [
                        Text(mark,
                            style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: AppTheme.terracotta)),
                        Text(item.syllables[i],
                            style: const TextStyle(
                                fontSize: 20, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  );
                }),
              ),
              const SizedBox(height: 12),
              Text(item.ganaName,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, color: AppTheme.deepIndigo),
                  textAlign: TextAlign.center),
              const SizedBox(height: 6),
              Text(item.explanation, textAlign: TextAlign.center),
            ] else ...[
              const Text('Identify the Alankaram:',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: item.options.map((opt) {
                  final picked = _pickedAlankaram == opt;
                  return ChoiceChip(
                    label: Text(opt),
                    selected: picked,
                    onSelected: (_) {
                      setState(() => _pickedAlankaram = opt);
                      if (opt == item.answer) {
                        ref.read(progressProvider.notifier).addXp(15);
                      }
                    },
                  );
                }).toList(),
              ),
              if (_pickedAlankaram != null) ...[
                const SizedBox(height: 10),
                Text(
                  _pickedAlankaram == item.answer
                      ? '✓ Correct! ${item.explanation}'
                      : 'Answer: ${item.answer} — ${item.explanation}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: () => speech.speak(item.sampleTe, slow: true),
                  icon: const Icon(Icons.volume_up),
                  label: const Text('Recite'),
                ),
                const Spacer(),
                FilledButton.icon(
                  onPressed: () => setState(() {
                    _chIdx = (_chIdx + 1) % items.length;
                    _pickedAlankaram = null;
                  }),
                  icon: const Icon(Icons.arrow_forward),
                  label: const Text('Next'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
