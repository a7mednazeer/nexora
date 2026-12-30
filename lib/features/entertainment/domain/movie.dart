import 'package:flutter_riverpod/flutter_riverpod.dart';

class Movie {
  const Movie({
    required this.id,
    required this.title,
    this.overview = '',
    this.poster,
    this.rating = 0,
    this.released = '',
  });
  final int id;
  final String title;
  final String overview;
  final String? poster;
  final double rating;
  final String released;
}

class MovieDetails {
  const MovieDetails({
    this.cast = const [],
    this.trailers = const [],
    this.similar = const [],
  });
  final List<({String name, String role})> cast;
  final List<({String title, String youtubeKey})> trailers;
  final List<Movie> similar;
}

abstract interface class MovieRepository {
  Future<MovieDetails> details(int id, String language);

  bool get configured;

  /// Trending movies when [query] is empty.
  Future<List<Movie>> find(String query, String language);
  Stream<List<Movie>> watchlist(String userId);
  Future<void> setSaved(String userId, Movie movie, bool saved);
}

final moviesProvider = Provider<MovieRepository>(
  (ref) => throw UnimplementedError(),
);
