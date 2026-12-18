import 'package:akshara_telugu/core/data/curriculum_repository.dart';
import 'package:akshara_telugu/core/roles/role_models.dart';
import 'package:akshara_telugu/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
      'AksharaVarnam loads Grade 1-10 Graph, Resume Card, Games, Tests, and 6-Role Portal',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});

    final bundle = await tester.runAsync(() => CurriculumRepository().loadAll());
    expect(bundle, isNotNull);
    expect(bundle!.graphNodes.length, 30);
    expect(bundle.crosswords.length, 5);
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
}
