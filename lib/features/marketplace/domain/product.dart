import 'package:flutter_riverpod/flutter_riverpod.dart';

class Product {
  const Product(
      {required this.id,
      required this.name,
      required this.priceMinor,
      this.currency = 'USD',
      this.description = '',
      this.category = '',
      this.imageUrl = '',
      this.stock = 0});
  final String id;
  final String name;

  /// Price in the currency's smallest unit, to avoid rounding errors.
  final int priceMinor;
  final String currency;
  final String description;
  final String category;
  final String imageUrl;
  final int stock;
}

abstract interface class MarketRepository {
  Stream<List<Product>> products();

  /// Product id to quantity. Prices always come from the catalog.
  Stream<Map<String, int>> cart(String userId);
  Stream<Set<String>> wishlist(String userId);

  /// A quantity of zero removes the item.
  Future<void> setQuantity(String userId, String productId, int quantity);
  Future<void> setWished(String userId, String productId, bool wished);
}

final marketProvider =
    Provider<MarketRepository>((ref) => throw UnimplementedError());
