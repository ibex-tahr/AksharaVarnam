import 'package:akshara_telugu/core/data/curriculum_repository.dart';
import 'package:akshara_telugu/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
      'Akshara app loads 30-node Grade 1-10 Learning Graph and navigates tabs',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});

    // Load real bundled curriculum JSON assets before pumping the widget tree
    final bundle = await tester.runAsync(() => CurriculumRepository().loadAll());
    expect(bundle, isNotNull);
    expect(bundle!.graphNodes.length, 30);
    expect(bundle.crosswords.length, 5);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          curriculumProvider.overrideWith((ref) async => bundle),
        ],
        child: const AksharaApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Verify Learning Graph tab loads
    expect(find.textContaining('తెలుగు తోట'), findsOneWidget);
    expect(find.textContaining('LG-01'), findsOneWidget);

    // Navigate to Script & Write tab
    await tester.tap(find.text('Script & Write'));
    await tester.pumpAndSettle();
    expect(find.textContaining('అచ్చులు'), findsOneWidget);

    // Navigate to Games tab (Crosswords L1-5)
    await tester.tap(find.text('Games'));
    await tester.pumpAndSettle();
    expect(find.textContaining('సరళ పదకేళి'), findsOneWidget);

    // Navigate to 4-Skill Tests tab
    await tester.tap(find.text('4-Skill Tests'));
    await tester.pumpAndSettle();
    expect(find.textContaining('ఉచ్చారణ పరీక్ష'), findsOneWidget);
  });
}
