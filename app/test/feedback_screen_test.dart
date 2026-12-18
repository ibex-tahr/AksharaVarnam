import 'dart:typed_data';

import 'package:akshara_telugu/core/services/feedback_delivery_service.dart';
import 'package:akshara_telugu/features/feedback/feedback_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeFeedbackDeliveryService extends FeedbackDeliveryService {
  String? lastSubject;
  String? lastBody;
  Uint8List? lastPngBytes;
  String? lastFilename;

  @override
  Future<FeedbackDeliveryResult> sendViaEmail({
    required String subject,
    required String body,
    Uint8List? pngBytes,
    String filename = 'aksharavarnam_feedback.png',
  }) async {
    lastSubject = subject;
    lastBody = body;
    lastPngBytes = pngBytes;
    lastFilename = filename;
    return const FeedbackDeliveryResult(
      success: true,
      imageDownloaded: true,
      message: 'Sent test email to $kFeedbackRecipientEmail.',
    );
  }
}

void main() {
  testWidgets(
      'FeedbackScreen supports drawing on capture canvas, suggesting content, and exporting annotated PNG email to tahribex+telugu@gmail.com',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1024, 1800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final fakeDelivery = _FakeFeedbackDeliveryService();

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: FeedbackScreen(
            initialArea: 'Crosswords',
            capturedContext: 'Crossword L1 · సరళ పదకేళి 1',
            deliveryService: fakeDelivery,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Verifies target email is displayed clearly
    expect(find.textContaining('tahribex+telugu@gmail.com'), findsWidgets);
    expect(find.text('Marks: 0'), findsOneWidget);

    // Draw 2 strokes on the annotation canvas
    final canvasFinder = find.byKey(const Key('feedback_annotation_canvas'));
    final center = tester.getCenter(canvasFinder);
    final g1 = await tester.startGesture(center + const Offset(-40, -20));
    await g1.moveBy(const Offset(80, 0));
    await g1.up();
    await tester.pump();
    expect(find.text('Marks: 1'), findsOneWidget);

    final g2 = await tester.startGesture(center + const Offset(-20, 20));
    await g2.moveBy(const Offset(50, 30));
    await g2.up();
    await tester.pump();
    expect(find.text('Marks: 2'), findsOneWidget);

    // Undo removes 1 stroke
    await tester.tap(find.text('Undo'));
    await tester.pump();
    expect(find.text('Marks: 1'), findsOneWidget);

    // Switch to Suggest Content mode
    await tester.tap(find.text('Suggest Content'));
    await tester.pumpAndSettle();

    // Fill Telugu word suggestion, English meaning, and message
    final teluguField = find.byKey(const Key('feedback_telugu_word_field'));
    await tester.enterText(teluguField, 'మల్లెపూవు');

    final meaningField =
        find.byKey(const Key('feedback_english_meaning_field'));
    await tester.enterText(meaningField, 'Jasmine flower');

    final msgField = find.byKey(const Key('feedback_message_field'));
    await tester.enterText(msgField, 'Please add this to Beginner flowers set');

    // Tap Send Email button
    final sendBtn = find.byKey(const Key('feedback_send_email_btn'));
    await tester.ensureVisible(sendBtn);
    await tester.pumpAndSettle();

    await tester.runAsync(() async {
      await tester.tap(sendBtn);
      await Future<void>.delayed(const Duration(milliseconds: 250));
    });
    await tester.pumpAndSettle();

    expect(kFeedbackRecipientEmail, 'tahribex+telugu@gmail.com');
    expect(fakeDelivery.lastSubject, contains('Content Suggestion'));
    expect(fakeDelivery.lastSubject, contains('Crosswords'));
    expect(fakeDelivery.lastBody, contains('మల్లెపూవు'));
    expect(fakeDelivery.lastBody, contains('Jasmine flower'));
    expect(fakeDelivery.lastBody, contains('Annotations Drawn: 1'));
    expect(fakeDelivery.lastBody, contains('Beginner flowers set'));
    expect(fakeDelivery.lastPngBytes, isNotNull);
    // Valid PNG magic header: 0x89 P N G
    expect(fakeDelivery.lastPngBytes!.sublist(0, 4), [137, 80, 78, 71]);
  });
}
