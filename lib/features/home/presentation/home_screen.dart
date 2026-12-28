import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/settings.dart';
import '../../authentication/domain/auth_repository.dart';
import '../../../l10n/app_localizations.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});
  @override
  ConsumerState<HomeScreen> createState() => _HomeState();
}

class _HomeState extends ConsumerState<HomeScreen> {
  int _tab = 0;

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
      appBar: AppBar(title: Text(tabs[_tab].$2)),
      body: _tab == 4 ? _settings(l) : Center(child: Text(l.soon)),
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

  Widget _settings(AppLocalizations l) {
    final names = {
      ThemeMode.system: l.system,
      ThemeMode.light: l.light,
      ThemeMode.dark: l.dark,
    };
    return ListView(padding: const EdgeInsets.all(20), children: [
      Text(l.theme),
      const SizedBox(height: 8),
      SegmentedButton<ThemeMode>(
        segments: [
          for (final e in names.entries)
            ButtonSegment(value: e.key, label: Text(e.value)),
        ],
        selected: {ref.watch(themeProvider)},
        onSelectionChanged: (s) => ref.read(themeProvider.notifier).set(s.first),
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
    ]);
  }
}
