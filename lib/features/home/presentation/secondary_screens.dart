import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../l10n/app_localizations.dart';
import 'modules.dart';

/// Searches module names for now; content search arrives with each module.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchState();
}

class _SearchState extends State<SearchScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final q = _query.trim().toLowerCase();
    final results = modulesOf(l)
        .where((m) => '${m.title} ${m.subtitle}'.toLowerCase().contains(q))
        .toList();
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          autofocus: true,
          decoration:
              InputDecoration(hintText: l.search, border: InputBorder.none),
          onChanged: (v) => setState(() => _query = v),
        ),
      ),
      body: results.isEmpty
          ? Center(child: Text(l.noResults))
          : ListView(children: [
              for (final m in results)
                ListTile(
                  leading: Icon(m.icon, color: m.color),
                  title: Text(m.title),
                  subtitle: Text(m.subtitle),
                  onTap: () => context.pop(m.id),
                ),
            ]),
    );
  }
}

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l.notifications)),
      body: Center(child: Text(l.noNotifications)),
    );
  }
}

class ConnectScreen extends StatelessWidget {
  const ConnectScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l.connect)),
      body: Center(child: Text(l.soon)),
    );
  }
}
