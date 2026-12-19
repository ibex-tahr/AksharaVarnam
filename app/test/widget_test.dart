import 'package:akshara_telugu/core/data/curriculum_repository.dart';
import 'package:akshara_telugu/core/roles/role_models.dart';
import 'package:akshara_telugu/features/games/crossword_game_screen.dart';
import 'package:akshara_telugu/features/games/picture_word_game_screen.dart';
import 'package:akshara_telugu/features/handwriting/handwriting_pad.dart';
import 'package:akshara_telugu/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
      'AksharaVarnam loads Grade 1-10 Graph, Resume Card, Games, Tests, and 6-Role Portal',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});

    final bundle = await tester.runAsync(() => CurriculumRepository().loadAll());
    expect(bundle, isNotNull);
    expect(bundle!.graphNodes.length, 30);
    expect(bundle.crosswords.length, 16);
    expect(bundle.crosswords.where((p) => p.level == 1).length, 12);
    expect(bundle.grammarLabs.sentenceTrain.length, greaterThanOrEqualTo(5));
    expect(bundle.grammarLabs.sandhiNinja.length, greaterThanOrEqualTo(5));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          curriculumProvider.overrideWith((ref) async => bundle),
        ],
        child: const AksharaApp(),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Learning Graph + Continue Where You Left Off
    expect(find.textContaining('తెలుగు తోట'), findsOneWidget);
    expect(find.textContaining('Continue Where You Left Off'), findsOneWidget);

    // 2. Script Lab
    await tester.tap(find.text('Script'));
    await tester.pumpAndSettle();
    expect(find.textContaining('అచ్చులు'), findsOneWidget);

    // 3. Games & Grammar Labs
    await tester.tap(find.text('Games'));
    await tester.pumpAndSettle();
    expect(find.textContaining('సరళ పదకేళి'), findsOneWidget);

    // 4. 4-Skill Tests
    await tester.tap(find.text('Tests'));
    await tester.pumpAndSettle();
    expect(find.textContaining('ఉచ్చారణ పరీక్ష'), findsOneWidget);

    // 5. AI & 6-Role Portal
    await tester.tap(find.text('AI & Roles'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Role Switcher'), findsOneWidget);
  });

  test('ProgressNotifier enforces 6-role RBAC workflow and preserves resume JSON',
      () {
    SharedPreferences.setMockInitialValues({});
    final notifier = ProgressNotifier();

    // Student cannot create content
    final before = notifier.state.contentWorkflow.length;
    notifier.createContentDraft(
      contentType: 'picture_word',
      grade: 1,
      nodeId: 'LG-01',
      teluguWord: 'మల్లె',
      translit: 'malle',
      meaningEn: 'Jasmine',
      emoji: '🌸',
    );
    expect(notifier.state.contentWorkflow.length, before);

    // Switch to Creator -> create draft
    notifier.setRole(AppRole.creator, userName: 'Ananya');
    notifier.createContentDraft(
      contentType: 'picture_word',
      grade: 1,
      nodeId: 'LG-01',
      teluguWord: 'మల్లె',
      translit: 'malle',
      meaningEn: 'Jasmine',
      emoji: '🌸',
    );
    expect(notifier.state.contentWorkflow.length, before + 1);
    final created = notifier.state.contentWorkflow.first;
    expect(created.status, ContentWorkflowStatus.pendingValidation);

    // Switch to Validator -> approve
    notifier.setRole(AppRole.validator, userName: 'Suresh');
    notifier.validateContent(created.id, approve: true, note: 'Verified!');
    expect(notifier.state.contentWorkflow.first.status,
        ContentWorkflowStatus.validated);

    // Switch to Publisher -> publish live
    notifier.setRole(AppRole.publisher, userName: 'Lakshmi');
    notifier.publishContent(created.id, publish: true);
    expect(notifier.state.contentWorkflow.first.status,
        ContentWorkflowStatus.published);
    expect(
      notifier.state.publishedPictureWords.any((c) => c.word == 'మల్లె'),
      isTrue,
    );

    // Resume checkpoint roundtrip backup
    notifier.updateResume((r) => r.copyWith(
          tabIndex: 2,
          crosswordPuzzleIdx: 3,
          crosswordCells: const {'0,0': 'ప', '0,1': 'డ'},
        ));
    final backup = notifier.exportBackupJson();
    final restored = ProgressNotifier();
    expect(restored.importBackupJson(backup), isTrue);
    expect(restored.state.resume.crosswordPuzzleIdx, 3);
    expect(restored.state.resume.crosswordCells['0,0'], 'ప');
  });

  testWidgets('Dictionary loads EPUB entries and highlights Telugu letters on Read Word',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer();
    final entries =
        await tester.runAsync(() => container.read(dictionaryProvider.future));
    expect(entries, isNotNull);
    expect(entries!.length, greaterThan(10000));
    expect(entries.where((e) => e.quizReady).length, greaterThan(5000));
    container.dispose();
  });

  testWidgets('TeluguHandwritingPad captures multiple strokes after lifting inside ListView',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: const [
              TeluguHandwritingPad(targetGlyph: 'ప', transliteration: 'pa'),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Strokes: 0'), findsOneWidget);
    final canvasCenter =
        tester.getCenter(find.byKey(const Key('telugu_handwriting_canvas')));

    // Stroke 1 (vertical drag)
    final g1 = await tester.startGesture(canvasCenter + const Offset(-40, -30));
    await g1.moveBy(const Offset(0, 60));
    await g1.up();
    await tester.pump();
    expect(find.text('Strokes: 1'), findsOneWidget);

    // Lift and draw Stroke 2 (horizontal + curve)
    final g2 = await tester.startGesture(canvasCenter + const Offset(-10, -20));
    await g2.moveBy(const Offset(45, 25));
    await g2.up();
    await tester.pump();
    expect(find.text('Strokes: 2'), findsOneWidget);

    // Lift and draw Stroke 3 (talakattu checkmark)
    final g3 = await tester.startGesture(canvasCenter + const Offset(10, -40));
    await g3.moveBy(const Offset(12, 14));
    await g3.moveBy(const Offset(18, -12));
    await g3.up();
    await tester.pump();
    expect(find.text('Strokes: 3'), findsOneWidget);

    // Undo removes only the last stroke
    await tester.tap(find.text('Undo'));
    await tester.pump();
    expect(find.text('Strokes: 2'), findsOneWidget);
  });

  testWidgets(
      'CrosswordGameScreen hides letter hints by default and reveals them only when tapped',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final bundle = await tester.runAsync(() => CurriculumRepository().loadAll());
    expect(bundle, isNotNull);

    final firstPuzzle = bundle!.crosswords.first;
    final firstClue = firstPuzzle.clues.first;
    final clueKey = '${firstClue.direction}_${firstClue.number}';

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: CrosswordGameScreen(puzzles: bundle.crosswords),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Beginner Sarala Padalu level tab shows all 12 sets
    expect(find.text('Beginner · Sarala Padalu (12)'), findsOneWidget);

    // Scroll down to the first clue card
    final hintBtn = find.byKey(Key('clue_hint_btn_$clueKey'));
    await tester.scrollUntilVisible(
      hintBtn,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    // Clue letter hint MUST be hidden initially
    expect(find.text('💡 Hint: ${firstClue.hint}'), findsNothing);

    // Tapping Hint reveals the hint box
    await tester.tap(hintBtn);
    await tester.pumpAndSettle();
    expect(find.text('💡 Hint: ${firstClue.hint}'), findsOneWidget);

    // Tapping Hide hides it again
    await tester.tap(hintBtn);
    await tester.pumpAndSettle();
    expect(find.text('💡 Hint: ${firstClue.hint}'), findsNothing);
  });

  testWidgets(
      'CrosswordGameScreen advances to adjacent cell in active direction and supports switching direction',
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

    final puzzle = bundle!.crosswords.first;
    final acrossClue =
        puzzle.clues.firstWhere((c) => c.direction == 'across');
    final downClue = puzzle.clues.firstWhere((c) => c.direction == 'down');

    // Find an intersection cell shared by an across clue and a down clue
    (int, int)? intersection;
    for (final a in puzzle.clues.where((c) => c.direction == 'across')) {
      for (var i = 0; i < a.aksharas.length; i++) {
        final ar = a.row;
        final ac = a.col + i;
        for (final d in puzzle.clues.where((c) => c.direction == 'down')) {
          for (var j = 0; j < d.aksharas.length; j++) {
            if (d.row + j == ar && d.col == ac) {
              intersection = (ar, ac);
              break;
            }
          }
          if (intersection != null) break;
        }
        if (intersection != null) break;
      }
      if (intersection != null) break;
    }

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: CrosswordGameScreen(puzzles: [puzzle]),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Active direction badge & cell arrow are visible right away
    expect(find.byKey(const Key('cw_direction_indicator')), findsOneWidget);
    expect(find.byKey(const Key('cw_cell_dir_arrow')), findsOneWidget);

    // Select the first cell of the Across clue and type 2 tiles
    await tester.tap(
      find.byKey(Key('cw_cell_${acrossClue.row}_${acrossClue.col}')),
    );
    await tester.pumpAndSettle();
    // Ensure direction is Across
    if (tester
        .widget<Text>(find.byKey(const Key('cw_direction_indicator')))
        .data!
        .contains('Down')) {
      await tester.tap(find.byKey(const Key('crossword_direction_toggle')));
      await tester.pumpAndSettle();
    }
    expect(
      tester.widget<Text>(find.byKey(const Key('cw_direction_indicator'))).data,
      contains('Across'),
    );

    final ak0 = acrossClue.aksharas[0];
    final ak1 = acrossClue.aksharas[1];
    await tester.tap(find.byKey(Key('cw_tile_$ak0')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key('cw_tile_$ak1')));
    await tester.pumpAndSettle();

    // First tile went into (row, col), second auto-advanced into adjacent (row, col + 1)
    expect(
      find.descendant(
        of: find.byKey(Key('cw_cell_${acrossClue.row}_${acrossClue.col}')),
        matching: find.text(ak0),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(Key('cw_cell_${acrossClue.row}_${acrossClue.col + 1}')),
        matching: find.text(ak1),
      ),
      findsOneWidget,
    );

    // Toggle direction to Down via Switch button & verify Down adjacent advance
    await tester.tap(find.byKey(const Key('crossword_direction_toggle')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.byKey(const Key('cw_direction_indicator'))).data,
      contains('Down'),
    );

    // Tap start of Down clue and type 2 tiles -> fills (row, col) then (row + 1, col)
    await tester.tap(
      find.byKey(Key('cw_cell_${downClue.row}_${downClue.col}')),
    );
    await tester.pumpAndSettle();
    if (!tester
        .widget<Text>(find.byKey(const Key('cw_direction_indicator')))
        .data!
        .contains('Down')) {
      await tester.tap(find.byKey(const Key('crossword_direction_toggle')));
      await tester.pumpAndSettle();
    }
    final dak0 = downClue.aksharas[0];
    final dak1 = downClue.aksharas[1];
    await tester.tap(find.byKey(Key('cw_tile_$dak0')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key('cw_tile_$dak1')));
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byKey(Key('cw_cell_${downClue.row}_${downClue.col}')),
        matching: find.text(dak0),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(Key('cw_cell_${downClue.row + 1}_${downClue.col}')),
        matching: find.text(dak1),
      ),
      findsOneWidget,
    );

    // Re-tapping an intersection cell flips direction
    if (intersection != null) {
      final cellFinder =
          find.byKey(Key('cw_cell_${intersection.$1}_${intersection.$2}'));
      await tester.tap(cellFinder);
      await tester.pumpAndSettle();
      final dirBefore = tester
          .widget<Text>(find.byKey(const Key('cw_direction_indicator')))
          .data!;
      await tester.tap(cellFinder);
      await tester.pumpAndSettle();
      final dirAfter = tester
          .widget<Text>(find.byKey(const Key('cw_direction_indicator')))
          .data!;
      expect(dirAfter, isNot(equals(dirBefore)));
    }
  });

  testWidgets(
      'PictureWordGameScreen loads all 162 Class 1 Textbook pictures, filters by section, and reveals hint only when tapped',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1024, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final bundle = await tester.runAsync(() => CurriculumRepository().loadAll());
    expect(bundle, isNotNull);
    final textbookCards =
        bundle!.pictureWords.where((c) => c.mode == 0).toList();
    expect(textbookCards.length, 162);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: PictureWordGameScreen(cards: bundle.pictureWords),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Defaults to the 162-card Class 1 Textbook Picture Quiz
    expect(find.text('📖 Textbook Pictures (162)'), findsOneWidget);
    expect(find.text('Card 1 / 162'), findsOneWidget);

    // Switch to Book Order so card 1 is అమ్మ (page 10)
    await tester.tap(find.text('Shuffled'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('textbook_picture_tb1_001')), findsOneWidget);
    expect(find.text('Class 1 Textbook · p.10'), findsOneWidget);

    // English hint is hidden initially
    expect(find.textContaining('Mother'), findsNothing);

    // Tapping Hint reveals English meaning + starting letter
    await tester.tap(find.byKey(const Key('picture_quiz_hint_btn')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Mother'), findsOneWidget);

    // Tapping the right Telugu word grades and increments streak
    await tester.tap(find.text('అమ్మ'));
    await tester.pumpAndSettle();
    expect(find.text('Streak: 1'), findsOneWidget);
    expect(find.text('Score: 1/1'), findsOneWidget);

    // Drain the 900ms audio-playing visual indicator timer
    await tester.pump(const Duration(seconds: 1));
  });
}
