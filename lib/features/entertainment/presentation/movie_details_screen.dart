import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../l10n/app_localizations.dart';
import '../domain/movie.dart';

final _detailsProvider = FutureProvider.autoDispose
    .family<MovieDetails, (int, String)>(
      (ref, key) => ref.watch(moviesProvider).details(key.$1, key.$2),
    );

class MovieDetailsScreen extends ConsumerWidget {
  const MovieDetailsScreen(this.movie, {super.key});
  final Movie movie;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final heading = Theme.of(context).textTheme.titleLarge;
    final details = ref.watch(moviesProvider).configured
        ? ref.watch(_detailsProvider((movie.id, l.localeName)))
        : null;
    return Scaffold(
      appBar: AppBar(title: Text(movie.title)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(movie.overview),
          const SizedBox(height: 16),
          if (details == null)
            Text(l.noToken)
          else
            ...details.when(
              loading: () => [const Center(child: CircularProgressIndicator())],
              error: (_, __) => [Text(l.moviesError)],
              data: (d) => [
                if (d.trailers.isNotEmpty) Text(l.trailers, style: heading),
                for (final t in d.trailers.take(3))
                  ListTile(
                    leading: const Icon(Icons.play_circle_outline),
                    title: Text(t.title),
                    onTap: () => launchUrl(
                      Uri.https('www.youtube.com', '/watch', {
                        'v': t.youtubeKey,
                      }),
                      mode: LaunchMode.externalApplication,
                    ),
                  ),
                if (d.cast.isNotEmpty) Text(l.cast, style: heading),
                for (final c in d.cast)
                  ListTile(title: Text(c.name), subtitle: Text(c.role)),
                if (d.similar.isNotEmpty) Text(l.similar, style: heading),
                for (final m in d.similar)
                  ListTile(
                    title: Text(m.title),
                    subtitle: Text(m.released),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => MovieDetailsScreen(m),
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
