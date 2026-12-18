import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';

enum AnnotationTool { pen, highlighter, box, arrow }

extension AnnotationToolX on AnnotationTool {
  String get label => switch (this) {
        AnnotationTool.pen => 'Draw',
        AnnotationTool.highlighter => 'Highlight',
        AnnotationTool.box => 'Box',
        AnnotationTool.arrow => 'Arrow',
      };

  IconData get icon => switch (this) {
        AnnotationTool.pen => Icons.edit_outlined,
        AnnotationTool.highlighter => Icons.brush_outlined,
        AnnotationTool.box => Icons.crop_square,
        AnnotationTool.arrow => Icons.north_east,
      };
}

/// Single drawn annotation stored in normalized (0..1) coordinates relative to
/// the canvas surface so annotations stay aligned across resizes & PNG export.
class AnnotationStroke {
  const AnnotationStroke({
    required this.tool,
    required this.color,
    required this.widthFraction,
    required this.points,
  });

  final AnnotationTool tool;
  final Color color;
  final double widthFraction; // stroke width relative to canvas width
  final List<Offset> points; // normalized 0..1 coordinates
}

/// Controller for [AnnotatedScreenshotCanvas] supporting multi-stroke undo,
/// background image swapping (app screenshot / camera photo), and composite
/// PNG export.
class AnnotationCanvasController extends ChangeNotifier {
  final List<AnnotationStroke> _strokes = [];
  AnnotationStroke? _activeStroke;
  ui.Image? _backgroundImage;

  List<AnnotationStroke> get strokes => List.unmodifiable(_strokes);
  AnnotationStroke? get activeStroke => _activeStroke;
  ui.Image? get backgroundImage => _backgroundImage;
  int get strokeCount => _strokes.length;
  bool get hasAnnotations => _strokes.isNotEmpty;

  Future<void> setBackgroundBytes(Uint8List? bytes) async {
    _backgroundImage?.dispose();
    _backgroundImage = null;
    if (bytes != null && bytes.isNotEmpty) {
      try {
        final codec = await ui.instantiateImageCodec(bytes);
        final frame = await codec.getNextFrame();
        _backgroundImage = frame.image;
      } catch (e) {
        debugPrint('Failed to decode capture image: $e');
      }
    }
    notifyListeners();
  }

  void beginStroke({
    required AnnotationTool tool,
    required Color color,
    required double widthFraction,
    required Offset normalizedPoint,
  }) {
    _activeStroke = AnnotationStroke(
      tool: tool,
      color: color,
      widthFraction: widthFraction,
      points: [normalizedPoint],
    );
    notifyListeners();
  }

  void appendPoint(Offset normalizedPoint) {
    final active = _activeStroke;
    if (active == null) return;
    if (active.tool == AnnotationTool.box ||
        active.tool == AnnotationTool.arrow) {
      // Shape tools only keep start and current end point.
      _activeStroke = AnnotationStroke(
        tool: active.tool,
        color: active.color,
        widthFraction: active.widthFraction,
        points: [active.points.first, normalizedPoint],
      );
    } else {
      final pts = List<Offset>.from(active.points)..add(normalizedPoint);
      _activeStroke = AnnotationStroke(
        tool: active.tool,
        color: active.color,
        widthFraction: active.widthFraction,
        points: pts,
      );
    }
    notifyListeners();
  }

  void endStroke() {
    final active = _activeStroke;
    if (active != null && active.points.isNotEmpty) {
      _strokes.add(active);
    }
    _activeStroke = null;
    notifyListeners();
  }

  void undo() {
    if (_strokes.isEmpty) return;
    _strokes.removeLast();
    notifyListeners();
  }

  void clearAnnotations() {
    if (_strokes.isEmpty && _activeStroke == null) return;
    _strokes.clear();
    _activeStroke = null;
    notifyListeners();
  }

