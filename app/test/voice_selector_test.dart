import 'package:akshara_telugu/core/data/curriculum_repository.dart';
import 'package:akshara_telugu/core/services/speech_service.dart';
import 'package:akshara_telugu/features/voice/voice_selector_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('TeluguSpeechService loads voice catalog and resolves classic fallback',
      () async {
    final speech = TeluguSpeechService();
    await speech.preloadManifest();

    final ids = speech.voices.map((v) => v.id).toSet();
    expect(ids, containsAll(['classic', 'indic_lalitha', 'indic_prakash', 'indic_kiran', 'indic_lalitha_story', 'device_system']));
    expect(speech.hasBundledAudio('తెలుగు'), isTrue);

    // Switching to device_system bypasses bundled MP3 asset lookup
    speech.setVoice('device_system');
    expect(speech.selectedVoiceId, 'device_system');
    expect(speech.resolveAssetPath('తెలుగు'), isNull);

    // Switching back to classic resolves bundled MP3 cleanly
    speech.setVoice('classic');
    expect(speech.resolveAssetPath('తెలుగు'), isNotNull);

    speech.setSpeechRate(0.8);
    expect(speech.speechRate, closeTo(0.8, 0.001));
  });

  testWidgets('TeluguVoiceSelectorSheet renders AI4Bharat voices and persists selection',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1024, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.runAsync(
      () => container.read(speechServiceProvider).preloadManifest(),
    );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: Scaffold(body: TeluguVoiceSelectorSheet()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Telugu Voice'), findsOneWidget);
    expect(find.byKey(const Key('voice_card_classic')), findsOneWidget);
    expect(find.byKey(const Key('voice_card_device_system')), findsOneWidget);
    expect(find.byKey(const Key('voice_card_indic_lalitha')), findsOneWidget);
    expect(find.byKey(const Key('voice_card_indic_prakash')), findsOneWidget);

    // Tap Slow Learner preset chip and verify persisted speech rate updates
    await tester.tap(find.text('🐢 Slow Learner'));
    await tester.pumpAndSettle();
    expect(container.read(progressProvider).speechRate, closeTo(0.75, 0.01));

    // Switch to Device Native Voice and verify persistence
    await tester.tap(find.byKey(const Key('voice_card_device_system')));
    await tester.pumpAndSettle();
    expect(container.read(progressProvider).selectedVoiceId, 'device_system');
  });
}
