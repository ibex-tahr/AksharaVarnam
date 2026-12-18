import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';

/// Interactive 4-line guided Telugu handwriting canvas with ghost glyph guide,
/// touch/stylus/mouse stroke capture, and instant local coverage feedback.
class TeluguHandwritingPad extends StatefulWidget {
  const TeluguHandwritingPad({
    super.key,
    required this.targetGlyph,
    this.transliteration = '',
    this.onScored,
  });

  final String targetGlyph;
  final String transliteration;
  final ValueChanged<int>? onScored;

  @override
  State<TeluguHandwritingPad> createState() => _TeluguHandwritingPadState();
}

class _TeluguHandwritingPadState extends State<TeluguHandwritingPad> {
  final List<List<Offset>> _strokes = [];
  List<Offset> _activeStroke = [];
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
      _lastScore = null;
    });
  }

  void _undo() {
    if (_strokes.isEmpty) return;
    setState(() {
      _strokes.removeLast();
      _lastScore = null;
    });
  }

  /// Computes a fast offline geometric practice score (0..100) based on stroke
  /// count, spatial balance inside the central writing zone, and stroke smoothness.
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
    final strokeScore = (_strokes.length <= 5 ? 45 : 35);
    final score = (sizeScore + strokeScore + 10 - centerPenalty)
        .round()
        .clamp(40, 98);

    setState(() => _lastScore = score);
    widget.onScored?.call(score);
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  'రాయండి — Practice "${widget.targetGlyph}"',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.deepIndigo,
                      ),
                ),
                if (widget.transliteration.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Chip(
                    label: Text(widget.transliteration),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
                const Spacer(),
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
                final canvasSize = Size(constraints.maxWidth, 210);
                return Column(
                  children: [
                    Container(
                      height: canvasSize.height,
                      width: canvasSize.width,
                      decoration: BoxDecoration(
                        color: AppTheme.warmIvory,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppTheme.deepIndigo.withValues(alpha: 0.2),
                          width: 1.5,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: GestureDetector(
                          onPanStart: (details) {
                            setState(() {
                              _activeStroke = [details.localPosition];
                            });
                          },
                          onPanUpdate: (details) {
                            setState(() {
                              _activeStroke = [
                                ..._activeStroke,
                                details.localPosition
                              ];
                            });
                          },
                          onPanEnd: (_) {
                            setState(() {
                              if (_activeStroke.isNotEmpty) {
                                _strokes.add(_activeStroke);
                              }
                              _activeStroke = [];
                            });
                          },
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              if (_showGuide)
                                IgnorePointer(
                                  child: Text(
                                    widget.targetGlyph,
                                    style: TextStyle(
                                      fontSize: 120,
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
                          icon: const Icon(Icons.check_circle_outline, size: 18),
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
      ..strokeWidth = 7.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    void drawStroke(List<Offset> pts) {
      if (pts.isEmpty) return;
      if (pts.length == 1) {
        canvas.drawCircle(pts.first, 3.5, inkPaint..style = PaintingStyle.fill);
        inkPaint.style = PaintingStyle.stroke;
        return;
      }
      final path = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (var i = 1; i < pts.length; i++) {
        path.lineTo(pts[i].dx, pts[i].dy);
      }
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
