import 'package:flutter_riverpod/flutter_riverpod.dart';

class Article {
  const Article({required this.title, required this.url, this.source = ''});
  final String title;
  final String url;
  final String source;
}

abstract interface class NewsRepository {
  bool get configured;

  /// Headlines for [category], or search results when [query] is not empty.
  Future<List<Article>> find(String query, String category, String language);
  Stream<List<Article>> bookmarks(String userId);
  Future<void> setSaved(String userId, Article article, bool saved);
}

final newsProvider = Provider<NewsRepository>(
  (ref) => throw UnimplementedError(),
);
