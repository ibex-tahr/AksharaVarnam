import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/data/curriculum_models.dart';
import '../../core/data/curriculum_repository.dart';
import '../../core/theme/app_theme.dart';

/// Interactive 30-Node Grade 1–10 Learning Graph Index (`అభ్యసన చిత్రపటం`).
class LearningGraphScreen extends ConsumerWidget {
  const LearningGraphScreen({
    super.key,
    required this.bundle,
    required this.onJumpToTab,
  });

  final CurriculumBundle bundle;
  final ValueChanged<int> onJumpToTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(progressProvider);
    final notifier = ref.read(progressProvider.notifier);

    final tiers = <int, List<LearningGraphNode>>{};
    for (final node in bundle.graphNodes) {
      tiers.putIfAbsent(node.tier, () => []).add(node);
    }

    final masteredCount = progress.masteredNodeIds.length;
    final totalCount = bundle.graphNodes.length;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Garden & Adaptive Track Header
        Card(
          color: AppTheme.deepIndigo,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text('🌳', style: TextStyle(fontSize: 30)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'తెలుగు తోట — Grade 1–10 Learning Graph',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$masteredCount / $totalCount Mastery Nodes • ${progress.xp} XP',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.85),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: totalCount == 0 ? 0 : masteredCount / totalCount,
                    minHeight: 8,
                    backgroundColor: Colors.white24,
                    valueColor:
                        const AlwaysStoppedAnimation<Color>(AppTheme.turmeric),
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text(
                      'Track:',
                      style: TextStyle(
                        color: Colors.white70,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    for (final track in LearnerTrack.values)
                      ChoiceChip(
                        label: Text(
                          switch (track) {
                            LearnerTrack.beginner => 'Beginner',
                            LearnerTrack.heritage => 'Heritage',
                            LearnerTrack.intermediate => 'Intermediate',
                          },
                        ),
                        selected: progress.track == track,
                        onSelected: (_) => notifier.setTrack(track),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Continue Where You Left Off Card
        Card(
          color: AppTheme.turmeric.withValues(alpha: 0.14),
          child: ListTile(
            leading: const CircleAvatar(
              backgroundColor: AppTheme.terracotta,
              foregroundColor: Colors.white,
              child: Icon(Icons.play_arrow),
            ),
            title: const Text(
              'Continue Where You Left Off',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              '${progress.resume.activityLabel} • 🔥 ${progress.streakDays}-day streak',
            ),
            trailing: FilledButton(
              onPressed: () {
                final targetTab = progress.resume.tabIndex == 0
                    ? 1
                    : progress.resume.tabIndex;
                onJumpToTab(targetTab);
              },
              child: const Text('Resume'),
            ),
          ),
        ),
        if (progress.assignments.any((a) => !a.completed)) ...[
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.assignment_outlined,
                  color: AppTheme.deepIndigo),
              title: Text(
                'Assigned: ${progress.assignments.firstWhere((a) => !a.completed).title}',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                'By ${progress.assignments.firstWhere((a) => !a.completed).assignedBy} · Node ${progress.assignments.firstWhere((a) => !a.completed).nodeId}',
              ),
              trailing: TextButton(
                onPressed: () => onJumpToTab(2),
                child: const Text('Start'),
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),

        for (final entry in tiers.entries) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.terracotta,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Tier ${entry.key}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    entry.value.first.tierName,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppTheme.deepIndigo,
                        ),
                  ),
                ),
              ],
            ),
          ),
          ...entry.value.map((node) {
            final isMastered = progress.masteredNodeIds.contains(node.id);
            final isUnlocked = progress.isNodeUnlocked(node);
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                leading: CircleAvatar(
                  backgroundColor: isMastered
                      ? AppTheme.leafGreen
                      : isUnlocked
                          ? AppTheme.terracotta
                          : Colors.grey.shade300,
                  foregroundColor:
                      isMastered || isUnlocked ? Colors.white : Colors.black54,
                  child: Icon(
                    isMastered
                        ? Icons.check
                        : isUnlocked
                            ? Icons.play_arrow
                            : Icons.lock_outline,
                  ),
                ),
                title: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppTheme.deepIndigo.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '${node.id} · G${node.grade}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.deepIndigo,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        node.titleTe,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ],
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(node.titleEn),
                      const SizedBox(height: 4),
                      Text(
                        node.apScertRef,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _showNodeDetails(context, ref, node, isMastered),
              ),
            );
          }),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  void _showNodeDetails(
    BuildContext context,
    WidgetRef ref,
    LearningGraphNode node,
    bool isMastered,
  ) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${node.id} (Grade ${node.grade}) — ${node.titleTe}',
              style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.deepIndigo,
                  ),
            ),
            const SizedBox(height: 4),
            Text(node.titleEn),
            const SizedBox(height: 8),
            Text(
              'AP SCERT Ref: ${node.apScertRef}',
              style: TextStyle(color: Colors.grey.shade700),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: node.targetChars
                  .map((c) => Chip(label: Text(c)))
                  .toList(),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    onJumpToTab(1);
                  },
                  icon: const Icon(Icons.edit),
                  label: const Text('Script & Write'),
                ),
                FilledButton.tonalIcon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    onJumpToTab(2);
                  },
                  icon: const Icon(Icons.extension),
                  label: const Text('Games & Crosswords'),
                ),
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    onJumpToTab(3);
                  },
                  icon: const Icon(Icons.quiz),
                  label: const Text('4-Skill Test'),
                ),
                if (!isMastered)
                  TextButton(
                    onPressed: () {
                      ref
                          .read(progressProvider.notifier)
                          .markNodeMastered(node.id);
                      Navigator.pop(ctx);
                    },
                    child: const Text('Mark Mastered (+50 XP)'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