  /// Renders the captured screenshot/photo AND all user annotations into a
  /// single composite PNG ready for email attachment or sharing.
  Future<Uint8List?> exportCompositePng({double maxWidth = 1080}) async {
    final bg = _backgroundImage;
    double outW = 900;
    double outH = 640;
    if (bg != null) {
      final aspect = bg.width / math.max(1, bg.height);
      outW = math.min(maxWidth, bg.width.toDouble());
      outH = math.max(240, outW / aspect);
    }

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder, Rect.fromLTWH(0, 0, outW, outH));

    // Parchment base background
    canvas.drawRect(
      Rect.fromLTWH(0, 0, outW, outH),
      Paint()..color = AppTheme.warmIvory,
    );

    if (bg != null) {
      final src =
          Rect.fromLTWH(0, 0, bg.width.toDouble(), bg.height.toDouble());
      final dst = Rect.fromLTWH(0, 0, outW, outH);
      canvas.drawImageRect(
        bg,
        src,
        dst,
        Paint()..filterQuality = FilterQuality.high,
      );
    }

    final canvasSize = Size(outW, outH);
    for (final s in _strokes) {
      _paintStroke(canvas, canvasSize, s);
    }
    if (_activeStroke != null) {
      _paintStroke(canvas, canvasSize, _activeStroke!);
    }

    final picture = recorder.endRecording();
    final img = await picture.toImage(outW.round(), outH.round());
    final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
    img.dispose();
    picture.dispose();
    return byteData?.buffer.asUint8List();
  }

  @override
  void dispose() {
    _backgroundImage?.dispose();
    super.dispose();
  }
}

void _paintStroke(Canvas canvas, Size size, AnnotationStroke stroke) {
  if (stroke.points.isEmpty) return;

  final strokeW = math.max(2.0, stroke.widthFraction * size.width);
  final scaled = stroke.points
      .map((p) => Offset(p.dx * size.width, p.dy * size.height))
      .toList();

  switch (stroke.tool) {
    case AnnotationTool.pen:
      final paint = Paint()
        ..color = stroke.color
        ..strokeWidth = strokeW
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;
      if (scaled.length == 1) {
        canvas.drawCircle(
          scaled.first,
          strokeW * 0.55,
          Paint()..color = stroke.color,
        );
      } else {
        final path = Path()..moveTo(scaled.first.dx, scaled.first.dy);
        for (var i = 1; i < scaled.length; i++) {
          path.lineTo(scaled[i].dx, scaled[i].dy);
        }
        canvas.drawPath(path, paint);
      }
      break;

    case AnnotationTool.highlighter:
      final paint = Paint()
        ..color = stroke.color.withValues(alpha: 0.34)
        ..strokeWidth = strokeW * 3.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;
      if (scaled.length == 1) {
        canvas.drawCircle(
          scaled.first,
          strokeW * 1.6,
          Paint()..color = stroke.color.withValues(alpha: 0.34),
        );
      } else {
        final path = Path()..moveTo(scaled.first.dx, scaled.first.dy);
        for (var i = 1; i < scaled.length; i++) {
          path.lineTo(scaled[i].dx, scaled[i].dy);
        }
        canvas.drawPath(path, paint);
      }
      break;

    case AnnotationTool.box:
      if (scaled.length < 2) return;
      final rect = Rect.fromPoints(scaled.first, scaled.last);
      canvas.drawRect(
        rect,
        Paint()..color = stroke.color.withValues(alpha: 0.12),
      );
      canvas.drawRect(
        rect,
        Paint()
          ..color = stroke.color
          ..strokeWidth = strokeW
          ..style = PaintingStyle.stroke,
      );
      break;

    case AnnotationTool.arrow:
      if (scaled.length < 2) return;
      final start = scaled.first;
      final end = scaled.last;
      final paint = Paint()
        ..color = stroke.color
        ..strokeWidth = strokeW
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;
      canvas.drawLine(start, end, paint);

      final angle = math.atan2(end.dy - start.dy, end.dx - start.dx);
      final headLen = math.max(14.0, strokeW * 3.8);
      const spread = 0.52;
      final p1 = Offset(
        end.dx - headLen * math.cos(angle - spread),
        end.dy - headLen * math.sin(angle - spread),
      );
      final p2 = Offset(
        end.dx - headLen * math.cos(angle + spread),
        end.dy - headLen * math.sin(angle + spread),
      );
      canvas.drawLine(end, p1, paint);
      canvas.drawLine(end, p2, paint);
      break;
  }
}

