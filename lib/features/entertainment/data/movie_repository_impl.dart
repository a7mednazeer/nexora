import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import '../domain/movie.dart';

class TmdbFirestoreMovies implements MovieRepository {
  static const _rawToken = String.fromEnvironment('TMDB_TOKEN');

  static String get _token {
    var t = _rawToken.trim();
    if ((t.startsWith('"') && t.endsWith('"')) ||
        (t.startsWith("'") && t.endsWith("'"))) {
      t = t.substring(1, t.length - 1).trim();
    }
    if (t.toLowerCase().startsWith('bearer ')) {
      t = t.substring(7).trim();
    }
    return t;
  }

  static bool get _isJwt => _token.split('.').length == 3;

  final _dio = Dio(BaseOptions(
    baseUrl: 'https://api.themoviedb.org/3',
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 10),
  ));

  @override
  bool get configured => _token.isNotEmpty;

  @override
  Future<List<Movie>> find(String query, String language) async {
    final response = await _dio.get<Map<String, dynamic>>(
      query.isEmpty ? '/trending/movie/week' : '/search/movie',
      options: Options(
        headers: _isJwt ? {'Authorization': 'Bearer $_token'} : null,
      ),
      queryParameters: {
        if (!_isJwt) 'api_key': _token,
        'language': language,
        if (query.isNotEmpty) 'query': query,
      },
    );
    return [
      for (final item in response.data!['results'] as List)
        _read(item['id'] as int, item as Map<String, dynamic>,
            poster: 'poster_path', rating: 'vote_average',
            released: 'release_date'),
    ];
  }

  Movie _read(int id, Map<String, dynamic> d,
          {String poster = 'poster',
          String rating = 'rating',
          String released = 'released'}) =>
      Movie(
        id: id,
        title: d['title'] as String? ?? '',
        overview: d['overview'] as String? ?? '',
        poster: d[poster] as String?,
        rating: (d[rating] as num?)?.toDouble() ?? 0,
        released: d[released] as String? ?? '',
      );

  CollectionReference<Map<String, dynamic>> _list(String userId) =>
      FirebaseFirestore.instance.collection('users/$userId/watchlist');

  @override
  Stream<List<Movie>> watchlist(String userId) =>
      _list(userId).snapshots().map((snap) => [
            for (final doc in snap.docs)
              _read(int.parse(doc.id), doc.data()),
          ]);

  @override
  Future<void> setSaved(String userId, Movie movie, bool saved) async {
    final doc = _list(userId).doc('${movie.id}');
    if (!saved) return doc.delete();
    await doc.set({
      'title': movie.title,
      'overview': movie.overview,
      'poster': movie.poster,
      'rating': movie.rating,
      'released': movie.released,
    });
  }
}
