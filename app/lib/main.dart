import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/data/curriculum_repository.dart';
import 'core/theme/app_theme.dart';
import 'features/assessments/four_skill_test_screen.dart';
import 'features/games/games_hub_screen.dart';
import 'features/learning_graph/learning_graph_screen.dart';
import 'features/script_lab/script_lab_screen.dart';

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

  @override
  Widget build(BuildContext context) {
    final bundleAsync = ref.watch(curriculumProvider);
    final progress = ref.watch(progressProvider);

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
            Text(
              'AksharaVarnam',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
            ),
          ],
        ),
        actions: [
          Tooltip(
            message: 'Toggle English Transliteration',
            child: TextButton.icon(
              onPressed: () =>
                  ref.read(progressProvider.notifier).toggleTransliteration(),
              icon: Icon(
                progress.showTransliteration
                    ? Icons.translate
                    : Icons.translate_outlined,
                size: 18,
              ),
              label: Text(progress.showTransliteration ? 'ABC On' : 'ABC Off'),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Chip(
              avatar: const Icon(Icons.bolt, size: 16, color: AppTheme.turmeric),
              label: Text('${progress.xp} XP'),
              visualDensity: VisualDensity.compact,
            ),
          ),
        ],
      ),
      body: bundleAsync.when(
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
              onJumpToTab: (idx) => setState(() => _tabIndex = idx),
            ),
            ScriptLabScreen(bundle: bundle),
            GamesHubScreen(bundle: bundle),
            FourSkillTestScreen(assessments: bundle.assessments),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.account_tree_outlined),
            selectedIcon: Icon(Icons.account_tree),
            label: 'Graph (G1–10)',
          ),
          NavigationDestination(
            icon: Icon(Icons.draw_outlined),
            selectedIcon: Icon(Icons.draw),
            label: 'Script & Write',
          ),
          NavigationDestination(
            icon: Icon(Icons.extension_outlined),
            selectedIcon: Icon(Icons.extension),
            label: 'Games',
          ),
          NavigationDestination(
            icon: Icon(Icons.fact_check_outlined),
            selectedIcon: Icon(Icons.fact_check),
            label: '4-Skill Tests',
          ),
        ],
      ),
    );
  }
}
