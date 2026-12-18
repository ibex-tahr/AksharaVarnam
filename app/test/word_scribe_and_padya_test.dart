import 'package:akshara_telugu/core/data/curriculum_repository.dart';
import 'package:akshara_telugu/features/handwriting/word_scribe_pad_screen.dart';
import 'package:akshara_telugu/features/padya/padya_ratnalu_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
      'WordScribePadView loads simple extracted words, supports whole-word & letter-by-letter drawing and checking',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1024, 1500);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final bundle = await tester.runAsync(() => CurriculumRepository().loadAll());
    expect(bundle, isNotNull);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: WordScribePadView(
            cards: bundle!.pictureWords,
            embedded: false,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // First priority simple word is పడవ (Boat)
    expect(find.text('పడవ'), findsWidgets);
    expect(find.text('Write Whole Word'), findsOneWidget);
    expect(find.text('Letter by Letter'), findsOneWidget);

    // Draw strokes on the Scribe Pad canvas
    final canvasCenter =
        tester.getCenter(find.byKey(const Key('telugu_handwriting_canvas')));
    final g1 = await tester.startGesture(canvasCenter + const Offset(-60, -15));
    await g1.moveBy(const Offset(50, 30));
    await g1.up();
    await tester.pump();
    expect(find.text('Strokes: 1'), findsOneWidget);

    // Switch to Letter-by-Letter mode -> targets first Akshara 'ప'
    await tester.tap(find.text('Letter by Letter'));
    await tester.pumpAndSettle();
    expect(find.textContaining('అక్షరం 1/3'), findsOneWidget);
  });

  testWidgets(
      'PadyaRatnaluScreen loads all 8 Yogi Vemana verses and highlights words while reciting/singing',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1024, 1500);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final bundle = await tester.runAsync(() => CurriculumRepository().loadAll());
    expect(bundle, isNotNull);
    expect(bundle!.padyaRatnalu.length, 8);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: PadyaRatnaluScreen(verses: bundle.padyaRatnalu),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Shows Verse 1 (గంగిగోవుపాలు) with circular artwork and all 4 poetic lines
    expect(find.byKey(const Key('padya_art_padya_01')), findsOneWidget);
    expect(find.text('గంగిగోవుపాలు'), findsWidgets);
    expect(find.text('గరిటెడైనను'), findsOneWidget);
    expect(find.text('పద్యం 1 / 8'), findsOneWidget);

    // Start Recite / Sing Poem -> enters active recitation with Stop button
    await tester.tap(find.byKey(const Key('padya_sing_btn')));
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.byKey(const Key('padya_stop_btn')), findsOneWidget);

    // Advance time to verify highlight ticker progresses cleanly, then stop
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.byKey(const Key('padya_stop_btn')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('padya_stop_btn')), findsNothing);

    // Start Word-by-Word mode and stop cleanly
    await tester.tap(find.byKey(const Key('padya_word_by_word_btn')));
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.byKey(const Key('padya_stop_btn')), findsOneWidget);
    await tester.tap(find.byKey(const Key('padya_stop_btn')));
    await tester.pumpAndSettle();
  });
}
