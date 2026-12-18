import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data/curriculum_models.dart';
import '../../core/data/curriculum_repository.dart';
import '../../core/fsrs/fsrs_engine.dart';
import '../../core/theme/app_theme.dart';

/// Akshara Rain (`అక్షర వర్షం`) — fast-paced listening + glyph recognition arcade.
class AksharaRainGame extends ConsumerStatefulWidget {
  const AksharaRainGame({super.key, required this.varnamala});

  final VarnamalaData varnamala;

  @override
  ConsumerState<AksharaRainGame> createState() => _AksharaRainGameState();
}

class _AksharaRainGameState extends ConsumerState<AksharaRainGame> {
  final _rng = Random();
  late List<(String glyph, String translit)> _pool;
  late (String glyph, String translit) _target;
  late List<(String glyph, String translit)> _drops;
  int _score = 0;
  int _streak = 0;
  String? _feedback;

  @override
  void initState() {
    super.initState();
    _pool = [
      ...widget.varnamala.achulu.map((a) => (a.char, a.translit)),
      ...widget.varnamala.hallulu.take(20).map((h) => (h.char, h.translit)),
    ];
    _nextRound(speakNow: false);
  }

  void _nextRound({bool speakNow = true}) {
    final shuffled = [..._pool]..shuffle(_rng);
    final picks = shuffled.take(6).toList();
    final target = picks[_rng.nextInt(picks.length)];
    setState(() {
      _drops = picks;
      _target = target;
      _feedback = null;
    });
    if (speakNow) {
      ref.read(speechServiceProvider).speak(target.$1, slow: true);
    }
  }

  void _tapDrop((String glyph, String translit) drop) {
    final correct = drop.$1 == _target.$1;
    ref.read(progressProvider.notifier).recordReview(
          'glyph_${_target.$1}',
          'glyph',
          correct ? FsrsRating.good : FsrsRating.again,
        );
    setState(() {
      if (correct) {
        _score += 10 + _streak * 2;
        _streak++;
        _feedback = 'శభాష్! Caught ${_target.$1} (${_target.$2})';
      } else {
        _streak = 0;
        _feedback = 'That was ${drop.$1} (${drop.$2}). Target is ${_target.$2}!';
      }
    });
    if (correct) {
      Future<void>.delayed(const Duration(milliseconds: 550), () {
        if (mounted) _nextRound();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final speech = ref.read(speechServiceProvider);
    final showTranslit = ref.watch(progressProvider).showTransliteration;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: AppTheme.deepIndigo,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                Row(
                  children: [
                    const Text('🌧️ అక్షర వర్షం (Akshara Rain)',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold)),
                    const Spacer(),
                    Chip(label: Text('Score: $_score • 🔥 $_streak')),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  showTranslit
                      ? 'Catch the raindrop for sound: "${_target.$2}"'
                      : 'Listen carefully and tap the matching Telugu raindrop!',
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                ),
                const SizedBox(height: 10),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.turmeric,
                      foregroundColor: Colors.black87),
                  onPressed: () => speech.speak(_target.$1, slow: true),
                  icon: const Icon(Icons.volume_up),
                  label: const Text('Hear Target Sound'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            childAspectRatio: 1.05,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
          ),
          itemCount: _drops.length,
          itemBuilder: (_, i) {
            final d = _drops[i];
            return InkWell(
              borderRadius: BorderRadius.circular(24),
              onTap: () => _tapDrop(d),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.lightBlue.shade50,
                      Colors.lightBlue.shade100,
                    ],
                  ),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(36),
                    topRight: Radius.circular(36),
                    bottomLeft: Radius.circular(22),
                    bottomRight: Radius.circular(22),
                  ),
                  border: Border.all(
                      color: AppTheme.deepIndigo.withValues(alpha: 0.25)),
                ),
                child: Center(
                  child: Text(
                    d.$1,
                    style: AppTheme.teluguDisplay(context, size: 36),
                  ),
                ),
              ),
            );
          },
        ),
        if (_feedback != null) ...[
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                _feedback!,
                style: const TextStyle(fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
