import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data/curriculum_models.dart';
import '../../core/data/curriculum_repository.dart';
import '../../core/fsrs/fsrs_engine.dart';
import '../../core/telugu/akshara_utils.dart';
import '../../core/theme/app_theme.dart';
import '../roles/role_portal_screen.dart';

/// Combined Phase 3–4 AI Co-Pilot (Grammar Deconstructor + Telugu Lens Reader)
/// and Multi-Role Portal (Student / Parent / Teacher / Creator / Validator / Publisher).
class AiAndRolesHubScreen extends StatefulWidget {
  const AiAndRolesHubScreen({super.key, required this.bundle});

  final CurriculumBundle bundle;

  @override
  State<AiAndRolesHubScreen> createState() => _AiAndRolesHubScreenState();
}

class _AiAndRolesHubScreenState extends State<AiAndRolesHubScreen> {
  int _section = 0; // 0: Roles & Publishing, 1: AI Tutor & Telugu Lens

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
          child: SegmentedButton<int>(
            segments: const [
              ButtonSegment(
                value: 0,
                label: Text('Roles & Publishing'),
                icon: Icon(Icons.admin_panel_settings_outlined),
              ),
              ButtonSegment(
                value: 1,
                label: Text('AI Tutor & Telugu Lens'),
                icon: Icon(Icons.auto_awesome),
              ),
            ],
            selected: {_section},
            onSelectionChanged: (s) => setState(() => _section = s.first),
          ),
        ),
        Expanded(
          child: _section == 0
              ? RolePortalScreen(bundle: widget.bundle)
              : AiCopilotScreen(bundle: widget.bundle),
        ),
      ],
    );
  }
}

class AiCopilotScreen extends ConsumerStatefulWidget {
  const AiCopilotScreen({super.key, required this.bundle});

  final CurriculumBundle bundle;

  @override
  ConsumerState<AiCopilotScreen> createState() => _AiCopilotScreenState();
}

class _AiCopilotScreenState extends ConsumerState<AiCopilotScreen> {
  final _inputCtrl = TextEditingController(text: 'నాకు తెలుగు భాష చాలా ఇష్టం');
  String _analysisText = 'నాకు తెలుగు భాష చాలా ఇష్టం';

  @override
  void dispose() {
    _inputCtrl.dispose();
    super.dispose();
  }

  /// Offline morphological & grammar rule detector (upgrades live when linked
  /// to the FastAPI Gemini gateway in `backend/main.py`).
  String _explainWord(String word) {
    for (final sn in widget.bundle.grammarLabs.sandhiNinja) {
      if (word.contains(sn.compound)) {
        return '${sn.part1} + ${sn.part2} (${sn.ruleTe}: ${sn.ruleEn})';
      }
    }
    if (word.endsWith('కు') || word.endsWith('కి')) {
      return 'Dative / Directional suffix (-కి/-కు: "to / for")';
    }
    if (word.endsWith('లో')) {
      return 'Locative suffix (-లో: "in / inside")';
    }
    if (word.endsWith('తో')) {
      return 'Instrumental suffix (-తో: "with")';
    }
    if (word.endsWith('నుండి') || word.endsWith('నుంచి')) {
      return 'Ablative suffix (-నుండి/-నుంచి: "from")';
    }
    if (word.endsWith('లు')) {
      return 'Plural noun suffix (-లు: బహువచనం)';
    }
    if (AksharaUtils.hasGunintamOrOttu(word)) {
      return 'Contains Gunintalu / Ottulu (${AksharaUtils.tokenize(word).length} Aksharas)';
    }
    return 'Simple base Telugu word (${AksharaUtils.tokenize(word).length} Aksharas)';
  }

  @override
  Widget build(BuildContext context) {
    final speech = ref.read(speechServiceProvider);
    final words = _analysisText
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: AppTheme.deepIndigo,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '✨ AI Grammar Tutor & Telugu Lens (తెలుగు లెన్స్)',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Deconstruct any Telugu sentence into Aksharas, Vibhaktulu & Sandhi rules offline—or connect the FastAPI Gemini gateway (backend/) for live photo OCR & audio coaching.',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.85)),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Paste or Pick Telugu Text (Textbook / Sign / Sentence):',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final sample in const [
                      'నాకు తెలుగు భాష చాలా ఇష్టం',
                      'రాజేంద్రుడు పరమాత్మను ప్రార్థించాడు',
                      'మేనత్త ఇంటిలో పూలు ఉన్నాయి',
                      'విద్యార్థి పాఠశాలకు వెళ్తున్నాడు',
                    ])
                      ActionChip(
                        label: Text(sample, style: const TextStyle(fontSize: 12)),
                        onPressed: () {
                          _inputCtrl.text = sample;
                          setState(() => _analysisText = sample);
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _inputCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    hintText: 'Enter Telugu text to analyze...',
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    FilledButton.icon(
                      onPressed: () =>
                          setState(() => _analysisText = _inputCtrl.text),
                      icon: const Icon(Icons.auto_fix_high),
                      label: const Text('Analyze Words'),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: () => speech.speak(_inputCtrl.text),
                      icon: const Icon(Icons.volume_up),
                      label: const Text('Read Aloud'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'Word-by-Word Breakdown (${words.length} words):',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: AppTheme.deepIndigo,
              ),
        ),
        const SizedBox(height: 8),
        ...words.map((w) {
          final aksharas = AksharaUtils.tokenize(w);
          final note = _explainWord(w);
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(w, style: AppTheme.teluguDisplay(context, size: 26)),
                      const Spacer(),
                      IconButton(
                        tooltip: 'Speak word',
                        onPressed: () => speech.speak(w, slow: true),
                        icon: const Icon(Icons.volume_up_outlined),
                      ),
                      TextButton.icon(
                        onPressed: () {
                          ref
                              .read(progressProvider.notifier)
                              .recordReview('lens_$w', 'word', FsrsRating.good);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Saved "$w" to FSRS deck!')),
                          );
                        },
                        icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                        label: const Text('Save SRS'),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 6,
                    children: aksharas
                        .map((a) => Chip(
                              label: Text(a,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold)),
                              visualDensity: VisualDensity.compact,
                            ))
                        .toList(),
                  ),
                  const SizedBox(height: 6),
                  Text(note, style: TextStyle(color: Colors.grey.shade800)),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}
