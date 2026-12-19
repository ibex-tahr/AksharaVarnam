import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data/curriculum_repository.dart';
import '../../core/services/speech_service.dart';
import '../../core/theme/app_theme.dart';

/// Opens the selectable Telugu Voice & AI4Bharat Pack Picker modal sheet.
Future<void> showTeluguVoiceSelector(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => const DraggableScrollableSheet(
      initialChildSize: 0.78,
      minChildSize: 0.48,
      maxChildSize: 0.94,
      expand: false,
      builder: _buildSheetContent,
    ),
  );
}

Widget _buildSheetContent(BuildContext context, ScrollController controller) {
  return TeluguVoiceSelectorSheet(scrollController: controller);
}

class TeluguVoiceSelectorSheet extends ConsumerStatefulWidget {
  const TeluguVoiceSelectorSheet({super.key, this.scrollController});

  final ScrollController? scrollController;

  @override
  ConsumerState<TeluguVoiceSelectorSheet> createState() =>
      _TeluguVoiceSelectorSheetState();
}

class _TeluguVoiceSelectorSheetState
    extends ConsumerState<TeluguVoiceSelectorSheet> {
  static const _samplePhrases = [
    ('తెలుగు', 'telugu'),
    ('పడవ', 'paḍava'),
    ('అమ్మ', 'amma'),
    ('ఉప్పు కప్పురంబు నొక్కపోలికనుండు', 'uppu kappurambu'),
  ];

  int _sampleIdx = 0;
  bool _showColabGuide = false;

  @override
  Widget build(BuildContext context) {
    final progress = ref.watch(progressProvider);
    final speech = ref.read(speechServiceProvider);
    final voices = speech.voices;
    final activeId = progress.selectedVoiceId.isEmpty
        ? speech.selectedVoiceId
        : progress.selectedVoiceId;
    final rate = progress.speechRate;
    final deviceVoices = speech.listDeviceTeluguVoices();

    final readyVoices = voices.where((v) => v.ready).toList();
    final pendingIndic =
        voices.where((v) => !v.ready && v.isIndicNeural).toList();

    return ListView(
      controller: widget.scrollController,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      children: [
        Row(
          children: [
            const CircleAvatar(
              backgroundColor: AppTheme.terracotta,
              foregroundColor: Colors.white,
              child: Icon(Icons.record_voice_over),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'తెలుగు స్వరం · Telugu Voice',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    'Powered by Offline Packs & AI4Bharat Indic Parler-TTS / IndicF5',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Playback Speed Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.speed, size: 18, color: AppTheme.terracotta),
                    const SizedBox(width: 8),
                    const Text(
                      'Speaking Pace',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const Spacer(),
                    Chip(
                      label: Text('${rate.toStringAsFixed(2)}×'),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
                Slider(
                  value: rate.clamp(0.70, 1.25),
                  min: 0.70,
                  max: 1.25,
                  divisions: 11,
                  label: '${rate.toStringAsFixed(2)}×',
                  onChanged: (v) {
                    ref.read(progressProvider.notifier).setSpeechRate(v);
                    speech.setSpeechRate(v);
                  },
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final preset in const [
                      (0.75, '🐢 Slow Learner'),
                      (1.00, '🎯 Natural'),
                      (1.15, '⚡ Fluent'),
                    ])
                      ChoiceChip(
                        label: Text(preset.$2),
                        selected: (rate - preset.$1).abs() < 0.03,
                        onSelected: (_) {
                          ref
                              .read(progressProvider.notifier)
                              .setSpeechRate(preset.$1);
                          speech.setSpeechRate(preset.$1);
                        },
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),

        // Sample Phrase Picker for Instant Preview
        Card(
          color: AppTheme.warmIvory,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Test Sample Phrase:',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (var i = 0; i < _samplePhrases.length; i++)
                      ChoiceChip(
                        label: Text(_samplePhrases[i].$1),
                        selected: _sampleIdx == i,
                        onSelected: (_) => setState(() => _sampleIdx = i),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Ready & Selectable Voices
        Text(
          'AVAILABLE VOICES (${readyVoices.length})',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.6,
            color: Colors.grey.shade700,
          ),
        ),
        const SizedBox(height: 8),
        for (final voice in readyVoices)
          _VoiceCard(
            voice: voice,
            selected: voice.id == activeId,
            deviceVoicesInfo: voice.isDeviceTts ? deviceVoices : const [],
            onSelect: () {
              ref.read(progressProvider.notifier).setSelectedVoice(voice.id);
              speech.setVoice(voice.id);
              final sample = _samplePhrases[_sampleIdx];
              speech.speak(
                sample.$1,
                fallbackTranslit: sample.$2,
                voiceIdOverride: voice.id,
              );
            },
            onPreview: () {
              final sample = _samplePhrases[_sampleIdx];
              speech.speak(
                sample.$1,
                fallbackTranslit: sample.$2,
                voiceIdOverride: voice.id,
              );
            },
          ),

        // AI4Bharat Open-Source Neural Packs (Pending Generation)
        if (pendingIndic.isNotEmpty) ...[
          const SizedBox(height: 16),
          Row(
            children: [
              const Icon(Icons.auto_awesome, size: 18, color: AppTheme.deepIndigo),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'AI4BHARAT INDIC PARLER-TTS VOICES (OPEN-SOURCE)',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                    color: AppTheme.deepIndigo,
                  ),
                ),
              ),
              TextButton(
                onPressed: () =>
                    setState(() => _showColabGuide = !_showColabGuide),
                child: Text(_showColabGuide ? 'Hide Setup' : 'How to Generate'),
              ),
            ],
          ),
          if (_showColabGuide)
            Card(
              color: Colors.indigo.shade50,
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Generate all 4 native Telugu voices free on Google Colab T4 GPU (~3 min/voice):',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      '1. Open the repo’s Colab notebook (Generate_Indic_Telugu_Voices_Colab.ipynb).\n'
                      '2. Accept free Apache 2.0 access on huggingface.co/ai4bharat/indic-parler-tts.\n'
                      '3. Run all cells to generate Prakash, Lalitha, Kiran & Storyteller MP3 packs.\n'
                      '4. Commit the generated folders to GitHub — AksharaVarnam unlocks them automatically!',
                      style: TextStyle(fontSize: 12, height: 1.4),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        FilledButton.icon(
                          onPressed: () {
                            Clipboard.setData(
                              ClipboardData(text: speech.colabNotebookUrl),
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Copied Google Colab notebook URL to clipboard!',
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.copy, size: 16),
                          label: const Text('Copy Colab Notebook URL'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          for (final voice in pendingIndic)
            _VoiceCard(
              voice: voice,
              selected: false,
              deviceVoicesInfo: const [],
              onSelect: null,
              onPreview: null,
            ),
        ],
      ],
    );
  }
}

class _VoiceCard extends StatelessWidget {
  const _VoiceCard({
    required this.voice,
    required this.selected,
    required this.deviceVoicesInfo,
    required this.onSelect,
    required this.onPreview,
  });

  final TeluguVoiceProfile voice;
  final bool selected;
  final List<String> deviceVoicesInfo;
  final VoidCallback? onSelect;
  final VoidCallback? onPreview;

  IconData _genderIcon() => switch (voice.gender) {
        'male' => Icons.face_6,
        'female' => Icons.face_3,
        _ => Icons.devices,
      };

  @override
  Widget build(BuildContext context) {
    final isReady = voice.ready;
    return Card(
      key: Key('voice_card_${voice.id}'),
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: selected
              ? AppTheme.terracotta
              : (isReady ? Colors.grey.shade300 : Colors.indigo.shade100),
          width: selected ? 2 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: isReady ? onSelect : null,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                backgroundColor: selected
                    ? AppTheme.terracotta
                    : (isReady ? AppTheme.warmIvory : Colors.indigo.shade50),
                foregroundColor: selected
                    ? Colors.white
                    : (isReady ? AppTheme.terracotta : AppTheme.deepIndigo),
                child: Icon(_genderIcon(), size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            voice.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        if (selected)
                          const Icon(
                            Icons.check_circle,
                            color: AppTheme.terracotta,
                            size: 20,
                          ),
                      ],
                    ),
                    Text(
                      '${voice.teluguName} · ${voice.styleTag}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.deepIndigo.withValues(alpha: 0.85),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      voice.description,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade700,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (isReady && !voice.isDeviceTts)
                          _Badge(
                            label:
                                'Offline Ready · ${voice.clipCount} clips (${(voice.sizeKb / 1024).toStringAsFixed(1)} MB)',
                            color: AppTheme.leafGreen,
                          )
                        else if (voice.isDeviceTts)
                          _Badge(
                            label: deviceVoicesInfo.isNotEmpty
                                ? 'Detected: ${deviceVoicesInfo.first}'
                                : 'Live Device Speech (All 17K Dictionary Words)',
                            color: AppTheme.deepIndigo,
                          )
                        else
                          const _Badge(
                            label: 'AI4Bharat Pack · Generate on Free Colab GPU',
                            color: AppTheme.turmeric,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              if (isReady && onPreview != null) ...[
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  key: Key('voice_preview_${voice.id}'),
                  tooltip: 'Preview ${voice.name}',
                  onPressed: onPreview,
                  icon: const Icon(Icons.volume_up),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
