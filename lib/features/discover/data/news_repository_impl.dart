import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';

import '../domain/article.dart';

class GNewsFirestoreNews implements NewsRepository {
  static const _key = String.fromEnvironment('GNEWS_KEY');

  final _dio = Dio(
    BaseOptions(
      baseUrl: 'https://gnews.io/api/v4',
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
    ),
  );

  @override
  bool get configured => _key.isNotEmpty;

  @override
  Future<List<Article>> find(
    String query,
    String category,
    String language,
  ) async {
    final response = await _dio.get<Map<String, dynamic>>(
      query.isEmpty ? '/top-headlines' : '/search',
      queryParameters: {
        if (query.isEmpty) 'category': category else 'q': '"$query"',
        'lang': language,
        'apikey': _key,
      },
    );
    return [
      for (final a in response.data!['articles'] as List)
        Article(
          title: a['title'] as String? ?? '',
          url: a['url'] as String? ?? '',
          source: (a['source'] as Map?)?['name'] as String? ?? '',
        ),
    ];
  }

  CollectionReference<Map<String, dynamic>> _saved(String userId) =>
      FirebaseFirestore.instance.collection('users/$userId/bookmarks');

  @override
  Stream<List<Article>> bookmarks(String userId) =>
      _saved(userId).snapshots().map(
        (snap) => [
          for (final doc in snap.docs)
            Article(
              title: doc.data()['title'] as String? ?? '',
              url: doc.data()['url'] as String? ?? '',
              source: doc.data()['source'] as String? ?? '',
            ),
        ],
      );

  @override
  Future<void> setSaved(String userId, Article article, bool saved) async {
    final doc = _saved(userId).doc(Uri.encodeComponent(article.url));
    if (!saved) return doc.delete();
    await doc.set({
      'title': article.title,
      'url': article.url,
      'source': article.source,
    });
  }
}
