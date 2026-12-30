import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../l10n/app_localizations.dart';
import '../../authentication/domain/auth_repository.dart';
import '../domain/product.dart';

final _productsProvider = StreamProvider.autoDispose<List<Product>>(
  (ref) => ref.watch(marketProvider).products(),
);

final _cartProvider = StreamProvider.autoDispose<Map<String, int>>((ref) {
  final user = ref.watch(authProvider).currentUser;
  if (user == null) return Stream.value(const {});
  return ref.watch(marketProvider).cart(user.id);
});

final _wishProvider = StreamProvider.autoDispose<Set<String>>((ref) {
  final user = ref.watch(authProvider).currentUser;
  if (user == null) return Stream.value(const {});
  return ref.watch(marketProvider).wishlist(user.id);
});

enum _View { products, wishlist, cart }

class MarketView extends ConsumerStatefulWidget {
  const MarketView({super.key});
  @override
  ConsumerState<MarketView> createState() => _MarketState();
}

class _MarketState extends ConsumerState<MarketView> {
  _View _view = _View.products;
  String _query = '';
  String? _category;

  String _money(int minor, String currency) {
    final format = NumberFormat.simpleCurrency(
      locale: AppLocalizations.of(context)!.localeName,
      name: currency,
    );
    return format.format(minor / pow(10, format.decimalDigits ?? 2));
  }

  void _write(Future<void> Function(MarketRepository, String userId) action) {
    final messenger = ScaffoldMessenger.of(context);
    final failed = AppLocalizations.of(context)!.errSave;
    final user = ref.read(authProvider).currentUser!;
    unawaited(
      action(ref.read(marketProvider), user.id).catchError((Object _) {
        messenger.showSnackBar(SnackBar(content: Text(failed)));
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final cart = ref.watch(_cartProvider).value ?? const <String, int>{};
    final wished = ref.watch(_wishProvider).value ?? const <String>{};
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: SegmentedButton<_View>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(value: _View.products, label: Text(l.products)),
              ButtonSegment(value: _View.wishlist, label: Text(l.wishlist)),
              ButtonSegment(value: _View.cart, label: Text(l.cart)),
            ],
            selected: {_view},
            onSelectionChanged: (s) => setState(() => _view = s.first),
          ),
        ),
        Expanded(
          child: ref
              .watch(_productsProvider)
              .when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, __) => Center(child: Text(l.errGeneric)),
                data: (all) => _view == _View.cart
                    ? _cart(all, cart, l)
                    : _list(all, cart, wished, l),
              ),
        ),
      ],
    );
  }

  Widget _list(
    List<Product> all,
    Map<String, int> cart,
    Set<String> wished,
    AppLocalizations l,
  ) {
    final browsing = _view == _View.products;
    final categories = {
      for (final p in all)
        if (p.category.isNotEmpty) p.category,
    };
    final shown = all.where((p) {
      if (!browsing) return wished.contains(p.id);
      return (_category == null || p.category == _category) &&
          p.name.toLowerCase().contains(_query.toLowerCase());
    }).toList();
    return ListView(
      children: [
        if (browsing) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: TextFormField(
              initialValue: _query,
              decoration: InputDecoration(
                labelText: l.searchProducts,
                prefixIcon: const Icon(Icons.search),
              ),
              onChanged: (v) => setState(() => _query = v.trim()),
            ),
          ),
          if (categories.isNotEmpty)
            Wrap(
              spacing: 8,
              children: [
                for (final c in [null, ...categories])
                  ChoiceChip(
                    label: Text(c ?? l.all),
                    selected: _category == c,
                    onSelected: (_) => setState(() => _category = c),
                  ),
              ],
            ),
        ],
        if (shown.isEmpty) Center(child: Text(l.noProducts)),
        for (final p in shown)
          ListTile(
            key: ValueKey(p.id),
            leading: _image(p),
            title: Text(p.name),
            subtitle: Text(
              p.stock > 0 ? _money(p.priceMinor, p.currency) : l.outOfStock,
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: l.wishlist,
                  icon: Icon(
                    wished.contains(p.id)
                        ? Icons.favorite
                        : Icons.favorite_border,
                  ),
                  onPressed: () => _write(
                    (repo, uid) =>
                        repo.setWished(uid, p.id, !wished.contains(p.id)),
                  ),
                ),
                IconButton(
                  tooltip: l.addToCart,
                  icon: const Icon(Icons.add_shopping_cart),
                  onPressed: (cart[p.id] ?? 0) >= min(p.stock, 99)
                      ? null
                      : () => _write(
                          (repo, uid) => repo.setQuantity(
                            uid,
                            p.id,
                            (cart[p.id] ?? 0) + 1,
                          ),
                        ),
                ),
              ],
            ),
            onTap: () => showModalBottomSheet<void>(
              context: context,
              builder: (_) => SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Text('${p.name}\n\n${p.description}'),
              ),
            ),
          ),
      ],
    );
  }

  Widget _cart(List<Product> all, Map<String, int> cart, AppLocalizations l) {
    if (cart.isEmpty) return Center(child: Text(l.noProducts));
    final byId = {for (final p in all) p.id: p};
    // One total per currency; unavailable items are not counted.
    final totals = <String, int>{};
    for (final entry in cart.entries) {
      final p = byId[entry.key];
      if (p == null || p.stock <= 0) continue;
      totals[p.currency] =
          (totals[p.currency] ?? 0) + p.priceMinor * entry.value;
    }
    return ListView(
      children: [
        for (final entry in cart.entries)
          ListTile(
            key: ValueKey(entry.key),
            title: Text(byId[entry.key]?.name ?? l.unavailable),
            subtitle: byId[entry.key] == null
                ? null
                : Text(
                    byId[entry.key]!.stock > 0
                        ? _money(
                            byId[entry.key]!.priceMinor,
                            byId[entry.key]!.currency,
                          )
                        : l.outOfStock,
                  ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: l.decrease,
                  icon: const Icon(Icons.remove),
                  onPressed: () => _write(
                    (repo, uid) =>
                        repo.setQuantity(uid, entry.key, entry.value - 1),
                  ),
                ),
                Text('${entry.value}'),
                IconButton(
                  tooltip: l.increase,
                  icon: const Icon(Icons.add),
                  onPressed: entry.value >= min(byId[entry.key]?.stock ?? 0, 99)
                      ? null
                      : () => _write(
                          (repo, uid) =>
                              repo.setQuantity(uid, entry.key, entry.value + 1),
                        ),
                ),
              ],
            ),
          ),
        for (final t in totals.entries)
          ListTile(
            title: Text(l.total),
            trailing: Text(_money(t.value, t.key)),
          ),
      ],
    );
  }

  Widget _image(Product p) => SizedBox(
    width: 48,
    child: p.imageUrl.startsWith('https://')
        ? Image.network(
            p.imageUrl,
            errorBuilder: (_, __, ___) => const Icon(Icons.broken_image),
          )
        : const Icon(Icons.shopping_bag_outlined),
  );
}
