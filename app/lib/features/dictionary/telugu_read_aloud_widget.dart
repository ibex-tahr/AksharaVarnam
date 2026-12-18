import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data/curriculum_repository.dart';
import '../../core/telugu/akshara_utils.dart';
import '../../core/theme/app_theme.dart';

/// Displays a Telugu word split into orthographic Akshara tiles and highlights
/// each letter sequentially as the word is read aloud (`Read Word` or
/// `Spell Letters` mode).
class TeluguReadAloudHighlighter extends ConsumerStatefulWidget {
  const TeluguReadAloudHighlighter({
    super.key,
    required this.teluguWord,
    this.translit = '',
    this.fontSize = 28,
    this.compact = false,
  });

  final String teluguWord;
  final String translit;
  final double fontSize;
  final bool compact;

  @override
  ConsumerState<TeluguReadAloudHighlighter> createState() =>
      _TeluguReadAloudHighlighterState();
}

class _TeluguReadAloudHighlighterState
    extends ConsumerState<TeluguReadAloudHighlighter> {
  int _activeIndex = -1;
  bool _highlightAllDone = false;
  bool _isReading = false;
  int _runToken = 0;

  @override
  void didUpdateWidget(covariant TeluguReadAloudHighlighter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.teluguWord != widget.teluguWord) {
      _cancelHighlight();
    }
  }

  @override
  void dispose() {
    _runToken++;
    super.dispose();
  }

  void _cancelHighlight() {
    _runToken++;
    if (mounted) {
      setState(() {
        _activeIndex = -1;
        _highlightAllDone = false;
        _isReading = false;
      });
    }
  }

  /// Estimates millisecond duration for an Akshara based on vowel length/conjuncts.
  int _syllableDurationMs(String akshara, {required bool slow}) {
    final base = slow ? 460 : 300;
    final hasLongOrConjunct = akshara.runes.any(
      (cp) =>
          cp == 0x0C3E || // ా
          cp == 0x0C40 || // ీ
          cp == 0x0C42 || // ూ
          cp == 0x0C47 || // ే
          cp == 0x0C48 || // ై
          cp == 0x0C4B || // ో
          cp == 0x0C4C || // ౌ
          cp == 0x0C4D || // ్ (ottu)
          cp == 0x0C02, // ం (sunna)
    );
    return hasLongOrConjunct ? (base * 1.3).round() : base;
  }

  /// Reads the whole word aloud while stepping the highlight across every letter.
  Future<void> readWord({bool slow = false}) async {
    final aksharas = AksharaUtils.tokenize(widget.teluguWord);
    if (aksharas.isEmpty) return;

    final token = ++_runToken;
    final speech = ref.read(speechServiceProvider);
    speech.speak(
      widget.teluguWord,
      slow: slow,
      fallbackTranslit: widget.translit,
    );

    setState(() {
      _isReading = true;
      _highlightAllDone = false;
      _activeIndex = 0;
    });

    for (var i = 0; i < aksharas.length; i++) {
      if (!mounted || token != _runToken) return;
      setState(() => _activeIndex = i);
      await Future<void>.delayed(
        Duration(milliseconds: _syllableDurationMs(aksharas[i], slow: slow)),
      );
    }

    if (!mounted || token != _runToken) return;
    setState(() {
      _activeIndex = -1;
      _highlightAllDone = true;
    });
    await Future<void>.delayed(const Duration(milliseconds: 450));
    if (!mounted || token != _runToken) return;
    setState(() {
      _highlightAllDone = false;
      _isReading = false;
    });
  }

  /// Reads each Akshara aloud one-by-one while lighting up that exact letter,
  /// then reads the complete fused word.
  Future<void> spellLetters() async {
    final aksharas = AksharaUtils.tokenize(widget.teluguWord);
    if (aksharas.isEmpty) return;

    final token = ++_runToken;
    final speech = ref.read(speechServiceProvider);

    setState(() {
      _isReading = true;
      _highlightAllDone = false;
    });

    for (var i = 0; i < aksharas.length; i++) {
      if (!mounted || token != _runToken) return;
      setState(() => _activeIndex = i);
      speech.speak(aksharas[i], slow: true);
      await Future<void>.delayed(const Duration(milliseconds: 680));
    }

    if (!mounted || token != _runToken) return;
    setState(() {
      _activeIndex = -1;
      _highlightAllDone = true;
    });
    speech.speak(
      widget.teluguWord,
      slow: false,
      fallbackTranslit: widget.translit,
    );
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (!mounted || token != _runToken) return;
    setState(() {
      _highlightAllDone = false;
      _isReading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final aksharas = AksharaUtils.tokenize(widget.teluguWord);

    return Column(
      crossAxisAlignment:
          widget.compact ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          alignment:
              widget.compact ? WrapAlignment.start : WrapAlignment.center,
          spacing: widget.compact ? 4 : 6,
          runSpacing: 6,
          children: List.generate(aksharas.length, (i) {
            final isActive = _activeIndex == i;
            final isCompleted =
                _highlightAllDone || (_activeIndex > i && _isReading);

            return GestureDetector(
              onTap: () {
                setState(() => _activeIndex = i);
                ref.read(speechServiceProvider).speak(aksharas[i], slow: true);
                Future<void>.delayed(const Duration(milliseconds: 600), () {
                  if (mounted && !_isReading) {
                    setState(() => _activeIndex = -1);
                  }
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: EdgeInsets.symmetric(
                  horizontal: widget.compact ? 6 : 10,
                  vertical: widget.compact ? 3 : 6,
                ),
                transform: isActive
                    ? (Matrix4.identity()..scaleByDouble(1.12, 1.12, 1.0, 1.0))
                    : Matrix4.identity(),
                transformAlignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isActive
                      ? AppTheme.terracotta
                      : isCompleted
                          ? AppTheme.leafGreen.withValues(alpha: 0.16)
                          : AppTheme.warmIvory,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isActive
                        ? AppTheme.turmeric
                        : isCompleted
                            ? AppTheme.leafGreen
                            : AppTheme.deepIndigo.withValues(alpha: 0.2),
                    width: isActive ? 2.2 : 1.0,
                  ),
                  boxShadow: isActive
                      ? [
                          BoxShadow(
                            color: AppTheme.terracotta.withValues(alpha: 0.35),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Text(
                  aksharas[i],
                  style: TextStyle(
                    fontSize: widget.fontSize,
                    fontWeight: FontWeight.bold,
                    height: 1.35,
                    color: isActive ? Colors.white : AppTheme.deepIndigo,
                  ),
                ),
              ),
            );
          }),
        ),
        SizedBox(height: widget.compact ? 6 : 10),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          alignment:
              widget.compact ? WrapAlignment.start : WrapAlignment.center,
          children: [
            FilledButton.tonalIcon(
              style: widget.compact
                  ? FilledButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    )
                  : null,
              onPressed: () => readWord(slow: false),
              icon: Icon(
                _isReading ? Icons.graphic_eq : Icons.volume_up,
                size: widget.compact ? 16 : 18,
              ),
              label: Text(_isReading ? 'Reading…' : 'Read Word'),
            ),
            if (!widget.compact) ...[
              OutlinedButton.icon(
                onPressed: () => readWord(slow: true),
                icon: const Icon(Icons.slow_motion_video, size: 18),
                label: const Text('Read Slow'),
              ),
              OutlinedButton.icon(
                onPressed: spellLetters,
                icon: const Icon(Icons.spellcheck, size: 18),
                label: const Text('Spell Letters'),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
