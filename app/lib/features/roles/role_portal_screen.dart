import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data/curriculum_models.dart';
import '../../core/data/curriculum_repository.dart';
import '../../core/roles/role_models.dart';
import '../../core/services/app_update_service.dart';
import '../../core/telugu/akshara_utils.dart';
import '../../core/theme/app_theme.dart';

/// Multi-Role Portal supporting Student, Parent, Teacher, Content Creator,
/// Validator, and Publisher workflows plus Cross-Device Progress Backup.
class RolePortalScreen extends ConsumerStatefulWidget {
  const RolePortalScreen({super.key, required this.bundle});

  final CurriculumBundle bundle;

  @override
  ConsumerState<RolePortalScreen> createState() => _RolePortalScreenState();
}

class _RolePortalScreenState extends ConsumerState<RolePortalScreen> {
  // Creator form controllers
  final _wordCtrl = TextEditingController();
  final _translitCtrl = TextEditingController();
  final _meaningCtrl = TextEditingController();
  final _emojiCtrl = TextEditingController(text: '🌺');
  String _contentType = 'picture_word';
  int _selectedGrade = 1;
  String _selectedNodeId = 'LG-01';

  // Teacher assignment controller
  final _assignTitleCtrl = TextEditingController();
  String _assignNodeId = 'LG-01';

  // Validator note controller
  final _reviewNoteCtrl = TextEditingController();

  @override
  void dispose() {
    _wordCtrl.dispose();
    _translitCtrl.dispose();
    _meaningCtrl.dispose();
    _emojiCtrl.dispose();
    _assignTitleCtrl.dispose();
    _reviewNoteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final progress = ref.watch(progressProvider);
    final notifier = ref.read(progressProvider.notifier);
    final role = progress.activeRole;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Role Switcher Card
        Card(
          color: AppTheme.deepIndigo,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Role Switcher — Active: ${role.labelEn} (${role.labelTe})',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  role.description,
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.85)),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: AppRole.values.map((r) {
                    return ChoiceChip(
                      label: Text('${r.labelEn} (${r.labelTe})'),
                      selected: r == role,
                      onSelected: (_) => notifier.setRole(r),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Role-specific workspace
        if (role == AppRole.student || role == AppRole.parent) ...[
          _buildProgressOverview(context, progress, isParent: role == AppRole.parent),
          const SizedBox(height: 14),
          _buildAssignmentsCard(context, progress, notifier, canCreate: role == AppRole.parent),
        ],

        if (role == AppRole.teacher) ...[
          _buildProgressOverview(context, progress, isParent: false),
          const SizedBox(height: 14),
          _buildAssignmentsCard(context, progress, notifier, canCreate: true),
          const SizedBox(height: 14),
          _buildCreatorStudio(context, notifier),
        ],

        if (role == AppRole.creator) ...[
          _buildCreatorStudio(context, notifier),
          const SizedBox(height: 14),
          _buildPipelineList(context, progress, notifier, role),
        ],

        if (role == AppRole.validator || role == AppRole.publisher) ...[
          _buildPipelineList(context, progress, notifier, role),
        ],

        const SizedBox(height: 16),
        _buildAppUpdateCard(context),
        const SizedBox(height: 14),
        _buildBackupCard(context, notifier),
      ],
    );
  }

