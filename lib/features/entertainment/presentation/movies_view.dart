import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../authentication/domain/auth_repository.dart';
import '../domain/movie.dart';
import 'movie_details_screen.dart';

final _resultsProvider = FutureProvider.autoDispose
    .family<List<Movie>, (String, String)>(
      (ref, key) => ref.watch(moviesProvider).find(key.$1, key.$2),
    );

final _watchlistProvider = StreamProvider.autoDispose<List<Movie>>((ref) {
  final user = ref.watch(authProvider).currentUser;
  if (user == null) return Stream.value(const []);
  return ref.watch(moviesProvider).watchlist(user.id);
});

class MoviesView extends ConsumerStatefulWidget {
  const MoviesView({super.key});
  @override
  ConsumerState<MoviesView> createState() => _MoviesState();
}

class _MoviesState extends ConsumerState<MoviesView> {
  bool _saved = false;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final watchlist = ref.watch(_watchlistProvider);
    final ids = {for (final m in watchlist.value ?? const <Movie>[]) m.id};
    final configured = ref.watch(moviesProvider).configured;
    final source = _saved
        ? watchlist
        : configured
        ? ref.watch(_resultsProvider((_query, l.localeName)))
        : null;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: SegmentedButton<bool>(
            segments: [
              ButtonSegment(value: false, label: Text(l.trending)),
              ButtonSegment(value: true, label: Text(l.watchlist)),
            ],
            selected: {_saved},
            onSelectionChanged: (s) => setState(() => _saved = s.first),
          ),
        ),
        if (!_saved)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: TextFormField(
              initialValue: _query,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                labelText: l.searchMovies,
                prefixIcon: const Icon(Icons.search),
              ),
              onFieldSubmitted: (v) => setState(() => _query = v.trim()),
            ),
          ),
        Expanded(
          child: source == null
              ? Center(child: Text(l.noToken, textAlign: TextAlign.center))
              : source.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (_, __) => Center(child: Text(l.moviesError)),
                  data: (movies) => movies.isEmpty
                      ? Center(child: Text(l.noMovies))
                      : ListView(
                          children: [
                            for (final m in movies)
                              _tile(m, ids.contains(m.id), l),
                          ],
                        ),
                ),
        ),
        Padding(
          padding: const EdgeInsets.all(8),
          child: Text(
            l.tmdbNotice,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    );
  }

  Widget _tile(Movie m, bool saved, AppLocalizations l) => ListTile(
    key: ValueKey(m.id),
    leading: SizedBox(
      width: 40,
      child: m.poster == null
          ? const Icon(Icons.movie_outlined)
          : Image.network(
              'https://image.tmdb.org/t/p/w92${m.poster}',
              errorBuilder: (_, __, ___) => const Icon(Icons.broken_image),
            ),
    ),
    title: Text(m.title),
    subtitle: Text('★ ${m.rating.toStringAsFixed(1)}   ${m.released}'),
    trailing: IconButton(
      tooltip: saved ? l.remove : l.save,
      icon: Icon(saved ? Icons.bookmark : Icons.bookmark_border),
      onPressed: () {
        final user = ref.read(authProvider).currentUser!;
        final messenger = ScaffoldMessenger.of(context);
        unawaited(
          ref.read(moviesProvider).setSaved(user.id, m, !saved).catchError((
            Object _,
          ) {
            messenger.showSnackBar(SnackBar(content: Text(l.errSave)));
          }),
        );
      },
    ),
    onTap: () => Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => MovieDetailsScreen(m))),
  );
}
