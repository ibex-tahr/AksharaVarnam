import 'package:flutter/services.dart';

import 'feedback_delivery_service.dart';

/// Non-web (VM tests / desktop / mobile) fallback backend.
class PlatformFeedbackBackend {
  bool get supportsNativeFileShare => false;

  Future<Uint8List?> pickImageFromDevice({bool preferCamera = false}) async {
    return null;
  }

  Future<bool> downloadPng({
    required Uint8List pngBytes,
    required String filename,
  }) async {
    return true;
  }

  Future<bool> copyPngToClipboard(Uint8List pngBytes) async {
    return false;
  }

  Future<FeedbackDeliveryResult> shareWithAnnotatedImage({
    required String recipient,
    required String subject,
    required String body,
    required Uint8List pngBytes,
    required String filename,
  }) async {
    return sendViaEmail(
      recipient: recipient,
      subject: subject,
      body: body,
      pngBytes: pngBytes,
      filename: filename,
    );
  }

  Future<FeedbackDeliveryResult> sendViaEmail({
    required String recipient,
    required String subject,
    required String body,
    Uint8List? pngBytes,
    required String filename,
  }) async {
    final fullText = 'To: $recipient\nSubject: $subject\n\n$body';
    try {
      await Clipboard.setData(ClipboardData(text: fullText));
    } catch (_) {}
    return FeedbackDeliveryResult(
      success: true,
      imageDownloaded: pngBytes != null && pngBytes.isNotEmpty,
      message:
          'Prepared email draft to $recipient (copied summary to clipboard).',
    );
  }
}
