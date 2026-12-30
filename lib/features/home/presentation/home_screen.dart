import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/services/settings.dart';
import '../../authentication/domain/auth_repository.dart';
import '../../../l10n/app_localizations.dart';
import 'modules.dart';
import '../../profile/presentation/profile_section.dart';
import '../../marketplace/presentation/market_view.dart';
import '../../discover/presentation/news_view.dart';
import '../../entertainment/presentation/movies_view.dart';
import '../../productivity/presentation/tasks_view.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});
  @override
  ConsumerState<HomeScreen> createState() => _HomeState();
}

class _HomeState extends ConsumerState<HomeScreen> {
  int _tab = 0;
  int _explore = 0;

  void _open(Module m) {
    if (m.id == 'connect') {
      context.push('/home/connect');
      return;
    }
    setState(() {
      _tab = m.tab;
      _explore = m.section;
    });
  }

  Future<void> _search() async {
    final id = await context.push<String>('/home/search');
    if (id == null || !mounted) return;
    _open(
      modulesOf(AppLocalizations.of(context)!).firstWhere((m) => m.id == id),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final tabs = [
      (Icons.home_outlined, l.home),
      (Icons.task_alt, l.tasks),
      (Icons.auto_awesome, l.ai),
      (Icons.explore_outlined, l.explore),
      (Icons.person_outline, l.profile),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(tabs[_tab].$2),
        actions: [
          IconButton(
            tooltip: l.search,
            icon: const Icon(Icons.search),
            onPressed: _search,
          ),
          IconButton(
            tooltip: l.connect,
            icon: const Icon(Icons.forum_outlined),
            onPressed: () => context.push('/home/connect'),
          ),
          IconButton(
            tooltip: l.notifications,
            icon: const Icon(Icons.notifications_none),
            onPressed: () => context.push('/home/notifications'),
          ),
        ],
      ),
      body: switch (_tab) {
        0 => _dashboard(l),
        1 => const TasksView(),
        3 => _exploreView(l),
        4 => _settings(l),
        _ => Center(child: Text(l.soon)),
      },
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: [
          for (final (icon, label) in tabs)
            NavigationDestination(icon: Icon(icon), label: label),
        ],
      ),
    );
  }

  Widget _dashboard(AppLocalizations l) => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      Text(l.greeting, style: Theme.of(context).textTheme.headlineMedium),
      const SizedBox(height: 16),
      FilledButton.icon(
        onPressed: () => setState(() => _tab = 2),
        icon: const Icon(Icons.auto_awesome),
        label: Text(l.askAi),
      ),
      const SizedBox(height: 16),
      for (final m in modulesOf(l))
        Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 8,
            ),
            leading: Icon(m.icon, color: m.color, size: 32),
            title: Text(m.title),
            subtitle: Text(m.subtitle),
            onTap: () => _open(m),
          ),
        ),
    ],
  );

  Widget _exploreView(AppLocalizations l) => DefaultTabController(
    length: 3,
    initialIndex: _explore,
    child: Column(
      children: [
        TabBar(
          onTap: (i) => _explore = i,
          tabs: [
            Tab(text: l.market),
            Tab(text: l.discover),
            Tab(text: l.movies),
          ],
        ),
        Expanded(
          child: TabBarView(
            children: [
              const MarketView(),
              const NewsView(),
              const MoviesView(),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _settings(AppLocalizations l) {
    final names = {
      ThemeMode.system: l.system,
      ThemeMode.light: l.light,
      ThemeMode.dark: l.dark,
    };
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const ProfileSection(),
        const SizedBox(height: 24),
        Text(l.theme),
        const SizedBox(height: 8),
        SegmentedButton<ThemeMode>(
          segments: [
            for (final e in names.entries)
              ButtonSegment(value: e.key, label: Text(e.value)),
          ],
          selected: {ref.watch(themeProvider)},
          onSelectionChanged: (s) =>
              ref.read(themeProvider.notifier).set(s.first),
        ),
        const SizedBox(height: 24),
        Text(l.language),
        const SizedBox(height: 8),
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'en', label: Text('English')),
            ButtonSegment(value: 'ar', label: Text('العربية')),
          ],
          selected: {Localizations.localeOf(context).languageCode},
          onSelectionChanged: (s) =>
              ref.read(localeProvider.notifier).set(s.first),
        ),
        const SizedBox(height: 32),
        OutlinedButton(
          onPressed: () => ref.read(authProvider).signOut(),
          child: Text(l.signOut),
        ),
      ],
    );
  }
}
