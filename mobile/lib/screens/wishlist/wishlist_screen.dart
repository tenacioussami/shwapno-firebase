import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/catalog_provider.dart';
import '../../providers/shop_provider.dart';
import '../../widgets/common.dart';
import '../../widgets/product_card.dart';

class WishlistScreen extends StatelessWidget {
  const WishlistScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final shop = context.watch<ShopProvider>();
    final products = context
        .watch<CatalogProvider>()
        .products
        .where((p) => shop.wishlist.contains(p.id))
        .toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Your favourites')),
      body: products.isEmpty
          ? const EmptyState(
              icon: Icons.favorite_border,
              title: 'Save a little goodness',
              subtitle: 'Tap a heart on any product to keep it here.',
            )
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                if (shop.syncError != null) Notice(shop.syncError!),
                ProductGrid(products),
              ],
            ),
    );
  }
}
