import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/data/curriculum_models.dart';
import '../../core/data/curriculum_repository.dart';
import '../../core/roles/role_models.dart';
import '../../core/telugu/akshara_utils.dart';
import '../../core/theme/app_theme.dart';

/// 4-Skill Mastery Gate Test Runner (`చతుర్విధ పరీక్షలు`):
/// 1. Pronunciation (`ఉచ్చారణ`)
/// 2. Reading (`పఠనం`)
/// 3. Listening (`శ్రవణం`)
/// 4. Matching (`జతపరచడం`)
class FourSkillTestScreen extends ConsumerStatefulWidget {
  const FourSkillTestScreen({super.key, required this.assessments});

  final List<AssessmentPack> assessments;

  @override
  ConsumerState<FourSkillTestScreen> createState() =>
      _FourSkillTestScreenState();
}

class _FourSkillTestScreenState extends ConsumerState<FourSkillTestScreen> {
  int _packIdx = 0;
  int _stage = 0; // 0: Pronounce, 1: Read, 2: Listen, 3: Match, 4: Report Card

  // Pronunciation self-check / mic practice scores per item (0 or 100)
  final Map<int, int> _pronounceScores = {};
  // Reading answers
  final Map<int, String> _readingAnswers = {};
  // Listening answers
  final Map<int, String> _listeningAnswers = {};
  // Matching state
  String? _selectedLeft;
  final Map<String, String> _matchedPairs = {};

  AssessmentPack get _pack => widget.assessments[_packIdx];

  void _resetPack(int idx) {
    setState(() {
      _packIdx = idx;
      _stage = 0;
      _pronounceScores.clear();
      _readingAnswers.clear();
      _listeningAnswers.clear();
      _selectedLeft = null;
      _matchedPairs.clear();
    });
  }

  int _pct(int correct, int total) =>
      total == 0 ? 100 : ((correct / total) * 100).round();

  int _pronunciationScore() {
    if (_pack.pronunciation.isEmpty) return 100;
    final sum = _pronounceScores.values.fold<int>(0, (a, b) => a + b);
    return (sum / _pack.pronunciation.length).round();
  }

  int _readingScore() {
    var correct = 0;
    for (var i = 0; i < _pack.reading.length; i++) {
      if (_readingAnswers[i] == _pack.reading[i].answer) correct++;
    }
    return _pct(correct, _pack.reading.length);
  }

  int _listeningScore() {
    var correct = 0;
    for (var i = 0; i < _pack.listening.length; i++) {
      if (_listeningAnswers[i] == _pack.listening[i].answer) correct++;
    }
    return _pct(correct, _pack.listening.length);
  }

  int _matchingScore() {
    var correct = 0;
    for (final pair in _pack.matching) {
      if (_matchedPairs[pair.left] == pair.right) correct++;
    }
    return _pct(correct, _pack.matching.length);
  }

  void _finishTest() {
    final p = _pronunciationScore();
    final r = _readingScore();
    final l = _listeningScore();
    final m = _matchingScore();
    final overall = ((p + r + l + m) / 4).round();
    final passed = overall >= _pack.passOverall &&
        p >= _pack.minSkill &&
        r >= _pack.minSkill &&
        l >= _pack.minSkill &&
        m >= _pack.minSkill;

    ref.read(progressProvider.notifier).recordFourSkillResult(
          FourSkillRecord(
            nodeId: _pack.nodeId,
            pronunciation: p,
            reading: r,
            listening: l,
            matching: m,
            overall: overall,
            passed: passed,
            completedAt: DateTime.now().toUtc(),
          ),
        );
    setState(() => _stage = 4);
  }

