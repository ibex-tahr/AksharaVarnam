import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter/foundation.dart';
import 'package:web/web.dart' as web;

import 'feedback_delivery_service.dart';

/// Web / iPadOS Safari PWA delivery backend for annotated feedback & content
/// suggestions.
class PlatformFeedbackBackend {
  bool get supportsNativeFileShare {
    try {
      final nav = web.window.navigator;
      return nav.hasProperty('share'.toJS).toDart &&
          nav.hasProperty('canShare'.toJS).toDart;
    } catch (_) {
      return false;
    }
  }

  Future<Uint8List?> pickImageFromDevice({bool preferCamera = false}) async {
    final completer = Completer<Uint8List?>();
    try {
      final input =
          web.document.createElement('input') as web.HTMLInputElement;
      input.type = 'file';
      input.accept = 'image/*';
      if (preferCamera) {
        input.setAttribute('capture', 'environment');
      }

      input.addEventListener(
        'change',
        (web.Event _) async {
          try {
            final files = input.files;
            if (files == null || files.length == 0) {
              if (!completer.isCompleted) completer.complete(null);
              return;
            }
            final file = files.item(0);
            if (file == null) {
              if (!completer.isCompleted) completer.complete(null);
              return;
            }
            final buffer = await file.arrayBuffer().toDart;
            if (!completer.isCompleted) {
              completer.complete(buffer.toDart.asUint8List());
            }
          } catch (e) {
            debugPrint('Image read error: $e');
            if (!completer.isCompleted) completer.complete(null);
          }
        }.toJS,
      );

      input.addEventListener(
        'cancel',
        (web.Event _) {
          if (!completer.isCompleted) completer.complete(null);
        }.toJS,
      );

      input.click();
    } catch (e) {
      debugPrint('pickImageFromDevice error: $e');
      if (!completer.isCompleted) completer.complete(null);
    }
    return completer.future;
  }

  Future<bool> downloadPng({
    required Uint8List pngBytes,
    required String filename,
  }) async {
    try {
      final blob = web.Blob(
        <JSAny>[pngBytes.toJS].toJS,
        web.BlobPropertyBag(type: 'image/png'),
      );
      final url = web.URL.createObjectURL(blob);
      final anchor =
          web.document.createElement('a') as web.HTMLAnchorElement;
      anchor.href = url;
      anchor.download = filename;
      anchor.style.display = 'none';
      web.document.body?.append(anchor);
      anchor.click();
      anchor.remove();
      Future<void>.delayed(
        const Duration(seconds: 5),
        () => web.URL.revokeObjectURL(url),
      );
      return true;
    } catch (e) {
      debugPrint('downloadPng failed: $e');
      return false;
    }
  }

  Future<bool> copyPngToClipboard(Uint8List pngBytes) async {
    try {
      final clipboard = web.window.navigator.clipboard;
      if (!clipboard.hasProperty('write'.toJS).toDart) return false;
      final blob = web.Blob(
        <JSAny>[pngBytes.toJS].toJS,
        web.BlobPropertyBag(type: 'image/png'),
      );
      final itemInit = JSObject();
      itemInit.setProperty('image/png'.toJS, blob);
      final clipboardItemCtor =
          web.window.getProperty<JSFunction>('ClipboardItem'.toJS);
      final item = clipboardItemCtor.callAsConstructor<JSObject>(itemInit);
      await clipboard.callMethod<JSPromise<JSAny?>>(
        'write'.toJS,
        <JSAny>[item].toJS,
      ).toDart;
      return true;
    } catch (e) {
      debugPrint('copyPngToClipboard skipped: $e');
      return false;
    }
  }

  Future<void> _copyTextSilently(String text) async {
    try {
      await web.window.navigator.clipboard.writeText(text).toDart;
    } catch (_) {}
  }

  Future<FeedbackDeliveryResult> shareWithAnnotatedImage({
    required String recipient,
    required String subject,
    required String body,
    required Uint8List pngBytes,
    required String filename,
  }) async {
    try {
      final file = web.File(
        <JSAny>[pngBytes.toJS].toJS,
        filename,
        web.FilePropertyBag(type: 'image/png'),
      );
      final shareData = web.ShareData(
        title: subject,
        text: 'To: $recipient\n\n$body',
        files: <web.File>[file].toJS,
      );
      if (web.window.navigator.canShare(shareData)) {
        // Also copy recipient email so pasting into the Mail "To:" field is 1 tap.
        await _copyTextSilently(recipient);
        await web.window.navigator.share(shareData).toDart;
        return FeedbackDeliveryResult(
          success: true,
          sharedNatively: true,
          message:
              'Opened Share Sheet with annotated image attached! Recipient ($recipient) copied to clipboard.',
        );
      }
    } catch (e) {
      debugPrint('Native file share fallback: $e');
    }

    // Fallback to Download + Mailto if Web Share files isn't supported.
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
    var copied = false;
    var downloaded = false;

    if (pngBytes != null && pngBytes.isNotEmpty) {
      copied = await copyPngToClipboard(pngBytes);
      downloaded = await downloadPng(pngBytes: pngBytes, filename: filename);
    }

    final attachmentNote = (pngBytes != null && pngBytes.isNotEmpty)
        ? '\n\n---\n📎 Annotated capture saved as "$filename"'
            '${copied ? ' and copied to your clipboard (you can Paste or Attach it directly in this email!).' : ' — please attach it from Downloads / Files.'}'
        : '';

    final fullBody = '$body$attachmentNote';
    final mailtoUri = Uri(
      scheme: 'mailto',
      path: recipient,
      query: 'subject=${Uri.encodeComponent(subject)}'
          '&body=${Uri.encodeComponent(fullBody)}',
    );

    try {
      final link =
          web.document.createElement('a') as web.HTMLAnchorElement;
      link.href = mailtoUri.toString();
      link.style.display = 'none';
      web.document.body?.append(link);
      link.click();
      link.remove();
    } catch (e) {
      debugPrint('mailto launch failed: $e');
      return FeedbackDeliveryResult(
        success: false,
        imageDownloaded: downloaded,
        imageCopiedToClipboard: copied,
        message: 'Could not open Mail app automatically. Please email $recipient.',
      );
    }

    final parts = <String>['Opened email draft to $recipient'];
    if (downloaded) parts.add('saved $filename');
    if (copied) parts.add('copied image to clipboard (Cmd+V / Paste in email)');
    return FeedbackDeliveryResult(
      success: true,
      imageDownloaded: downloaded,
      imageCopiedToClipboard: copied,
      message: '${parts.join(' • ')}.',
    );
  }
}
