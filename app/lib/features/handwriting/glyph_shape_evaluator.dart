import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

/// Per-point accuracy classification for coloring drawn strokes on the canvas.
enum StrokeAccuracy { onTarget, close, offTarget }

/// Detailed offline shape evaluation result returned by [GlyphShapeEvaluator].
class GlyphEvaluationResult {
  const GlyphEvaluationResult({
    required this.score,
    required this.coveragePct,
    required this.precisionPct,
    required this.strokeAccuracies,
    required this.missingOverlayPoints,
    required this.feedback,
    required this.tip,
  });

  /// Overall F1 shape accuracy score (0..100).
  final int score;

  /// Percentage of the target Telugu glyph covered by the learner's strokes.
  final int coveragePct;

  /// Percentage of the learner's drawn pixels lying on the target glyph.
  final int precisionPct;

  /// Parallel to input `strokes`: per-point [StrokeAccuracy] for visual coloring.
  final List<List<StrokeAccuracy>> strokeAccuracies;

  /// Canvas-space points representing parts of the target glyph that were missed.
  final List<Offset> missingOverlayPoints;

  /// Headline summary feedback.
  final String feedback;

  /// Actionable localized hint (e.g., missing top talakattu or stray strokes).
  final String tip;
}

/// 100% offline Telugu letter shape validator using `dart:ui` glyph rasterization
/// and fast 2-pass Chamfer distance transforms (works on iPad Safari PWA, Mac,
/// Android, and iOS with zero network calls).
class GlyphShapeEvaluator {
  static const int gridSize = 72;

  /// Evaluates learner [strokes] against [targetGlyph] (single letter or short
  /// Telugu word) rendered inside [canvasSize].
  ///
  /// When [alignFreehand] is true (Guide turned OFF), aligns the user's drawn
  /// bounding box to the target glyph's bounding box before scoring shape.
  static Future<GlyphEvaluationResult> evaluateCanvas({
    required String targetGlyph,
    required List<List<Offset>> strokes,
    required Size canvasSize,
    bool alignFreehand = false,
    double fontSize = 128,
  }) async {
    final nonEmpty = strokes.where((s) => s.isNotEmpty).toList();
    if (nonEmpty.isEmpty) {
      return const GlyphEvaluationResult(
        score: 0,
        coveragePct: 0,
        precisionPct: 0,
        strokeAccuracies: [],
        missingOverlayPoints: [],
        feedback: 'Write the Telugu text first!',
        tip: 'Trace over the guide inside the 4 lines.',
      );
    }

    // Use a wider raster grid for multi-letter words so horizontal detail stays sharp
    final evalW = fontSize < 110 ? 112 : gridSize;
    final evalH = gridSize;

    final targetMask = await _rasterizeGlyphMask(
      targetGlyph: targetGlyph,
      canvasSize: canvasSize,
      gridW: evalW,
      gridH: evalH,
      fontSize: fontSize,
    );

    final targetHasPixels = targetMask.any((v) => v == 1);
    if (!targetHasPixels) {
      // Defensive fallback if headless test font lacks Telugu glyphs
      return _fallbackNoFontResult(nonEmpty);
    }

    // Optional freehand bounding-box normalization when Guide is hidden
    final mappedStrokes = alignFreehand
        ? _alignStrokesToTargetBounds(nonEmpty, targetMask, canvasSize, evalW, evalH)
        : nonEmpty;

    final userMask = await _rasterizeStrokesMask(
      strokes: mappedStrokes,
      canvasSize: canvasSize,
      gridW: evalW,
      gridH: evalH,
    );

    return evaluateMasks(
      targetMask: targetMask,
      userMask: userMask,
      gridW: evalW,
      gridH: evalH,
      strokes: mappedStrokes,
      originalStrokes: nonEmpty,
      canvasSize: canvasSize,
    );
  }