/// Interactive screenshot / photo annotation canvas safe inside scrollable
/// sheets on iPadOS Safari (Apple Pencil, touch, and mouse).
class AnnotatedScreenshotCanvas extends StatefulWidget {
  const AnnotatedScreenshotCanvas({
    super.key,
    required this.controller,
    this.onDrawingChanged,
  });

  final AnnotationCanvasController controller;
  final ValueChanged<bool>? onDrawingChanged;

  @override
  State<AnnotatedScreenshotCanvas> createState() =>
      _AnnotatedScreenshotCanvasState();
}

class _AnnotatedScreenshotCanvasState extends State<AnnotatedScreenshotCanvas> {
  static const List<Color> _palette = [
    Color(0xFFE53935), // Red (highlight problem)
    Color(0xFFF59E0B), // Amber (highlight area)
    Color(0xFF2E7D32), // Leaf Green (suggest content)
    Color(0xFF1565C0), // Blue
    Color(0xFF1E2749), // Deep Indigo
    Color(0xFFFFFFFF), // White
  ];

  AnnotationTool _tool = AnnotationTool.pen;
  Color _color = const Color(0xFFE53935);
  double _strokeWidthPx = 5.0;
  int? _activePointerId;

  Offset _normalize(Offset local, Size boxSize) {
    final nx = (local.dx / math.max(1.0, boxSize.width)).clamp(0.0, 1.0);
    final ny = (local.dy / math.max(1.0, boxSize.height)).clamp(0.0, 1.0);
    return Offset(nx, ny);
  }

  void _handleDown(PointerDownEvent event, Size boxSize) {
    if (_activePointerId != null) return;
    _activePointerId = event.pointer;
    widget.onDrawingChanged?.call(true);
    widget.controller.beginStroke(
      tool: _tool,
      color: _color,
      widthFraction: _strokeWidthPx / math.max(1.0, boxSize.width),
      normalizedPoint: _normalize(event.localPosition, boxSize),
    );
  }

  void _handleMove(PointerMoveEvent event, Size boxSize) {
    if (_activePointerId != event.pointer) return;
    widget.controller.appendPoint(_normalize(event.localPosition, boxSize));
  }