  @override
  Widget build(BuildContext context) {
    final speech = ref.read(speechServiceProvider);
    final stages = const ['1. Pronounce', '2. Read', '3. Listen', '4. Match'];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Test Pack Selector
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: List.generate(widget.assessments.length, (i) {
              final a = widget.assessments[i];
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text('${a.nodeId} · ${a.titleEn}'),
                  selected: _packIdx == i,
                  onSelected: (_) => _resetPack(i),
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          _pack.titleTe,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: AppTheme.deepIndigo,
              ),
        ),
        const SizedBox(height: 8),

        // 4-Skill Progress Stepper Pills
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: List.generate(stages.length, (i) {
            final active = _stage == i;
            final done = _stage > i;
            return ActionChip(
              avatar: Icon(
                done ? Icons.check_circle : Icons.circle_outlined,
                size: 16,
                color: active
                    ? Colors.white
                    : done
                        ? AppTheme.leafGreen
                        : Colors.black45,
              ),
              backgroundColor: active ? AppTheme.terracotta : null,
              labelStyle: TextStyle(
                color: active ? Colors.white : AppTheme.deepIndigo,
                fontWeight: FontWeight.w600,
              ),
              label: Text(stages[i]),
              onPressed: () => setState(() => _stage = i),
            );
          }),
        ),
        const SizedBox(height: 16),

