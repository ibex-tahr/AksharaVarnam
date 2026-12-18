import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/telugu/akshara_utils.dart';
import '../../core/theme/app_theme.dart';
import 'glyph_shape_evaluator.dart';

/// Interactive 4-line guided Telugu handwriting canvas with ghost glyph guide,
/// multi-stroke touch/Apple Pencil/mouse capture, and 100% offline glyph-mask
/// shape validation with visual on-target (green), close (amber), off-target
/// (red), and missing-region (blue) overlays.
class TeluguHandwritingPad extends StatefulWidget {
  const TeluguHandwritingPad({
    super.key,
    required this.targetGlyph,
    this.transliteration = '',
    this.onScored,
    this.onDrawingChanged,
    this.guideFontSize,
    this.headerTitle,
  });

  final String targetGlyph;
  final String transliteration;
  final ValueChanged<int>? onScored;
  final ValueChanged<bool>? onDrawingChanged;
  final double? guideFontSize;
  final String? headerTitle;

  @override
  State<TeluguHandwritingPad> createState() => _TeluguHandwritingPadState();
}

class _TeluguHandwritingPadState extends State<TeluguHandwritingPad> {
  final List<List<Offset>> _strokes = [];
  List<Offset> _activeStroke = [];
  int? _activePointerId;
  bool _showGuide = true;
  bool _evaluating = false;
  GlyphEvaluationResult? _evaluation;

  double _effectiveFontSize(double maxWidth) {
    if (widget.guideFontSize != null) return widget.guideFontSize!;
    final count = AksharaUtils.tokenize(widget.targetGlyph).length;
    final base = switch (count) {
      <= 1 => 128.0,
      2 => 98.0,
      3 => 78.0,
      4 => 64.0,
      _ => 52.0,
    };
    // Ensure multi-letter words never clip horizontally on narrower screens
    if (count > 1 && maxWidth < 360) {
      return (base * (maxWidth / 360.0)).clamp(42.0, base);
    }
    return base;
  }