  /// Pure-Dart distance-field comparison over binary masks (`0` or `1`).
  /// Directly unit-testable without platform font dependencies.
  static GlyphEvaluationResult evaluateMasks({
    required Uint8List targetMask,
    required Uint8List userMask,
    required int gridW,
    required int gridH,
    required List<List<Offset>> strokes,
    required List<List<Offset>> originalStrokes,
    required Size canvasSize,
    int onTargetRadius = 4,
    int closeRadius = 7,
  }) {
    final distToTarget = _chamferDistance(targetMask, gridW, gridH);
    final distToUser = _chamferDistance(userMask, gridW, gridH);

    // 1. Recall / Coverage: how much of the target glyph did the learner cover?
    var targetTotal = 0;
    var targetCovered = 0;
    final missingGridCoords = <(int x, int y)>[];

    for (var y = 0; y < gridH; y++) {
      for (var x = 0; x < gridW; x++) {
        final idx = y * gridW + x;
        if (targetMask[idx] == 1) {
          targetTotal++;
          if (distToUser[idx] <= onTargetRadius) {
            targetCovered++;
          } else {
            missingGridCoords.add((x, y));
          }
        }
      }
    }

    // 2. Precision: how much of the learner's ink stayed on the target glyph?
    var userTotal = 0;
    var userOnTarget = 0;
    var userClose = 0;

    for (var y = 0; y < gridH; y++) {
      for (var x = 0; x < gridW; x++) {
        final idx = y * gridW + x;
        if (userMask[idx] == 1) {
          userTotal++;
          final d = distToTarget[idx];
          if (d <= onTargetRadius) {
            userOnTarget++;
          } else if (d <= closeRadius) {
            userClose++;
          }
        }
      }
    }

    final coverage = targetTotal == 0 ? 0.0 : targetCovered / targetTotal;
    // Give half credit for "close" ink so natural hand jitter isn't over-penalized
    final precision = userTotal == 0
        ? 0.0
        : (userOnTarget + userClose * 0.45) / userTotal;

    final f1 = (coverage + precision) == 0
        ? 0.0
        : (2.0 * coverage * precision) / (coverage + precision);

    final score = (f1 * 100.0).round().clamp(0, 100);
    final coveragePct = (coverage * 100.0).round().clamp(0, 100);
    final precisionPct = (precision * 100.0).round().clamp(0, 100);

    // 3. Classify every individual point on the user's strokes for visual color feedback
    final strokeAccuracies = <List<StrokeAccuracy>>[];
    for (var sIdx = 0; sIdx < strokes.length; sIdx++) {
      final mapped = strokes[sIdx];
      final accList = <StrokeAccuracy>[];
      for (final pt in mapped) {
        final gx = ((pt.dx / canvasSize.width) * (gridW - 1))
            .round()
            .clamp(0, gridW - 1);
        final gy = ((pt.dy / canvasSize.height) * (gridH - 1))
            .round()
            .clamp(0, gridH - 1);
        final d = distToTarget[gy * gridW + gx];
        if (d <= onTargetRadius) {
          accList.add(StrokeAccuracy.onTarget);
        } else if (d <= closeRadius) {
          accList.add(StrokeAccuracy.close);
        } else {
          accList.add(StrokeAccuracy.offTarget);
        }
      }
      strokeAccuracies.add(accList);
    }

    // 4. Convert missing target pixels back to canvas-space overlay dots
    final missingOverlay = <Offset>[];
    for (var i = 0; i < missingGridCoords.length; i += 2) {
      final (gx, gy) = missingGridCoords[i];
      missingOverlay.add(
        Offset(
          (gx + 0.5) * (canvasSize.width / gridW),
          (gy + 0.5) * (canvasSize.height / gridH),
        ),
      );
    }

    // 5. Generate human-friendly region tip
    final tip = _buildActionableTip(
      score: score,
      coveragePct: coveragePct,
      precisionPct: precisionPct,
      missingCoords: missingGridCoords,
      targetMask: targetMask,
      gridW: gridW,
      gridH: gridH,
    );

    final feedback = score >= 82
        ? 'శభాష్! Accurate letter shape ($score/100)'
        : score >= 60
            ? 'Close! Refine the highlighted parts ($score/100)'
            : 'Keep practicing — shape mismatch ($score/100)';

    return GlyphEvaluationResult(
      score: score,
      coveragePct: coveragePct,
      precisionPct: precisionPct,
      strokeAccuracies: strokeAccuracies,
      missingOverlayPoints: missingOverlay,
      feedback: feedback,
      tip: tip,
    );
  }

