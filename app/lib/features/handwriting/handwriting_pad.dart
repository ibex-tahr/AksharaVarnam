import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';

/// Interactive 4-line guided Telugu handwriting canvas with ghost glyph guide,
/// multi-stroke touch/Apple Pencil/mouse capture, and instant proportion scoring.
///
/// Uses raw [Listener] pointer tracking + [EagerGestureRecognizer] so lifting
/// and drawing multiple strokes (e.g., base curve + talakattu + vowel marks)
/// works smoothly inside scrollable views on iPadOS Safari, Mac, and mobile.
class TeluguHandwritingPad extends StatefulWidget {
  const TeluguHandwritingPad({
    super.key,
    required this.targetGlyph,
    this.transliteration = '',
    this.onScored,
    this.onDrawingChanged,
  });

  final String targetGlyph;
  final String transliteration;
  final ValueChanged<int>? onScored;
  final ValueChanged<bool>? onDrawingChanged;

  @override
  State<TeluguHandwritingPad> createState() => _TeluguHandwritingPadState();
}

class _TeluguHandwritingPadState extends State<TeluguHandwritingPad> {
  final List<List<Offset>> _strokes = [];
  List<Offset> _activeStroke = [];
  int? _activePointerId;
  bool _showGuide = true;
  int? _lastScore;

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
      _lastScore = null;
    });
    widget.onDrawingChanged?.call(false);
  }

  void _undo() {
    if (_strokes.isEmpty) return;
    setState(() {
      _strokes.removeLast();
      _lastScore = null;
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
      _lastScore = null;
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

  /// Computes a fast offline geometric practice score (0..100) based on stroke
  /// count, spatial balance inside the central writing zone, and stroke coverage.
  void _evaluateDrawing(Size canvasSize) {
    final allPoints = [
      for (final s in _strokes) ...s,
    ];
    if (allPoints.length < 10) {
      setState(() => _lastScore = 35);
      widget.onScored?.call(35);
      return;
    }

    var minX = double.infinity;
    var maxX = double.negativeInfinity;
    var minY = double.infinity;
    var maxY = double.negativeInfinity;
    for (final p in allPoints) {
      if (p.dx < minX) minX = p.dx;
      if (p.dx > maxX) maxX = p.dx;
      if (p.dy < minY) minY = p.dy;
      if (p.dy > maxY) maxY = p.dy;
    }

    final widthRatio = ((maxX - minX) / canvasSize.width).clamp(0.0, 1.0);
    final heightRatio = ((maxY - minY) / canvasSize.height).clamp(0.0, 1.0);
    final centerX = ((minX + maxX) / 2) / canvasSize.width;
    final centerY = ((minY + maxY) / 2) / canvasSize.height;

    final sizeScore = (widthRatio >= 0.18 && heightRatio >= 0.25) ? 45 : 25;
    final centerPenalty = ((centerX - 0.5).abs() + (centerY - 0.5).abs()) * 45;
    final strokeScore = (_strokes.length <= 6 ? 45 : 35);
    final score = (sizeScore + strokeScore + 10 - centerPenalty)
        .round()
        .clamp(40, 98);

    setState(() => _lastScore = score);
    widget.onScored?.call(score);
  }

  @override
  Widget build(BuildContext context) {
    final totalStrokes = _strokes.length + (_activeStroke.isNotEmpty ? 1 : 0);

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
                  onSelected: (v) => setState(() => _showGuide = v),
                ),
              ],
            ),
            const SizedBox(height: 10),
            LayoutBuilder(
              builder: (context, constraints) {
                final canvasSize = Size(constraints.maxWidth, 230);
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
                                        fontSize: 128,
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
                          onPressed: _strokes.isEmpty
                              ? null
                              : () => _evaluateDrawing(canvasSize),
                          icon:
                              const Icon(Icons.check_circle_outline, size: 18),
                          label: const Text('Check Stroke'),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
            if (_lastScore != null) ...[
              const SizedBox(height: 10),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: (_lastScore! >= 75
                          ? AppTheme.leafGreen
                          : AppTheme.turmeric)
                      .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Icon(
                      _lastScore! >= 75 ? Icons.star : Icons.tips_and_updates,
                      color: _lastScore! >= 75
                          ? AppTheme.leafGreen
                          : AppTheme.terracotta,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _lastScore! >= 75
                            ? 'Great proportion! Local Stroke Score: $_lastScore/100'
                            : 'Keep practicing inside the center lines! Score: $_lastScore/100',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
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

class _HandwritingPainter extends CustomPainter {
  _HandwritingPainter({required this.strokes, required this.activeStroke});

  final List<List<Offset>> strokes;
  final List<Offset> activeStroke;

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

    final inkPaint = Paint()
      ..color = AppTheme.terracotta
      ..strokeWidth = 6.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    final dotPaint = Paint()
      ..color = AppTheme.terracotta
      ..style = PaintingStyle.fill;

    void drawStroke(List<Offset> pts) {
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
      drawStroke(s);
    }
    drawStroke(activeStroke);
  }

  @override
  bool shouldRepaint(covariant _HandwritingPainter oldDelegate) => true;
}
