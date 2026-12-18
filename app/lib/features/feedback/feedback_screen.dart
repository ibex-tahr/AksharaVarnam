import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data/curriculum_repository.dart';
import '../../core/roles/role_models.dart';
import '../../core/services/app_update_service.dart';
import '../../core/services/feedback_delivery_service.dart';
import '../../core/theme/app_theme.dart';
import 'annotated_screenshot_canvas.dart';

enum FeedbackType { problem, contentSuggestion }

/// App areas users can pick to quickly indicate where a problem or suggestion
/// belongs.
const List<String> kAppProblemAreas = [
  'Learning Graph',
  'Script & Handwriting',
  'Crosswords',
  'Picture-Word',
  'Dictionary & Quiz',
  'Grammar Labs',
  '4-Skill Tests',
  'Audio / Speech',
  'AI & Roles',
  'App Update / Install',
  'Other',
];

const List<String> kContentCategories = [
  'New Word / Picture-Word',
  'Crossword Word & Clue',
  'Textbook Page / Story',
  'Grammar Example',
  'Pronunciation Audio',
];

/// Captures the live app view first and opens [FeedbackScreen] with the
/// screenshot preloaded in the interactive annotation canvas.
Future<void> openFeedbackStudio(
  BuildContext context, {
  required String currentActivity,
  required String suggestedArea,
  FeedbackType initialType = FeedbackType.problem,
}) async {
  final capturedPng = await captureCurrentAppScreenPng(pixelRatio: 1.5);
  if (!context.mounted) return;
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => FeedbackScreen(
        initialScreenshotPng: capturedPng,
        initialArea: suggestedArea,
        capturedContext: currentActivity,
        initialType: initialType,
      ),
    ),
  );
}

/// Interactive Feedback & Content Suggestion form with screenshot/photo capture,
/// freehand/box/arrow annotation canvas, and email delivery to
/// [kFeedbackRecipientEmail].
class FeedbackScreen extends ConsumerStatefulWidget {
  const FeedbackScreen({
    super.key,
    this.initialScreenshotPng,
    this.initialArea = 'Learning Graph',
    this.capturedContext = '',
    this.initialType = FeedbackType.problem,
    this.deliveryService,
  });

  final Uint8List? initialScreenshotPng;
  final String initialArea;
  final String capturedContext;
  final FeedbackType initialType;
  final FeedbackDeliveryService? deliveryService;