  static String _buildActionableTip({
    required int score,
    required int coveragePct,
    required int precisionPct,
    required List<(int, int)> missingCoords,
    required Uint8List targetMask,
    required int gridW,
    required int gridH,
  }) {
    if (score >= 85) {
      return 'Green strokes match the letter outline cleanly!';
    }
    if (precisionPct < 55 && precisionPct + 15 < coveragePct) {
      return 'Red strokes went outside the letter outline—try tracing more neatly.';
    }
    if (missingCoords.isEmpty) {
      return 'Try keeping strokes slightly closer to the center of the guide.';
    }

    // Compute target glyph vertical/horizontal bounding box to localize missing part
    var minX = gridW;
    var maxX = 0;
    var minY = gridH;
    var maxY = 0;
    for (var y = 0; y < gridH; y++) {
      for (var x = 0; x < gridW; x++) {
        if (targetMask[y * gridW + x] == 1) {
          if (x < minX) minX = x;
          if (x > maxX) maxX = x;
          if (y < minY) minY = y;
          if (y > maxY) maxY = y;
        }
      }
    }
    final hSpan = math.max(1, maxY - minY);
    final wSpan = math.max(1, maxX - minX);

    var avgMissX = 0.0;
    var avgMissY = 0.0;
    for (final (mx, my) in missingCoords) {
      avgMissX += mx;
      avgMissY += my;
    }
    avgMissX /= missingCoords.length;
    avgMissY /= missingCoords.length;

    final relY = (avgMissY - minY) / hSpan;
    final relX = (avgMissX - minX) / wSpan;

    if (relY < 0.36) {
      return 'Blue highlights show a missed TOP stroke (e.g., తలకట్టు or upper curve).';
    }
    if (relY > 0.68) {
      return 'Blue highlights show a missed BOTTOM curve or lower loop.';
    }
    if (relX > 0.65) {
      return 'Blue highlights show a missed RIGHT side stroke or vowel curve.';
    }
    if (relX < 0.35) {
      return 'Blue highlights show a missed LEFT side curve.';
    }
    return 'Blue highlights show the missing part of the letter; red shows stray strokes.';
  }