        if (_stage == 0) ...[
          // 1. Pronunciation Stage
          const Text(
            '1. ఉచ్చారణ పరీక్ష (Pronunciation) — Listen, speak aloud, and verify each Akshara syllable:',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 10),
          ...List.generate(_pack.pronunciation.length, (i) {
            final item = _pack.pronunciation[i];
            final syllables = AksharaUtils.tokenize(item.promptTe);
            final scored = _pronounceScores[i];
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(item.promptTe,
                            style: AppTheme.teluguDisplay(context, size: 30)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text('${item.translit} — ${item.meaning}'),
                        ),
                        IconButton.filledTonal(
                          tooltip: 'Hear Native Pronunciation',
                          onPressed: () => speech.speak(item.promptTe, slow: true),
                          icon: const Icon(Icons.volume_up),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      children: syllables
                          .map((s) => Chip(
                                label: Text(s,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16)),
                                visualDensity: VisualDensity.compact,
                              ))
                          .toList(),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Phonetic Focus: ${item.focus}',
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        FilledButton.tonalIcon(
                          onPressed: () =>
                              setState(() => _pronounceScores[i] = 100),
                          icon: const Icon(Icons.mic, size: 18),
                          label: Text(scored == 100
                              ? 'Pronounced Clearly ✓'
                              : 'Speak & Confirm Clear'),
                        ),
                        const SizedBox(width: 8),
                        TextButton(
                          onPressed: () =>
                              setState(() => _pronounceScores[i] = 50),
                          child: const Text('Needs Practice'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: () => setState(() => _stage = 1),
            icon: const Icon(Icons.arrow_forward),
            label: const Text('Continue to Reading Test'),
          ),
        ] else if (_stage == 1) ...[
          // 2. Reading Stage
          const Text(
            '2. పఠన పరీక్ష (Reading Comprehension & Decoding):',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 10),
          ...List.generate(_pack.reading.length, (i) {
            final q = _pack.reading[i];
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(q.prompt,
                        style: AppTheme.teluguDisplay(context, size: 28)),
                    const SizedBox(height: 6),
                    Text(q.question,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: q.options.map((opt) {
                        return ChoiceChip(
                          label: Text(opt),
                          selected: _readingAnswers[i] == opt,
                          onSelected: (_) =>
                              setState(() => _readingAnswers[i] = opt),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: () => setState(() => _stage = 2),
            icon: const Icon(Icons.arrow_forward),
            label: const Text('Continue to Listening Test'),
          ),
        ] else if (_stage == 2) ...[
          // 3. Listening Stage
          const Text(
            '3. శ్రవణ పరీక్ష (Listening) — Tap Play and choose the Telugu word you hear:',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 10),
          ...List.generate(_pack.listening.length, (i) {
            final q = _pack.listening[i];
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        FilledButton.icon(
                          onPressed: () => speech.speak(q.prompt),
                          icon: const Icon(Icons.play_arrow),
                          label: const Text('Play Audio'),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          onPressed: () => speech.speak(q.prompt, slow: true),
                          icon: const Icon(Icons.slow_motion_video, size: 18),
                          label: const Text('Slow'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(q.question,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: q.options.map((opt) {
                        return ChoiceChip(
                          label: Text(opt, style: const TextStyle(fontSize: 18)),
                          selected: _listeningAnswers[i] == opt,
                          onSelected: (_) =>
                              setState(() => _listeningAnswers[i] = opt),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: () => setState(() => _stage = 3),
            icon: const Icon(Icons.arrow_forward),
            label: const Text('Continue to Matching Test'),
          ),
        ] else if (_stage == 3) ...[
          // 4. Matching Stage
          const Text(
            '4. జతపరచడం పరీక్ష (Matching) — Tap an item on the left, then tap its Telugu match on the right:',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          Builder(builder: (context) {
            final rightItems = _pack.matching.map((e) => e.right).toList()
              ..sort();
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    children: _pack.matching.map((p) {
                      final selected = _selectedLeft == p.left;
                      final paired = _matchedPairs[p.left];
                      return Card(
                        color: selected
                            ? AppTheme.turmeric.withValues(alpha: 0.25)
                            : paired != null
                                ? AppTheme.leafGreen.withValues(alpha: 0.12)
                                : Colors.white,
                        child: ListTile(
                          title: Text(p.left,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: paired != null ? Text('→ $paired') : null,
                          onTap: () => setState(() => _selectedLeft = p.left),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    children: rightItems.map((r) {
                      final used = _matchedPairs.values.contains(r);
                      return Card(
                        color: used
                            ? AppTheme.deepIndigo.withValues(alpha: 0.08)
                            : Colors.white,
                        child: ListTile(
                          title: Text(
                            r,
                            style: AppTheme.teluguBody(context, size: 20),
                          ),
                          onTap: _selectedLeft == null
                              ? () => speech.speak(r)
                              : () {
                                  speech.speak(r);
                                  setState(() {
                                    _matchedPairs[_selectedLeft!] = r;
                                    _selectedLeft = null;
                                  });
                                },
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            );
          }),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: _finishTest,
            icon: const Icon(Icons.verified),
            label: const Text('Submit 4-Skill Test'),
          ),
        ] else ...[
          // Report Card Stage
          Builder(builder: (context) {
            final p = _pronunciationScore();
            final r = _readingScore();
            final l = _listeningScore();
            final m = _matchingScore();
            final overall = ((p + r + l + m) / 4).round();
            final passed = overall >= _pack.passOverall &&
                p >= _pack.minSkill &&
                r >= _pack.minSkill &&
                l >= _pack.minSkill &&
                m >= _pack.minSkill;

            Widget bar(String label, int score) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(label,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600)),
                          const Spacer(),
                          Text('$score%',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: score >= _pack.minSkill
                                    ? AppTheme.leafGreen
                                    : AppTheme.terracotta,
                              )),
                        ],
                      ),
                      const SizedBox(height: 4),
                      LinearProgressIndicator(
                        value: score / 100.0,
                        minHeight: 8,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ],
                  ),
                );

            return Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Icon(
                      passed ? Icons.emoji_events : Icons.replay_circle_filled,
                      size: 54,
                      color: passed ? AppTheme.leafGreen : AppTheme.turmeric,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      passed
                          ? 'శభాష్! Node ${_pack.nodeId} Mastered! ($overall%)'
                          : 'Almost There! Overall: $overall% (Need ≥ ${_pack.passOverall}%)',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.deepIndigo,
                          ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    bar('1. Pronunciation (ఉచ్చారణ)', p),
                    bar('2. Reading (పఠనం)', r),
                    bar('3. Listening (శ్రవణం)', l),
                    bar('4. Matching (జతపరచడం)', m),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: () => _resetPack(_packIdx),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retake Test'),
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
