import 'dart:typed_data';

import 'package:akshara_telugu/features/handwriting/glyph_shape_evaluator.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Uint8List _makeMask(int w, int h, bool Function(int x, int y) predicate) {
  final mask = Uint8List(w * h);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      if (predicate(x, y)) mask[y * w + x] = 1;
    }
  }
  return mask;
}

void main() {
  const w = 60;
  const h = 60;
  const canvasSize = Size(300, 230);

  // Synthetic letter shape with a bottom U-curve + top talakattu bar
  final targetMask = _makeMask(w, h, (x, y) {
    final topBar = (y >= 10 && y <= 14 && x >= 22 && x <= 38);
    final bottomU = (y >= 34 && y <= 46 && x >= 18 && x <= 42) &&
        !(y <= 42 && x >= 23 && x <= 37);
    return topBar || bottomU;
  });

  group('GlyphShapeEvaluator.evaluateMasks (100% offline)', () {
    test('scores an accurate trace high with green on-target strokes and no missing parts', () {
      final strokePts = <Offset>[
        Offset(25 * canvasSize.width / w, 12 * canvasSize.height / h),
        Offset(35 * canvasSize.width / w, 12 * canvasSize.height / h),
        Offset(20 * canvasSize.width / w, 40 * canvasSize.height / h),
        Offset(30 * canvasSize.width / w, 44 * canvasSize.height / h),
        Offset(40 * canvasSize.width / w, 40 * canvasSize.height / h),
      ];

      final res = GlyphShapeEvaluator.evaluateMasks(
        targetMask: targetMask,
        userMask: Uint8List.fromList(targetMask),
        gridW: w,
        gridH: h,
        strokes: [strokePts],
        originalStrokes: [strokePts],
        canvasSize: canvasSize,
      );

      expect(res.score, greaterThanOrEqualTo(95));
      expect(res.coveragePct, 100);
      expect(res.precisionPct, 100);
      expect(res.missingOverlayPoints, isEmpty);
      expect(
        res.strokeAccuracies.first.every((a) => a == StrokeAccuracy.onTarget),
        isTrue,
      );
    });

    test('detects missing top stroke (e.g. forgotten talakattu) and emits TOP tip', () {
      // Learner draws ONLY the bottom U-curve and forgets the top bar
      final bottomOnly = _makeMask(w, h, (x, y) {
        return (y >= 34 && y <= 46 && x >= 18 && x <= 42) &&
            !(y <= 42 && x >= 23 && x <= 37);
      });
      final bottomStroke = [
        Offset(20 * canvasSize.width / w, 40 * canvasSize.height / h),
        Offset(30 * canvasSize.width / w, 44 * canvasSize.height / h),
        Offset(40 * canvasSize.width / w, 40 * canvasSize.height / h),
      ];

      final res = GlyphShapeEvaluator.evaluateMasks(
        targetMask: targetMask,
        userMask: bottomOnly,
        gridW: w,
        gridH: h,
        strokes: [bottomStroke],
        originalStrokes: [bottomStroke],
        canvasSize: canvasSize,
      );

      expect(res.precisionPct, greaterThanOrEqualTo(90));
      expect(res.coveragePct, lessThan(85));
      expect(res.missingOverlayPoints, isNotEmpty);
      expect(res.tip, contains('TOP'));
    });

    test('rejects full-canvas scribble with low precision and red off-target points', () {
      final scribbleMask = _makeMask(w, h, (x, y) => true);
      final strayStroke = [
        const Offset(5, 5), // top-left corner far away from glyph
        Offset(canvasSize.width - 5, canvasSize.height - 5),
      ];

      final res = GlyphShapeEvaluator.evaluateMasks(
        targetMask: targetMask,
        userMask: scribbleMask,
        gridW: w,
        gridH: h,
        strokes: [strayStroke],
        originalStrokes: [strayStroke],
        canvasSize: canvasSize,
      );

      expect(res.precisionPct, lessThan(50));
      expect(res.score, lessThan(65));
      expect(
        res.strokeAccuracies.first.every((a) => a == StrokeAccuracy.offTarget),
        isTrue,
      );
    });
  });
}