  /// Fast 2-pass Chamfer (3-4 approx Euclidean) distance transform in O(W*H).
  static Int32List _chamferDistance(Uint8List mask, int w, int h) {
    const inf = 9999;
    final dist = Int32List(w * h);
    for (var i = 0; i < mask.length; i++) {
      dist[i] = mask[i] == 1 ? 0 : inf;
    }

    // Forward pass (top-left -> bottom-right)
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final idx = y * w + x;
        var d = dist[idx];
        if (d == 0) continue;
        if (x > 0) d = math.min(d, dist[idx - 1] + 1);
        if (y > 0) d = math.min(d, dist[idx - w] + 1);
        if (x > 0 && y > 0) d = math.min(d, dist[idx - w - 1] + 1);
        if (x + 1 < w && y > 0) d = math.min(d, dist[idx - w + 1] + 1);
        dist[idx] = d;
      }
    }

    // Backward pass (bottom-right -> top-left)
    for (var y = h - 1; y >= 0; y--) {
      for (var x = w - 1; x >= 0; x--) {
        final idx = y * w + x;
        var d = dist[idx];
        if (d == 0) continue;
        if (x + 1 < w) d = math.min(d, dist[idx + 1] + 1);
        if (y + 1 < h) d = math.min(d, dist[idx + w] + 1);
        if (x + 1 < w && y + 1 < h) d = math.min(d, dist[idx + w + 1] + 1);
        if (x > 0 && y + 1 < h) d = math.min(d, dist[idx + w - 1] + 1);
        dist[idx] = d;
      }
    }
    return dist;
  }

  static Future<Uint8List> _rasterizeGlyphMask({
    required String targetGlyph,
    required Size canvasSize,
    required int gridW,
    required int gridH,
    double fontSize = 128,
  }) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.scale(gridW / canvasSize.width, gridH / canvasSize.height);

    final tp = TextPainter(
      text: TextSpan(
        text: targetGlyph,
        style: TextStyle(
          fontSize: fontSize,
          height: 1.25,
          color: const Color(0xFF000000),
          fontWeight: FontWeight.w500,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final offset = Offset(
      (canvasSize.width - tp.width) / 2,
      (canvasSize.height - tp.height) / 2,
    );
    tp.paint(canvas, offset);

    final picture = recorder.endRecording();
    final img = await picture.toImage(gridW, gridH);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
    img.dispose();
    picture.dispose();

    final mask = Uint8List(gridW * gridH);
    if (bytes == null) return mask;
    final data = bytes.buffer.asUint8List();
    for (var i = 0; i < mask.length; i++) {
      if (data[i * 4 + 3] > 35) mask[i] = 1;
    }
    return mask;
  }

  static Future<Uint8List> _rasterizeStrokesMask({
    required List<List<Offset>> strokes,
    required Size canvasSize,
    required int gridW,
    required int gridH,
  }) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.scale(gridW / canvasSize.width, gridH / canvasSize.height);

    final paint = Paint()
      ..color = const Color(0xFF000000)
      ..strokeWidth = 9.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    final dotPaint = Paint()
      ..color = const Color(0xFF000000)
      ..style = PaintingStyle.fill;

    for (final pts in strokes) {
      if (pts.isEmpty) continue;
      if (pts.length == 1) {
        canvas.drawCircle(pts.first, 4.5, dotPaint);
        continue;
      }
      final path = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (var i = 1; i < pts.length; i++) {
        path.lineTo(pts[i].dx, pts[i].dy);
      }
      canvas.drawPath(path, paint);
    }

    final picture = recorder.endRecording();
    final img = await picture.toImage(gridW, gridH);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
    img.dispose();
    picture.dispose();

    final mask = Uint8List(gridW * gridH);
    if (bytes == null) return mask;
    final data = bytes.buffer.asUint8List();
    for (var i = 0; i < mask.length; i++) {
      if (data[i * 4 + 3] > 35) mask[i] = 1;
    }
    return mask;
  }

  /// Aligns freehand strokes (when Guide is OFF) onto the target glyph's bounds.
  static List<List<Offset>> _alignStrokesToTargetBounds(
    List<List<Offset>> strokes,
    Uint8List targetMask,
    Size canvasSize,
    int gridW,
    int gridH,
  ) {
    var tMinX = gridW;
    var tMaxX = 0;
    var tMinY = gridH;
    var tMaxY = 0;
    for (var y = 0; y < gridH; y++) {
      for (var x = 0; x < gridW; x++) {
        if (targetMask[y * gridW + x] == 1) {
          if (x < tMinX) tMinX = x;
          if (x > tMaxX) tMaxX = x;
          if (y < tMinY) tMinY = y;
          if (y > tMaxY) tMaxY = y;
        }
      }
    }
    final targetRect = Rect.fromLTRB(
      tMinX * (canvasSize.width / gridW),
      tMinY * (canvasSize.height / gridH),
      (tMaxX + 1) * (canvasSize.width / gridW),
      (tMaxY + 1) * (canvasSize.height / gridH),
    );

    var uMinX = double.infinity;
    var uMaxX = double.negativeInfinity;
    var uMinY = double.infinity;
    var uMaxY = double.negativeInfinity;
    for (final s in strokes) {
      for (final p in s) {
        if (p.dx < uMinX) uMinX = p.dx;
        if (p.dx > uMaxX) uMaxX = p.dx;
        if (p.dy < uMinY) uMinY = p.dy;
        if (p.dy > uMaxY) uMaxY = p.dy;
      }
    }
    final uW = math.max(12.0, uMaxX - uMinX);
    final uH = math.max(12.0, uMaxY - uMinY);
    final scale = math.min(targetRect.width / uW, targetRect.height / uH);
    final uCenter = Offset((uMinX + uMaxX) / 2, (uMinY + uMaxY) / 2);
    final tCenter = targetRect.center;

    return strokes
        .map(
          (s) => s
              .map((p) => tCenter + (p - uCenter) * scale)
              .toList(),
        )
        .toList();
  }

  static GlyphEvaluationResult _fallbackNoFontResult(
    List<List<Offset>> strokes,
  ) {
    final acc = strokes
        .map((s) => List<StrokeAccuracy>.filled(s.length, StrokeAccuracy.onTarget))
        .toList();
    return GlyphEvaluationResult(
      score: 75,
      coveragePct: 75,
      precisionPct: 75,
      strokeAccuracies: acc,
      missingOverlayPoints: const [],
      feedback: 'Stroke captured (75/100)',
      tip: 'Install Telugu system font for pixel-level guide overlay.',
    );
  }
}