  void _handleUp(int pointer) {
    if (_activePointerId != pointer) return;
    _activePointerId = null;
    widget.controller.endStroke();
    widget.onDrawingChanged?.call(false);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final bg = widget.controller.backgroundImage;
        final aspect = bg != null
            ? (bg.width / math.max(1, bg.height)).clamp(0.45, 2.0)
            : 1.35;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Tool selector + Undo/Clear bar
            Wrap(
              spacing: 6,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ...AnnotationTool.values.map(
                  (t) => ChoiceChip(
                    avatar: Icon(t.icon, size: 16),
                    label: Text(t.label, style: const TextStyle(fontSize: 12)),
                    visualDensity: VisualDensity.compact,
                    selected: _tool == t,
                    onSelected: (_) => setState(() => _tool = t),
                  ),
                ),
                const SizedBox(width: 4),
                OutlinedButton.icon(
                  onPressed: widget.controller.hasAnnotations
                      ? widget.controller.undo
                      : null,
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  icon: const Icon(Icons.undo, size: 16),
                  label: const Text('Undo', style: TextStyle(fontSize: 12)),
                ),
                OutlinedButton.icon(
                  onPressed: widget.controller.hasAnnotations
                      ? widget.controller.clearAnnotations
                      : null,
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  icon: const Icon(Icons.delete_outline, size: 16),
                  label: const Text('Clear', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Color swatches + Stroke thickness + Mark counter
            Row(
              children: [
                ..._palette.map((c) {
                  final selected = _color == c;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: GestureDetector(
                      onTap: () => setState(() => _color = c),
                      child: Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          color: c,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: selected
                                ? AppTheme.deepIndigo
                                : Colors.grey.shade400,
                            width: selected ? 3 : 1.2,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
                const Spacer(),
                SegmentedButton<double>(
                  showSelectedIcon: false,
                  style: const ButtonStyle(
                    visualDensity: VisualDensity.compact,
                  ),
                  segments: const [
                    ButtonSegment(value: 3.0, label: Text('S')),
                    ButtonSegment(value: 5.0, label: Text('M')),
                    ButtonSegment(value: 9.0, label: Text('L')),
                  ],
                  selected: {_strokeWidthPx},
                  onSelectionChanged: (v) =>
                      setState(() => _strokeWidthPx = v.first),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Interactive Annotation Surface
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 420),
              child: AspectRatio(
                aspectRatio: aspect,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final boxSize =
                        Size(constraints.maxWidth, constraints.maxHeight);
                    return Container(
                      key: const Key('feedback_annotation_canvas'),
                      decoration: BoxDecoration(
                        color: AppTheme.warmIvory,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppTheme.deepIndigo.withValues(alpha: 0.35),
                          width: 1.8,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.06),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: RawGestureDetector(
                          behavior: HitTestBehavior.opaque,
                          gestures: <Type, GestureRecognizerFactory>{
                            EagerGestureRecognizer:
                                GestureRecognizerFactoryWithHandlers<
                                    EagerGestureRecognizer>(
                              () => EagerGestureRecognizer(),
                              (EagerGestureRecognizer instance) {},
                            ),
                          },
                          child: Listener(
                            behavior: HitTestBehavior.opaque,
                            onPointerDown: (e) => _handleDown(e, boxSize),
                            onPointerMove: (e) => _handleMove(e, boxSize),
                            onPointerUp: (e) => _handleUp(e.pointer),
                            onPointerCancel: (e) => _handleUp(e.pointer),
                            child: CustomPaint(
                              size: boxSize,
                              painter: _AnnotationCanvasPainter(
                                background: bg,
                                strokes: widget.controller.strokes,
                                activeStroke: widget.controller.activeStroke,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  bg != null
                      ? 'Draw, box, or point to highlight the exact area'
                      : 'Blank sketchpad (or snap/upload a photo above)',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                ),
                Text(
                  'Marks: ${widget.controller.strokeCount}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.deepIndigo,
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _AnnotationCanvasPainter extends CustomPainter {
  const _AnnotationCanvasPainter({
    required this.background,
    required this.strokes,
    required this.activeStroke,
  });

  final ui.Image? background;
  final List<AnnotationStroke> strokes;
  final AnnotationStroke? activeStroke;

  @override
  void paint(Canvas canvas, Size size) {
    final bg = background;
    if (bg != null) {
      final src =
          Rect.fromLTWH(0, 0, bg.width.toDouble(), bg.height.toDouble());
      final dst = Rect.fromLTWH(0, 0, size.width, size.height);
      canvas.drawImageRect(
        bg,
        src,
        dst,
        Paint()..filterQuality = FilterQuality.medium,
      );
    } else {
      // Subtle grid for blank sketchpad mode
      final gridPaint = Paint()
        ..color = AppTheme.deepIndigo.withValues(alpha: 0.08)
        ..strokeWidth = 1;
      for (double x = 24; x < size.width; x += 24) {
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
      }
      for (double y = 24; y < size.height; y += 24) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
      }
    }

    for (final s in strokes) {
      _paintStroke(canvas, size, s);
    }
    if (activeStroke != null) {
      _paintStroke(canvas, size, activeStroke!);
    }
  }

  @override
  bool shouldRepaint(covariant _AnnotationCanvasPainter oldDelegate) => true;
}
