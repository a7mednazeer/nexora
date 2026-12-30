import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/product.dart';

class FirestoreMarket implements MarketRepository {
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  @override
  Stream<List<Product>> products() => _db
      .collection('products')
      .limit(100)
      .snapshots()
      .map((snap) => [for (final doc in snap.docs) _read(doc.id, doc.data())]);

  Product _read(String id, Map<String, dynamic> d) => Product(
    id: id,
    name: d['name'] as String? ?? '',
    priceMinor: (d['priceMinor'] as num?)?.toInt() ?? 0,
    currency: d['currency'] as String? ?? 'USD',
    description: d['description'] as String? ?? '',
    category: d['category'] as String? ?? '',
    imageUrl: d['imageUrl'] as String? ?? '',
    stock: (d['stock'] as num?)?.toInt() ?? 0,
  );

  @override
  Stream<Map<String, int>> cart(String userId) => _db
      .collection('users/$userId/cart')
      .snapshots()
      .map(
        (snap) => {
          for (final doc in snap.docs)
            doc.id: (doc.data()['quantity'] as num).toInt(),
        },
      );

  @override
  Stream<Set<String>> wishlist(String userId) => _db
      .collection('users/$userId/wishlist')
      .snapshots()
      .map((snap) => {for (final doc in snap.docs) doc.id});

  @override
  Future<void> setQuantity(
    String userId,
    String productId,
    int quantity,
  ) async {
    final doc = _db.doc('users/$userId/cart/$productId');
    if (quantity <= 0) return doc.delete();
    await doc.set({'quantity': quantity});
  }

  @override
  Future<void> setWished(String userId, String productId, bool wished) async {
    final doc = _db.doc('users/$userId/wishlist/$productId');
    if (!wished) return doc.delete();
    await doc.set({'saved': true});
  }
}