  @override
  ConsumerState<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends ConsumerState<FeedbackScreen> {
  late final AnnotationCanvasController _canvasController;
  late final FeedbackDeliveryService _delivery;
  final _messageCtrl = TextEditingController();
  final _teluguSuggestionCtrl = TextEditingController();
  final _englishMeaningCtrl = TextEditingController();
  final _senderNameCtrl = TextEditingController();

  late FeedbackType _feedbackType;
  late String _selectedArea;
  String _selectedContentCategory = kContentCategories.first;
  int _suggestedGrade = 1;
  bool _isDrawing = false;
  bool _sending = false;
  String _captureSourceLabel = 'App Screen Capture';
  String _statusMessage = '';
  bool _statusIsError = false;
  bool _hasCapturedOrUploadedImage = false;

  @override
  void initState() {
    super.initState();
    _delivery = widget.deliveryService ?? FeedbackDeliveryService();
    _canvasController = AnnotationCanvasController();
    _feedbackType = widget.initialType;
    _selectedArea = kAppProblemAreas.contains(widget.initialArea)
        ? widget.initialArea
        : 'Other';
    final progress = ref.read(progressProvider);
    _senderNameCtrl.text = progress.userName;

    if (widget.initialScreenshotPng != null &&
        widget.initialScreenshotPng!.isNotEmpty) {
      _hasCapturedOrUploadedImage = true;
      _canvasController.setBackgroundBytes(widget.initialScreenshotPng);
    } else {
      _captureSourceLabel = 'Blank Sketchpad';
    }
  }

  @override
  void dispose() {
    _canvasController.dispose();
    _messageCtrl.dispose();
    _teluguSuggestionCtrl.dispose();
    _englishMeaningCtrl.dispose();
    _senderNameCtrl.dispose();
    super.dispose();
  }

  Future<void> _useAppScreenshot() async {
    if (widget.initialScreenshotPng == null) {
      setState(() {
        _statusMessage = 'No app screenshot available — try Photo or Sketch.';
        _statusIsError = false;
      });
      return;
    }
    await _canvasController.setBackgroundBytes(widget.initialScreenshotPng);
    if (!mounted) return;
    setState(() {
      _hasCapturedOrUploadedImage = true;
      _captureSourceLabel = 'App Screen Capture';
    });
  }

  Future<void> _pickPhoto({required bool preferCamera}) async {
    final bytes = await _delivery.pickImageFromDevice(
      preferCamera: preferCamera,
    );
    if (!mounted || bytes == null || bytes.isEmpty) return;
    await _canvasController.setBackgroundBytes(bytes);
    if (!mounted) return;
    setState(() {
      _hasCapturedOrUploadedImage = true;
      _captureSourceLabel = preferCamera ? 'Camera Capture' : 'Uploaded Photo';
      _statusMessage = 'Photo loaded onto canvas — draw or circle to highlight!';
      _statusIsError = false;
    });
  }

  Future<void> _useBlankSketch() async {
    await _canvasController.setBackgroundBytes(null);
    if (!mounted) return;
    setState(() {
      _hasCapturedOrUploadedImage = false;
      _captureSourceLabel = 'Blank Sketchpad';
    });
  }

  String _buildEmailSubject() {
    final kind = _feedbackType == FeedbackType.problem
        ? 'Problem Report'
        : 'Content Suggestion';
    return '[AksharaVarnam v${AppBuildInfo.version}] $kind — $_selectedArea';
  }

  String _buildEmailBody() {
    final progress = ref.read(progressProvider);
    final kind = _feedbackType == FeedbackType.problem
        ? 'Problem / Bug Report'
        : 'New Content Suggestion';
    final buf = StringBuffer()
      ..writeln('=== AksharaVarnam Feedback ===')
      ..writeln('Type: $kind')
      ..writeln('App Section: $_selectedArea')
      ..writeln(
        'Captured Screen: ${widget.capturedContext.isEmpty ? _selectedArea : widget.capturedContext}',
      )
      ..writeln('Image Source: $_captureSourceLabel')
      ..writeln('Annotations Drawn: ${_canvasController.strokeCount}')
      ..writeln(
        'App Version: v${AppBuildInfo.version} (${AppBuildInfo.buildId})',
      )
      ..writeln(
        'User: ${_senderNameCtrl.text.trim().isEmpty ? progress.userName : _senderNameCtrl.text.trim()} (${progress.activeRole.labelEn})',
      );

    if (_feedbackType == FeedbackType.contentSuggestion) {
      buf
        ..writeln()
        ..writeln('--- Suggested Content Details ---')
        ..writeln('Category: $_selectedContentCategory')
        ..writeln('Target Grade: Grade $_suggestedGrade');
      if (_teluguSuggestionCtrl.text.trim().isNotEmpty) {
        buf.writeln('Telugu Word / Text: ${_teluguSuggestionCtrl.text.trim()}');
      }
      if (_englishMeaningCtrl.text.trim().isNotEmpty) {
        buf.writeln('English Meaning: ${_englishMeaningCtrl.text.trim()}');
      }
    }

    buf
      ..writeln()
      ..writeln('--- Message ---')
      ..writeln(
        _messageCtrl.text.trim().isEmpty
            ? '(See annotated image capture)'
            : _messageCtrl.text.trim(),
      );
    return buf.toString();
  }

  String _buildFilename() {
    final prefix = _feedbackType == FeedbackType.problem
        ? 'aksharavarnam_problem'
        : 'aksharavarnam_content';
    final ts = DateTime.now().millisecondsSinceEpoch;
    return '${prefix}_$ts.png';
  }

  Future<Uint8List?> _exportAnnotatedPngIfPresent() async {
    if (!_hasCapturedOrUploadedImage && !_canvasController.hasAnnotations) {
      return null;
    }
    return _canvasController.exportCompositePng();
  }

  Future<void> _sendEmail({bool useShareSheet = false}) async {
    if (_sending) return;
    if (_messageCtrl.text.trim().isEmpty &&
        _teluguSuggestionCtrl.text.trim().isEmpty &&
        !_canvasController.hasAnnotations &&
        !_hasCapturedOrUploadedImage) {
      setState(() {
        _statusMessage =
            'Please add a short message, capture a screen/photo, or draw on the canvas first.';
        _statusIsError = true;
      });
      return;
    }

    setState(() {
      _sending = true;
      _statusMessage = 'Preparing annotated image & email…';
      _statusIsError = false;
    });

    try {
      final pngBytes = await _exportAnnotatedPngIfPresent();
      final subject = _buildEmailSubject();
      final body = _buildEmailBody();
      final filename = _buildFilename();

      final result = (useShareSheet && pngBytes != null)
          ? await _delivery.shareWithAnnotatedImage(
              subject: subject,
              body: body,
              pngBytes: pngBytes,
              filename: filename,
            )
          : await _delivery.sendViaEmail(
              subject: subject,
              body: body,
              pngBytes: pngBytes,
              filename: filename,
            );

      if (!mounted) return;
      setState(() {
        _sending = false;
        _statusMessage = result.message;
        _statusIsError = !result.success;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _statusMessage = 'Could not prepare feedback: $e';
        _statusIsError = true;
      });
    }
  }

  Future<void> _downloadAnnotatedOnly() async {
    final pngBytes = await _exportAnnotatedPngIfPresent();
    if (pngBytes == null) {
      if (!mounted) return;
      setState(() {
        _statusMessage = 'Nothing to save yet — capture or draw on the canvas.';
        _statusIsError = true;
      });
      return;
    }
    final filename = _buildFilename();
    final ok = await _delivery.downloadPng(
      pngBytes: pngBytes,
      filename: filename,
    );
    if (!mounted) return;
    setState(() {
      _statusMessage = ok
          ? 'Saved annotated image as $filename.'
          : 'Could not save PNG on this device.';
      _statusIsError = !ok;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isSuggestion = _feedbackType == FeedbackType.contentSuggestion;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Feedback & Suggest Content'),
      ),
      body: ListView(
        physics: _isDrawing ? const NeverScrollableScrollPhysics() : null,
        padding: const EdgeInsets.all(16),
        children: [
          // Recipient info card
          Card(
            color: AppTheme.deepIndigo.withValues(alpha: 0.06),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  const Icon(
                    Icons.mail_outline,
                    color: AppTheme.terracotta,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Sends to: $kFeedbackRecipientEmail',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.deepIndigo,
                          ),
                        ),
                        if (widget.capturedContext.isNotEmpty)
                          Text(
                            'Captured from: ${widget.capturedContext}',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade700,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Mode selector: Report a Problem vs Suggest New Content
          SegmentedButton<FeedbackType>(
            segments: const [
              ButtonSegment(
                value: FeedbackType.problem,
                icon: Icon(Icons.bug_report_outlined),
                label: Text('Report a Problem'),
              ),
              ButtonSegment(
                value: FeedbackType.contentSuggestion,
                icon: Icon(Icons.add_photo_alternate_outlined),
                label: Text('Suggest Content'),
              ),
            ],
            selected: {_feedbackType},
            onSelectionChanged: (v) =>
                setState(() => _feedbackType = v.first),
          ),
          const SizedBox(height: 16),

          // 1. App section selector
          Text(
            isSuggestion
                ? '1. Where should this new content go?'
                : '1. Which part of the app has the problem?',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppTheme.deepIndigo,
                ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: kAppProblemAreas
                .map(
                  (area) => ChoiceChip(
                    label: Text(area, style: const TextStyle(fontSize: 12)),
                    visualDensity: VisualDensity.compact,
                    selected: _selectedArea == area,
                    onSelected: (_) => setState(() => _selectedArea = area),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 16),

          // 2. Capture & Annotation Canvas
          Text(
            isSuggestion
                ? '2. Capture & Mark What to Add (Screen, Camera, or Photo)'
                : '2. Mark the Problem on the Screen Capture',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppTheme.deepIndigo,
                ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (widget.initialScreenshotPng != null)
                OutlinedButton.icon(
                  onPressed: _useAppScreenshot,
                  icon: const Icon(Icons.screenshot_monitor, size: 16),
                  label: const Text('App Capture'),
                ),
              OutlinedButton.icon(
                onPressed: () => _pickPhoto(preferCamera: true),
                icon: const Icon(Icons.photo_camera_outlined, size: 16),
                label: const Text('Snap Photo'),
              ),
              OutlinedButton.icon(
                onPressed: () => _pickPhoto(preferCamera: false),
                icon: const Icon(Icons.photo_library_outlined, size: 16),
                label: const Text('Upload Image'),
              ),
              OutlinedButton.icon(
                onPressed: _useBlankSketch,
                icon: const Icon(Icons.draw_outlined, size: 16),
                label: const Text('Blank Sketch'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          AnnotatedScreenshotCanvas(
            controller: _canvasController,
            onDrawingChanged: (drawing) {
              if (_isDrawing != drawing) {
                setState(() => _isDrawing = drawing);
              }
            },
          ),
          const SizedBox(height: 16),

          // Optional Content Suggestion structured fields
          if (isSuggestion) ...[
            Text(
              '3. Content Suggestion Details (Optional)',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.deepIndigo,
                  ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: kContentCategories
                  .map(
                    (cat) => ChoiceChip(
                      label: Text(cat, style: const TextStyle(fontSize: 12)),
                      visualDensity: VisualDensity.compact,
                      selected: _selectedContentCategory == cat,
                      onSelected: (_) =>
                          setState(() => _selectedContentCategory = cat),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('feedback_telugu_word_field'),
                    controller: _teluguSuggestionCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Telugu Word / Phrase',
                      hintText: 'e.g. మల్లెపూవు or textbook line',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 148,
                  child: DropdownButtonFormField<int>(
                    initialValue: _suggestedGrade,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Grade',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: List.generate(
                      10,
                      (i) => DropdownMenuItem(
                        value: i + 1,
                        child: Text(
                          'Grade ${i + 1}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    onChanged: (v) => setState(() => _suggestedGrade = v ?? 1),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              key: const Key('feedback_english_meaning_field'),
              controller: _englishMeaningCtrl,
              decoration: const InputDecoration(
                labelText: 'English Meaning / Clue',
                hintText: 'e.g. Jasmine flower (for Beginner Crossword)',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Additional message
          Text(
            isSuggestion
                ? '4. Additional Notes'
                : '3. Describe the Problem or Suggestion',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppTheme.deepIndigo,
                ),
          ),
          const SizedBox(height: 8),
          TextField(
            key: const Key('feedback_message_field'),
            controller: _messageCtrl,
            maxLines: 4,
            decoration: InputDecoration(
              hintText: isSuggestion
                  ? 'Tell us what you captured and how you would like it added to AksharaVarnam…'
                  : 'What happened or what looked wrong in the highlighted area?',
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _senderNameCtrl,
            decoration: const InputDecoration(
              labelText: 'Your Name (optional)',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: 16),

          // Status banner
          if (_statusMessage.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _statusIsError
                    ? Colors.red.withValues(alpha: 0.1)
                    : AppTheme.leafGreen.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: _statusIsError
                      ? Colors.red.shade300
                      : AppTheme.leafGreen,
                ),
              ),
              child: Text(
                _statusMessage,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: _statusIsError
                      ? Colors.red.shade800
                      : AppTheme.deepIndigo,
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],

          // Primary Send Actions
          FilledButton.icon(
            key: const Key('feedback_send_email_btn'),
            onPressed: _sending ? null : () => _sendEmail(useShareSheet: false),
            icon: _sending
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.send),
            label: Text(
              _sending
                  ? 'Preparing Email…'
                  : 'Send Email to $kFeedbackRecipientEmail',
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              if (_delivery.supportsNativeFileShare)
                OutlinedButton.icon(
                  onPressed:
                      _sending ? null : () => _sendEmail(useShareSheet: true),
                  icon: const Icon(Icons.ios_share, size: 18),
                  label: const Text('Share with Attached Image (iPad Mail)'),
                ),
              OutlinedButton.icon(
                onPressed: _sending ? null : _downloadAnnotatedOnly,
                icon: const Icon(Icons.download_outlined, size: 18),
                label: const Text('Save Annotated PNG'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Tip: "Send Email" saves your annotated PNG, copies it to your clipboard, and opens your Mail app addressed to $kFeedbackRecipientEmail so you can paste or attach the marked-up image.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
