import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/data/curriculum_repository.dart';
import 'core/roles/role_models.dart';
import 'core/services/app_update_service.dart';
import 'core/services/feedback_delivery_service.dart';
import 'core/theme/app_theme.dart';
import 'features/ai_copilot/ai_copilot_screen.dart';
import 'features/assessments/four_skill_test_screen.dart';
import 'features/dictionary/dictionary_screen.dart';
import 'features/feedback/feedback_screen.dart';
import 'features/games/games_hub_screen.dart';
import 'features/learning_graph/learning_graph_screen.dart';
import 'features/script_lab/script_lab_screen.dart';
import 'features/voice/voice_selector_sheet.dart';

void main() {
  runApp(const ProviderScope(child: AksharaApp()));
}

class AksharaApp extends StatelessWidget {
  const AksharaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AksharaVarnam (అక్షరవర్ణం) — Telugu Self-Learning',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      builder: (context, child) => RepaintBoundary(
        key: appScreenshotBoundaryKey,
        child: child ?? const SizedBox.shrink(),
      ),
      home: const AksharaHomeShell(),
    );
  }
}

class AksharaHomeShell extends ConsumerStatefulWidget {
  const AksharaHomeShell({super.key});

  @override
  ConsumerState<AksharaHomeShell> createState() => _AksharaHomeShellState();
}

class _AksharaHomeShellState extends ConsumerState<AksharaHomeShell> {
  int _tabIndex = 0;

  String _areaForCurrentTab(String activityLabel) {
    final lower = activityLabel.toLowerCase();
    if (lower.contains('crossword')) return 'Crosswords';
    if (lower.contains('picture')) return 'Picture-Word';
    if (lower.contains('dictionary')) return 'Dictionary & Quiz';
    if (lower.contains('grammar')) return 'Grammar Labs';
    return switch (_tabIndex) {
      0 => 'Learning Graph',
      1 => 'Script & Handwriting',
      2 => 'Crosswords',
      3 => '4-Skill Tests',
      _ => 'AI & Roles',
    };
  }

  void _selectTab(int idx) {
    setState(() => _tabIndex = idx);
    ref.read(progressProvider.notifier).updateResume(
          (r) => r.copyWith(
            tabIndex: idx,
            activityLabel: switch (idx) {
              0 => 'Learning Graph (Grades 1–10)',
              1 => 'Script Lab & 4-Line Handwriting',
              2 => 'Games, Crosswords & Grammar Labs',
              3 => '4-Skill Mastery Tests',
              _ => 'Roles & AI Co-Pilot',
            },
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final bundleAsync = ref.watch(curriculumProvider);
    final progress = ref.watch(progressProvider);
    final updateState = ref.watch(appUpdateProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Text(
              'అక్షరవర్ణం',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 22,
                color: AppTheme.terracotta,
              ),
            ),
            SizedBox(width: 8),
            Flexible(
              child: Text(
                'AksharaVarnam',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
              ),
            ),
          ],
        ),
        actions: [
          Tooltip(
            message: 'Select Telugu Voice & Speed (AI4Bharat / Offline)',
            child: IconButton(
              key: const Key('open_voice_selector_btn'),
              onPressed: () => showTeluguVoiceSelector(context),
              icon: const Icon(Icons.record_voice_over_outlined, size: 22),
            ),
          ),
          Tooltip(
            message: 'Feedback, Screen Markup & Suggest Content',
            child: IconButton(
              key: const Key('open_feedback_btn'),
              onPressed: () => openFeedbackStudio(
                context,
                currentActivity: progress.resume.activityLabel,
                suggestedArea:
                    _areaForCurrentTab(progress.resume.activityLabel),
              ),
              icon: const Icon(Icons.rate_review_outlined, size: 22),
            ),
          ),
          Tooltip(
            message: 'English → Telugu Dictionary & Random Quiz',
            child: IconButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (routeCtx) => Scaffold(
                      appBar: AppBar(
                        title: const Text('నిఘంటువు — English → Telugu'),
                        actions: [
                          IconButton(
                            tooltip: 'Select Telugu Voice & Speed',
                            onPressed: () => showTeluguVoiceSelector(routeCtx),
                            icon: const Icon(Icons.record_voice_over_outlined),
                          ),
                          IconButton(
                            tooltip: 'Feedback & Suggest Content',
                            onPressed: () => openFeedbackStudio(
                              routeCtx,
                              currentActivity: 'English → Telugu Dictionary',
                              suggestedArea: 'Dictionary & Quiz',
                            ),
                            icon: const Icon(Icons.rate_review_outlined),
                          ),
                        ],
                      ),
                      body: const DictionaryScreen(),
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.menu_book_outlined, size: 22),
            ),
          ),
          Tooltip(
            message: 'Active Role (tap Roles tab to switch)',
            child: ActionChip(
              label: Text(
                progress.activeRole.labelEn,
                style: const TextStyle(fontSize: 12),
              ),
              visualDensity: VisualDensity.compact,
              onPressed: () => _selectTab(4),
            ),
          ),
          const SizedBox(width: 4),
          Tooltip(
            message: 'Toggle English Transliteration',
            child: IconButton(
              onPressed: () =>
                  ref.read(progressProvider.notifier).toggleTransliteration(),
              icon: Icon(
                progress.showTransliteration
                    ? Icons.translate
                    : Icons.translate_outlined,
                size: 20,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: Chip(
              avatar:
                  const Icon(Icons.bolt, size: 16, color: AppTheme.turmeric),
              label: Text('${progress.xp} XP'),
              visualDensity: VisualDensity.compact,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          if (updateState.updateAvailable || updateState.applying)
            Material(
              color: AppTheme.leafGreen,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: Row(
                  children: [
                    const Icon(Icons.system_update, color: Colors.white),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        updateState.applying
                            ? 'Upgrading AksharaVarnam… your progress is saved.'
                            : 'New version available (${updateState.remoteBuildId ?? "latest"})!',
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w600),
                      ),
                    ),
                    if (!updateState.applying)
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppTheme.leafGreen,
                        ),
                        onPressed: () => ref
                            .read(appUpdateProvider.notifier)
                            .applyUpdateNow(),
                        child: const Text('Upgrade Now'),
                      ),
                  ],
                ),
              ),
            ),
          Expanded(
            child: bundleAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('Failed to load Telugu curriculum: $err'),
                ),
              ),
              data: (bundle) => IndexedStack(
                index: _tabIndex,
                children: [
                  LearningGraphScreen(
                    bundle: bundle,
                    onJumpToTab: _selectTab,
                  ),
                  ScriptLabScreen(bundle: bundle),
                  GamesHubScreen(bundle: bundle),
                  FourSkillTestScreen(assessments: bundle.assessments),
                  AiAndRolesHubScreen(bundle: bundle),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: _selectTab,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.account_tree_outlined),
            selectedIcon: Icon(Icons.account_tree),
            label: 'Graph',
          ),
          NavigationDestination(
            icon: Icon(Icons.draw_outlined),
            selectedIcon: Icon(Icons.draw),
            label: 'Script',
          ),
          NavigationDestination(
            icon: Icon(Icons.extension_outlined),
            selectedIcon: Icon(Icons.extension),
            label: 'Games',
          ),
          NavigationDestination(
            icon: Icon(Icons.fact_check_outlined),
            selectedIcon: Icon(Icons.fact_check),
            label: 'Tests',
          ),
          NavigationDestination(
            icon: Icon(Icons.auto_awesome_outlined),
            selectedIcon: Icon(Icons.auto_awesome),
            label: 'AI & Roles',
          ),
        ],
      ),
    );
  }
}
