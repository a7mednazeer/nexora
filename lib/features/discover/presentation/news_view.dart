import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../l10n/app_localizations.dart';
import '../../authentication/domain/auth_repository.dart';
import '../domain/article.dart';

final _feedProvider = FutureProvider.autoDispose
    .family<List<Article>, (String, String, String)>(
      (ref, k) => ref.watch(newsProvider).find(k.$1, k.$2, k.$3),
    );

final _bookmarksProvider = StreamProvider.autoDispose<List<Article>>((ref) {
  final user = ref.watch(authProvider).currentUser;
  if (user == null) return Stream.value(const []);
  return ref.watch(newsProvider).bookmarks(user.id);
});

class NewsView extends ConsumerStatefulWidget {
  const NewsView({super.key});
  @override
  ConsumerState<NewsView> createState() => _NewsState();
}

class _NewsState extends ConsumerState<NewsView> {
  bool _saved = false;
  String _query = '';
  String _category = 'general';

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final bookmarks = ref.watch(_bookmarksProvider);
    final urls = {for (final a in bookmarks.value ?? const <Article>[]) a.url};
    final key = (_query, _category, l.localeName);
    final source = _saved
        ? bookmarks
        : ref.watch(newsProvider).configured
        ? ref.watch(_feedProvider(key))
        : null;
    final categories = {
      'general': l.general,
      'world': l.world,
      'business': l.business,
      'technology': l.technology,
      'entertainment': l.entertainment,
      'sports': l.sports,
      'science': l.science,
      'health': l.health,
    };
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: SegmentedButton<bool>(
            segments: [
              ButtonSegment(value: false, label: Text(l.headlines)),
              ButtonSegment(value: true, label: Text(l.bookmarks)),
            ],
            selected: {_saved},
            onSelectionChanged: (s) => setState(() => _saved = s.first),
          ),
        ),
        if (!_saved) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: TextFormField(
              initialValue: _query,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                labelText: l.searchNews,
                prefixIcon: const Icon(Icons.search),
              ),
              onFieldSubmitted: (v) =>
                  setState(() => _query = v.replaceAll('"', '').trim()),
            ),
          ),
          if (_query.isEmpty)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  for (final c in categories.entries)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ChoiceChip(
                        label: Text(c.value),
                        selected: _category == c.key,
                        onSelected: (_) => setState(() => _category = c.key),
                      ),
                    ),
                ],
              ),
            ),
        ],
        Expanded(
          child: source == null
              ? Center(child: Text(l.noNewsKey, textAlign: TextAlign.center))
              : source.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (_, __) => Center(child: Text(l.newsError)),
                  data: (articles) => RefreshIndicator(
                    onRefresh: () async => ref.invalidate(_feedProvider(key)),
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        if (articles.isEmpty) Center(child: Text(l.noArticles)),
                        for (final a in articles)
                          _tile(a, urls.contains(a.url), l),
                      ],
                    ),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _tile(Article a, bool saved, AppLocalizations l) => ListTile(
    key: ValueKey(a.url),
    title: Text(a.title),
    subtitle: Text(a.source),
    trailing: IconButton(
      tooltip: saved ? l.delete : l.save,
      icon: Icon(saved ? Icons.bookmark : Icons.bookmark_border),
      onPressed: () {
        final user = ref.read(authProvider).currentUser!;
        final messenger = ScaffoldMessenger.of(context);
        unawaited(
          ref.read(newsProvider).setSaved(user.id, a, !saved).catchError((
            Object _,
          ) {
            messenger.showSnackBar(SnackBar(content: Text(l.errSave)));
          }),
        );
      },
    ),
    onTap: () async {
      final messenger = ScaffoldMessenger.of(context);
      final uri = Uri.tryParse(a.url);
      var opened = false;
      if (uri != null && (uri.isScheme('https') || uri.isScheme('http'))) {
        opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
      if (!opened) {
        messenger.showSnackBar(SnackBar(content: Text(l.errGeneric)));
      }
    },
  );
}