  Widget _buildAppUpdateCard(BuildContext context) {
    final updateState = ref.watch(appUpdateProvider);
    final updateNotifier = ref.read(appUpdateProvider.notifier);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.system_update_alt, color: AppTheme.deepIndigo),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'App Updates (v${AppBuildInfo.version} · ${AppBuildInfo.buildId})',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppTheme.deepIndigo,
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              updateState.statusMessage.isEmpty
                  ? 'Installed iPad/Mac PWA automatically checks for upgrades while preserving all saved progress.'
                  : updateState.statusMessage,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Auto-Update Installed App'),
              subtitle: const Text(
                'Automatically apply new releases on launch or resume',
              ),
              value: updateState.autoUpdateEnabled,
              onChanged: updateNotifier.setAutoUpdate,
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: updateState.checking
                      ? null
                      : () => updateNotifier.checkForUpdates(autoApply: false),
                  icon: const Icon(Icons.refresh, size: 18),
                  label: Text(
                      updateState.checking ? 'Checking…' : 'Check for Updates'),
                ),
                FilledButton.icon(
                  onPressed: updateState.applying
                      ? null
                      : updateNotifier.applyUpdateNow,
                  icon: const Icon(Icons.download_done, size: 18),
                  label: Text(updateState.updateAvailable
                      ? 'Install Update Now'
                      : 'Force Refresh App'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressOverview(
    BuildContext context,
    LearnerProgressState progress, {
    required bool isParent,
  }) {
    final mastered = progress.masteredNodeIds.length;
    final total = widget.bundle.graphNodes.length;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isParent
                  ? 'తల్లిదండ్రుల నివేదిక — Parent Progress Report'
                  : 'Learner Mastery Overview',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.deepIndigo,
                  ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                Chip(avatar: const Text('🌳'), label: Text('$mastered/$total Nodes')),
                Chip(avatar: const Text('⚡'), label: Text('${progress.xp} XP')),
                Chip(
                    avatar: const Text('🔥'),
                    label: Text('${progress.streakDays}-Day Streak')),
                Chip(
                    avatar: const Text('🧠'),
                    label: Text('${progress.fsrsCards.length} FSRS Cards')),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'Last Activity: ${progress.resume.activityLabel}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            if (progress.fourSkillRecords.isNotEmpty) ...[
              const Divider(height: 22),
              const Text('4-Skill Gate Results:',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              ...progress.fourSkillRecords.values.map(
                (r) => ListTile(
                  dense: true,
                  leading: Icon(
                    r.passed ? Icons.verified : Icons.pending_actions,
                    color: r.passed ? AppTheme.leafGreen : AppTheme.turmeric,
                  ),
                  title: Text('${r.nodeId} — Overall ${r.overall}%'),
                  subtitle: Text(
                    'Pronounce ${r.pronunciation}% · Read ${r.reading}% · Listen ${r.listening}% · Match ${r.matching}%',
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAssignmentsCard(
    BuildContext context,
    LearnerProgressState progress,
    ProgressNotifier notifier, {
    required bool canCreate,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Learning Assignments (అభ్యాస కార్యాలు)',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.deepIndigo,
                  ),
            ),
            if (canCreate) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  DropdownButton<String>(
                    value: _assignNodeId,
                    items: widget.bundle.graphNodes
                        .map((n) => DropdownMenuItem(
                              value: n.id,
                              child: Text('${n.id} (G${n.grade})'),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _assignNodeId = v);
                    },
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _assignTitleCtrl,
                      decoration: const InputDecoration(
                        hintText: 'Assignment note (e.g. Solve L2 Crossword)',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () {
                      final txt = _assignTitleCtrl.text.trim();
                      if (txt.isEmpty) return;
                      notifier.addAssignment(nodeId: _assignNodeId, title: txt);
                      _assignTitleCtrl.clear();
                    },
                    child: const Text('Assign'),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 10),
            if (progress.assignments.isEmpty)
              const Text('No assignments yet.')
            else
              ...progress.assignments.map(
                (a) => CheckboxListTile(
                  value: a.completed,
                  onChanged: (_) => notifier.toggleAssignmentComplete(a.id),
                  title: Text('${a.nodeId}: ${a.title}'),
                  subtitle: Text('Assigned by ${a.assignedBy}'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCreatorStudio(BuildContext context, ProgressNotifier notifier) {
    final previewTokens = AksharaUtils.tokenize(_wordCtrl.text.trim());
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'రచయిత స్టూడియో — Create New Telugu Content',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.terracotta,
                  ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Picture–Word Card'),
                  selected: _contentType == 'picture_word',
                  onSelected: (_) =>
                      setState(() => _contentType = 'picture_word'),
                ),
                ChoiceChip(
                  label: const Text('Sandhi / Grammar Tip'),
                  selected: _contentType == 'sandhi',
                  onSelected: (_) => setState(() => _contentType = 'sandhi'),
                ),
                DropdownButton<int>(
                  value: _selectedGrade,
                  items: List.generate(
                    10,
                    (i) => DropdownMenuItem(
                        value: i + 1, child: Text('Grade ${i + 1}')),
                  ),
                  onChanged: (v) {
                    if (v != null) setState(() => _selectedGrade = v);
                  },
                ),
                DropdownButton<String>(
                  value: _selectedNodeId,
                  items: widget.bundle.graphNodes
                      .map((n) => DropdownMenuItem(
                          value: n.id, child: Text(n.id)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _selectedNodeId = v);
                  },
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _wordCtrl,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Telugu Word / Phrase (e.g. మల్లెపూవు)',
                border: OutlineInputBorder(),
              ),
            ),
            if (previewTokens.isNotEmpty) ...[
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                children: [
                  const Text('Akshara Check:',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  ...previewTokens.map((t) => Chip(
                        label: Text(t),
                        visualDensity: VisualDensity.compact,
                      )),
                ],
              ),
            ],
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _translitCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Transliteration',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 86,
                  child: TextField(
                    controller: _emojiCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Emoji',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _meaningCtrl,
              decoration: const InputDecoration(
                labelText: 'English Meaning / Grammar Rule',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () {
                if (_wordCtrl.text.trim().isEmpty ||
                    _meaningCtrl.text.trim().isEmpty) {
                  return;
                }
                notifier.createContentDraft(
                  contentType: _contentType,
                  grade: _selectedGrade,
                  nodeId: _selectedNodeId,
                  teluguWord: _wordCtrl.text,
                  translit: _translitCtrl.text,
                  meaningEn: _meaningCtrl.text,
                  emoji: _emojiCtrl.text,
                );
                _wordCtrl.clear();
                _translitCtrl.clear();
                _meaningCtrl.clear();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Submitted to Validator Queue!'),
                  ),
                );
              },
              icon: const Icon(Icons.send),
              label: const Text('Submit for Validation'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPipelineList(
    BuildContext context,
    LearnerProgressState progress,
    ProgressNotifier notifier,
    AppRole role,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Content Governance Queue (Create → Validate → Publish)',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.deepIndigo,
                  ),
            ),
            if (role == AppRole.validator) ...[
              const SizedBox(height: 8),
              TextField(
                controller: _reviewNoteCtrl,
                decoration: const InputDecoration(
                  labelText: 'Optional Validator Note (spelling / Akshara feedback)',
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
              ),
            ],
            const SizedBox(height: 10),
            if (progress.contentWorkflow.isEmpty)
              const Text('No custom content items yet.')
            else
              ...progress.contentWorkflow.map((item) {
                final statusColor = switch (item.status) {
                  ContentWorkflowStatus.published => AppTheme.leafGreen,
                  ContentWorkflowStatus.validated => AppTheme.deepIndigo,
                  ContentWorkflowStatus.pendingValidation => AppTheme.turmeric,
                  ContentWorkflowStatus.changesRequested => Colors.red,
                  ContentWorkflowStatus.draft => Colors.grey,
                };
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(item.emoji, style: const TextStyle(fontSize: 26)),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${item.teluguWord} (${item.translit})',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 18),
                                  ),
                                  Text(
                                      '${item.meaningEn} • Grade ${item.grade} (${item.nodeId})'),
                                ],
                              ),
                            ),
                            Chip(
                              backgroundColor:
                                  statusColor.withValues(alpha: 0.15),
                              label: Text(
                                item.status.label,
                                style: TextStyle(
                                  color: statusColor,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Aksharas: ${item.aksharas.join(" | ")} • Created by ${item.createdBy}',
                          style: TextStyle(
                              fontSize: 12, color: Colors.grey.shade700),
                        ),
                        if (item.reviewerNote.isNotEmpty)
                          Text('Reviewer note: ${item.reviewerNote}',
                              style: const TextStyle(fontSize: 12)),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: [
                            if (role == AppRole.validator &&
                                item.status ==
                                    ContentWorkflowStatus.pendingValidation) ...[
                              FilledButton.icon(
                                onPressed: () => notifier.validateContent(
                                  item.id,
                                  approve: true,
                                  note: _reviewNoteCtrl.text.trim(),
                                ),
                                icon: const Icon(Icons.check, size: 16),
                                label: const Text('Validate & Approve'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => notifier.validateContent(
                                  item.id,
                                  approve: false,
                                  note: _reviewNoteCtrl.text.trim(),
                                ),
                                icon: const Icon(Icons.edit_note, size: 16),
                                label: const Text('Request Changes'),
                              ),
                            ],
                            if (role == AppRole.publisher &&
                                item.status ==
                                    ContentWorkflowStatus.validated)
                              FilledButton.icon(
                                onPressed: () {
                                  notifier.publishContent(item.id,
                                      publish: true);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      backgroundColor: AppTheme.leafGreen,
                                      content: Text(
                                          'Published "${item.teluguWord}" live into Games!'),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.publish, size: 16),
                                label: const Text('Publish Live'),
                              ),
                            if (role == AppRole.publisher &&
                                item.status ==
                                    ContentWorkflowStatus.published)
                              OutlinedButton(
                                onPressed: () => notifier.publishContent(
                                    item.id,
                                    publish: false),
                                child: const Text('Unpublish'),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _buildBackupCard(BuildContext context, ProgressNotifier notifier) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Cross-Device Progress Backup (iPad ↔ Mac PWA)',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.deepIndigo,
                  ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Progress auto-saves locally on this device so you continue where you left off. Copy your backup JSON to transfer progress to another iPad or computer.',
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                FilledButton.tonalIcon(
                  onPressed: () {
                    final jsonStr = notifier.exportBackupJson();
                    Clipboard.setData(ClipboardData(text: jsonStr));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('Progress backup copied to clipboard!')),
                    );
                  },
                  icon: const Icon(Icons.copy, size: 18),
                  label: const Text('Copy Backup JSON'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _showImportDialog(context, notifier),
                  icon: const Icon(Icons.restore, size: 18),
                  label: const Text('Restore Backup'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showImportDialog(BuildContext context, ProgressNotifier notifier) {
    final ctrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Restore Progress JSON'),
        content: TextField(
          controller: ctrl,
          maxLines: 6,
          decoration: const InputDecoration(
            hintText: 'Paste exported AksharaVarnam JSON here...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final ok = notifier.importBackupJson(ctrl.text);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(ok
                      ? 'Progress restored cleanly!'
                      : 'Invalid backup JSON.'),
                ),
              );
            },
            child: const Text('Restore'),
          ),
        ],
      ),
    );
  }
}
