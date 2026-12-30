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

  Future<Response<Map<String, dynamic>>> _get(
    String path,
    String language, {
    Map<String, dynamic> extra = const {},
  }) =>
      _dio.get<Map<String, dynamic>>(
        path,
        options: Options(
          headers: _isJwt ? {'Authorization': 'Bearer $_token'} : null,
        ),
        queryParameters: {
          if (!_isJwt) 'api_key': _token,
          'language': language,
          ...extra,
        },
      );

  @override
  Future<List<Movie>> find(String query, String language) async {
    final response = await _get(
      query.isEmpty ? '/trending/movie/week' : '/search/movie',
      language,
      extra: {if (query.isNotEmpty) 'query': query},
    );
    return [
      for (final item in response.data!['results'] as List)
        _read(item['id'] as int, item as Map<String, dynamic>,
            poster: 'poster_path', rating: 'vote_average',
            released: 'release_date'),
    ];
  }

  @override
  Future<MovieDetails> details(int id, String language) async {
    final response = await _get(
      '/movie/$id',
      language,
      extra: {'append_to_response': 'credits,videos,similar'},
    );
    final data = response.data ?? const <String, dynamic>{};
    final castList = ((data['credits'] as Map<String, dynamic>?)?['cast']
            as List?) ??
        const [];
    final videosList = ((data['videos'] as Map<String, dynamic>?)?['results']
            as List?) ??
        const [];
    final similarList = ((data['similar'] as Map<String, dynamic>?)?['results']
            as List?) ??
        const [];

    return MovieDetails(
      cast: [
        for (final c in castList.take(12))
          (
            name: (c as Map<String, dynamic>)['name'] as String? ?? '',
            role: c['character'] as String? ?? '',
          ),
      ],
      trailers: [
        for (final v in videosList)
          if ((v as Map<String, dynamic>)['site'] == 'YouTube' &&
              v['type'] == 'Trailer' &&
              (v['key'] as String?)?.isNotEmpty == true)
            (
              title: v['name'] as String? ?? 'Trailer',
              youtubeKey: v['key'] as String,
            ),
      ],
      similar: [
        for (final s in similarList.take(10))
          _read(
            (s as Map<String, dynamic>)['id'] as int,
            s,
            poster: 'poster_path',
            rating: 'vote_average',
            released: 'release_date',
          ),
      ],
    );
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
