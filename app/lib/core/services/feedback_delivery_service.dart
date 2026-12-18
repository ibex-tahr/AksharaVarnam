import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import 'feedback_delivery_service_io.dart'
    if (dart.library.js_interop) 'feedback_delivery_service_web.dart';

/// Target recipient for all AksharaVarnam feedback & content suggestions.
const String kFeedbackRecipientEmail = 'tahribex+telugu@gmail.com';

/// Global RepaintBoundary key placed around the root app content so any view
/// can be captured into the feedback annotation canvas in one tap.
final GlobalKey appScreenshotBoundaryKey = GlobalKey();

/// Delivery result reported back to the Feedback UI.
class FeedbackDeliveryResult {
  const FeedbackDeliveryResult({
    required this.success,
    required this.message,
    this.imageDownloaded = false,
    this.imageCopiedToClipboard = false,
    this.sharedNatively = false,
  });

  final bool success;
  final String message;
  final bool imageDownloaded;
  final bool imageCopiedToClipboard;
  final bool sharedNatively;
}

/// Captures the live app view inside [appScreenshotBoundaryKey] as PNG bytes.
Future<Uint8List?> captureCurrentAppScreenPng({double pixelRatio = 1.5}) async {
  try {
    final ctx = appScreenshotBoundaryKey.currentContext;
    if (ctx == null) return null;
    final renderObject = ctx.findRenderObject();
    if (renderObject is! RenderRepaintBoundary) return null;
    final image = await renderObject.toImage(pixelRatio: pixelRatio);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return byteData?.buffer.asUint8List();
  } catch (e) {
    debugPrint('Screen capture skipped: $e');
    return null;
  }
}

/// Cross-platform facade for feedback email composition, PNG download/copy,
/// iPadOS/mobile Share Sheet file attachment, and camera/photo picker.
class FeedbackDeliveryService {
  final PlatformFeedbackBackend _backend = PlatformFeedbackBackend();

  bool get supportsNativeFileShare => _backend.supportsNativeFileShare;

  /// Picks an image from the device camera or photo library (for content
  /// suggestions like snapping a textbook page or flashcard).
  Future<Uint8List?> pickImageFromDevice({bool preferCamera = false}) =>
      _backend.pickImageFromDevice(preferCamera: preferCamera);

  /// Downloads the annotated PNG directly to the user's device.
  Future<bool> downloadPng({
    required Uint8List pngBytes,
    required String filename,
  }) =>
      _backend.downloadPng(pngBytes: pngBytes, filename: filename);

  /// Copies the annotated PNG image to the system clipboard when supported.
  Future<bool> copyPngToClipboard(Uint8List pngBytes) =>
      _backend.copyPngToClipboard(pngBytes);

  /// Shares the annotated PNG + pre-formatted message via the OS Share Sheet
  /// (attaches the PNG directly into Apple Mail / Gmail on iPadOS & mobile).
  Future<FeedbackDeliveryResult> shareWithAnnotatedImage({
    required String subject,
    required String body,
    required Uint8List pngBytes,
    required String filename,
  }) =>
      _backend.shareWithAnnotatedImage(
        recipient: kFeedbackRecipientEmail,
        subject: subject,
        body: body,
        pngBytes: pngBytes,
        filename: filename,
      );

  /// Saves/copies the annotated PNG (if provided) and opens a pre-addressed
  /// email draft to [kFeedbackRecipientEmail].
  Future<FeedbackDeliveryResult> sendViaEmail({
    required String subject,
    required String body,
    Uint8List? pngBytes,
    String filename = 'aksharavarnam_feedback.png',
  }) =>
      _backend.sendViaEmail(
        recipient: kFeedbackRecipientEmail,
        subject: subject,
        body: body,
        pngBytes: pngBytes,
        filename: filename,
      );
}