  @override
  void didUpdateWidget(covariant TeluguHandwritingPad oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.targetGlyph != widget.targetGlyph) {
      _clear();
    }
  }

  void _clear() {
    setState(() {
      _strokes.clear();
      _activeStroke = [];
      _activePointerId = null;
      _evaluation = null;
      _evaluating = false;
    });
    widget.onDrawingChanged?.call(false);
  }

  void _undo() {
    if (_strokes.isEmpty) return;
    setState(() {
      _strokes.removeLast();
      _evaluation = null;
    });
  }

  Offset _clampToCanvas(Offset pos, Size size) => Offset(
        pos.dx.clamp(0.0, size.width),
        pos.dy.clamp(0.0, size.height),
      );

  void _onPointerDown(PointerDownEvent event, Size canvasSize) {
    if (_activePointerId != null) return;
    setState(() {
      _activePointerId = event.pointer;
      _activeStroke = [_clampToCanvas(event.localPosition, canvasSize)];
      // Clear previous overlay colors as learner adds/fixes strokes
      _evaluation = null;
    });
    widget.onDrawingChanged?.call(true);
  }

  void _onPointerMove(PointerMoveEvent event, Size canvasSize) {
    if (event.pointer != _activePointerId) return;
    final pt = _clampToCanvas(event.localPosition, canvasSize);
    if (_activeStroke.isNotEmpty && (_activeStroke.last - pt).distance < 1.5) {
      return;
    }
    setState(() {
      _activeStroke = [..._activeStroke, pt];
    });
  }

  void _commitActiveStroke(int pointerId) {
    if (pointerId != _activePointerId) return;
    setState(() {
      if (_activeStroke.isNotEmpty) {
        _strokes.add(List<Offset>.from(_activeStroke));
      }
      _activeStroke = [];
      _activePointerId = null;
    });
    widget.onDrawingChanged?.call(false);
  }

  /// Runs 100% offline pixel/distance-field Telugu glyph/word shape validation.
  Future<void> _evaluateDrawing(Size canvasSize) async {
    if (_evaluating || _strokes.isEmpty) return;
    setState(() => _evaluating = true);
    try {
      final fontSize = _effectiveFontSize(canvasSize.width);
      final result = await GlyphShapeEvaluator.evaluateCanvas(
        targetGlyph: widget.targetGlyph,
        strokes: _strokes,
        canvasSize: canvasSize,
        alignFreehand: !_showGuide,
        fontSize: fontSize,
      );
      if (!mounted) return;
      setState(() {
        _evaluation = result;
        _evaluating = false;
      });
      widget.onScored?.call(result.score);
    } catch (_) {
      if (!mounted) return;
      setState(() => _evaluating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalStrokes = _strokes.length + (_activeStroke.isNotEmpty ? 1 : 0);
    final eval = _evaluation;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  widget.headerTitle ??
                      'రాయండి — Practice "${widget.targetGlyph}"',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.deepIndigo,
                      ),
                ),
                if (widget.transliteration.isNotEmpty)
                  Chip(
                    label: Text(widget.transliteration),
                    visualDensity: VisualDensity.compact,
                  ),
                Chip(
                  label: Text('Strokes: $totalStrokes'),
                  visualDensity: VisualDensity.compact,
                ),
                FilterChip(
                  label: const Text('Guide'),
                  selected: _showGuide,
                  onSelected: (v) => setState(() {
                    _showGuide = v;
                    _evaluation = null;
                  }),
                ),
              ],
            ),
            const SizedBox(height: 10),
            LayoutBuilder(
              builder: (context, constraints) {
                final canvasSize = Size(constraints.maxWidth, 230);
                final fontSize = _effectiveFontSize(canvasSize.width);
                return Column(
                  children: [
                    Container(
                      height: canvasSize.height,
                      width: canvasSize.width,
                      decoration: BoxDecoration(
                        color: AppTheme.warmIvory,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: _activePointerId != null
                              ? AppTheme.terracotta
                              : AppTheme.deepIndigo.withValues(alpha: 0.25),
                          width: _activePointerId != null ? 2.2 : 1.5,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: RawGestureDetector(
                          behavior: HitTestBehavior.opaque,
                          gestures: <Type, GestureRecognizerFactory>{
                            EagerGestureRecognizer:
                                GestureRecognizerFactoryWithHandlers<
                                    EagerGestureRecognizer>(
                              () => EagerGestureRecognizer(),
                              (_) {},
                            ),
                          },
                          child: Listener(
                            key: const Key('telugu_handwriting_canvas'),
                            behavior: HitTestBehavior.opaque,
                            onPointerDown: (e) => _onPointerDown(e, canvasSize),
                            onPointerMove: (e) => _onPointerMove(e, canvasSize),
                            onPointerUp: (e) => _commitActiveStroke(e.pointer),
                            onPointerCancel: (e) =>
                                _commitActiveStroke(e.pointer),
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                if (_showGuide)
                                  IgnorePointer(
                                    child: Text(
                                      widget.targetGlyph,
                                      style: TextStyle(
                                        fontSize: fontSize,
                                        height: 1.25,
                                        color: AppTheme.deepIndigo
                                            .withValues(alpha: 0.14),
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                CustomPaint(
                                  size: canvasSize,
                                  painter: _HandwritingPainter(
                                    strokes: _strokes,
                                    activeStroke: _activeStroke,
                                    evaluation: eval,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        OutlinedButton.icon(
                          onPressed: _strokes.isEmpty ? null : _undo,
                          icon: const Icon(Icons.undo, size: 18),
                          label: const Text('Undo'),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          onPressed: _strokes.isEmpty ? null : _clear,
                          icon: const Icon(Icons.delete_outline, size: 18),
                          label: const Text('Clear'),
                        ),
                        const Spacer(),
                        FilledButton.icon(
                          onPressed: (_strokes.isEmpty || _evaluating)
                              ? null
                              : () => _evaluateDrawing(canvasSize),
                          icon: _evaluating
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.check_circle_outline,
                                  size: 18),
                          label: Text(
                              _evaluating ? 'Checking…' : 'Check Shape'),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
            if (eval != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: (eval.score >= 80
                          ? AppTheme.leafGreen
                          : eval.score >= 55
                              ? AppTheme.turmeric
                              : Colors.red)
                      .withValues(alpha: 0.11),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: (eval.score >= 80
                            ? AppTheme.leafGreen
                            : eval.score >= 55
                                ? AppTheme.turmeric
                                : Colors.red)
                        .withValues(alpha: 0.35),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          eval.score >= 80
                              ? Icons.verified
                              : Icons.tips_and_updates,
                          color: eval.score >= 80
                              ? AppTheme.leafGreen
                              : AppTheme.terracotta,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            eval.feedback,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(eval.tip),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        Chip(
                          label: Text('Coverage: ${eval.coveragePct}%'),
                          visualDensity: VisualDensity.compact,
                        ),
                        Chip(
                          label: Text('Accuracy: ${eval.precisionPct}%'),
                          visualDensity: VisualDensity.compact,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Wrap(
                      spacing: 10,
                      runSpacing: 4,
                      children: [
                        _LegendDot(color: Color(0xFF2E7D32), label: 'On target'),
                        _LegendDot(color: Color(0xFFE09F3E), label: 'Close'),
                        _LegendDot(color: Color(0xFFD32F2F), label: 'Off-letter'),
                        _LegendDot(color: Color(0xFF1D4ED8), label: 'Missing part'),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}

class _HandwritingPainter extends CustomPainter {
  _HandwritingPainter({
    required this.strokes,
    required this.activeStroke,
    required this.evaluation,
  });

  final List<List<Offset>> strokes;
  final List<Offset> activeStroke;
  final GlyphEvaluationResult? evaluation;

  static Color _colorFor(StrokeAccuracy acc) => switch (acc) {
        StrokeAccuracy.onTarget => const Color(0xFF2E7D32),
        StrokeAccuracy.close => const Color(0xFFE09F3E),
        StrokeAccuracy.offTarget => const Color(0xFFD32F2F),
      };

  @override
  void paint(Canvas canvas, Size size) {
    // 4-line AP SCERT guided ruling (top ascender, midline, baseline, descender)
    final guidePaint = Paint()
      ..color = AppTheme.deepIndigo.withValues(alpha: 0.16)
      ..strokeWidth = 1.0;

    for (final frac in [0.20, 0.42, 0.68, 0.86]) {
      final y = size.height * frac;
      canvas.drawLine(Offset(12, y), Offset(size.width - 12, y), guidePaint);
    }

    // 1. Paint missing glyph regions in vivid cobalt blue underneath user strokes
    if (evaluation != null && evaluation!.missingOverlayPoints.isNotEmpty) {
      final missingGlow = Paint()
        ..color = const Color(0xFF1D4ED8).withValues(alpha: 0.28)
        ..style = PaintingStyle.fill;
      final missingCore = Paint()
        ..color = const Color(0xFF1D4ED8).withValues(alpha: 0.85)
        ..style = PaintingStyle.fill;
      for (final pt in evaluation!.missingOverlayPoints) {
        canvas.drawCircle(pt, 5.2, missingGlow);
        canvas.drawCircle(pt, 2.4, missingCore);
      }
    }

    // 2. Paint committed strokes — either accuracy-colored (after Check) or terracotta
    if (evaluation != null &&
        evaluation!.strokeAccuracies.length == strokes.length) {
      for (var sIdx = 0; sIdx < strokes.length; sIdx++) {
        final pts = strokes[sIdx];
        final accs = evaluation!.strokeAccuracies[sIdx];
        if (pts.isEmpty) continue;
        if (pts.length == 1) {
          final dotPaint = Paint()
            ..color = _colorFor(accs.first)
            ..style = PaintingStyle.fill;
          canvas.drawCircle(pts.first, 4.0, dotPaint);
          continue;
        }
        for (var i = 1; i < pts.length; i++) {
          final segPaint = Paint()
            ..color = _colorFor(accs[i])
            ..strokeWidth = 6.5
            ..strokeCap = StrokeCap.round
            ..style = PaintingStyle.stroke;
          canvas.drawLine(pts[i - 1], pts[i], segPaint);
        }
      }
    } else {
      final inkPaint = Paint()
        ..color = AppTheme.terracotta
        ..strokeWidth = 6.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;

      final dotPaint = Paint()
        ..color = AppTheme.terracotta
        ..style = PaintingStyle.fill;

      void drawSmooth(List<Offset> pts) {
        if (pts.isEmpty) return;
        if (pts.length == 1) {
          canvas.drawCircle(pts.first, 3.5, dotPaint);
          return;
        }
        final path = Path()..moveTo(pts.first.dx, pts.first.dy);
        for (var i = 1; i < pts.length; i++) {
          final prev = pts[i - 1];
          final curr = pts[i];
          final mid = Offset((prev.dx + curr.dx) / 2, (prev.dy + curr.dy) / 2);
          path.quadraticBezierTo(prev.dx, prev.dy, mid.dx, mid.dy);
        }
        path.lineTo(pts.last.dx, pts.last.dy);
        canvas.drawPath(path, inkPaint);
      }

      for (final s in strokes) {
        drawSmooth(s);
      }
      drawSmooth(activeStroke);
    }
  }

  @override
  bool shouldRepaint(covariant _HandwritingPainter oldDelegate) => true;
}
