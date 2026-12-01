import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/product.dart';
import '../../providers/catalog_provider.dart';
import '../../providers/shop_provider.dart';
import '../../utils/app_colors.dart';
import '../../utils/constants.dart';
import '../../widgets/common.dart';
import '../../widgets/product_card.dart';

class ProductDetailsScreen extends StatefulWidget {
  final Product product;
  const ProductDetailsScreen(this.product, {super.key});
  @override
  State<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen> {
  int quantity = 1;
  @override
  void initState() {
    super.initState();
    context.read<ShopProvider>().viewed(widget.product.id);
  }

  @override
  Widget build(BuildContext context) {
    final p =
        context.watch<CatalogProvider>().byId(widget.product.id) ??
        widget.product;
    final shop = context.watch<ShopProvider>();
    return Scaffold(
      appBar: AppBar(
        title: Text(p.category),
        actions: [
          IconButton(
            tooltip: 'Save product',
            onPressed: () => attempt(context, () => shop.toggleWish(p.id)),
            icon: Icon(
              shop.wishlist.contains(p.id)
                  ? Icons.favorite
                  : Icons.favorite_border,
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: ProductImage(p, height: 300),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: Text(
                  p.name,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
              ),
              Text(
                '★ ${p.rating}',
                style: const TextStyle(
                  color: AppColors.green,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          Text(
            '${p.unit}  ·  ${p.stock > 0 ? '${p.stock} in stock' : 'Out of stock'}',
            style: const TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Text(
                bdt(p.salePrice),
                style: const TextStyle(
                  color: AppColors.green,
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 12),
              if (p.discount > 0)
                Text(
                  '${bdt(p.price)}  •  Save ${p.discount}%',
                  style: const TextStyle(color: AppColors.muted),
                ),
            ],
          ),
          const SectionTitle('A little about this pick'),
          Text(p.description),
          Row(
            children: [
              IconButton(
                tooltip: 'Decrease quantity',
                onPressed: quantity > 1
                    ? () => setState(() => quantity--)
                    : null,
                icon: const Icon(Icons.remove_circle_outline),
              ),
              Text(
                '$quantity',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              IconButton(
                tooltip: 'Increase quantity',
                onPressed: quantity < p.stock && quantity < 99
                    ? () => setState(() => quantity++)
                    : null,
                icon: const Icon(Icons.add_circle_outline),
              ),
              const Spacer(),
              Text('Total ${bdt(p.salePrice * quantity)}'),
            ],
          ),
          FilledButton.icon(
            onPressed: p.stock == 0
                ? null
                : () {
                    try {
                      shop.add(p, quantity);
                      message(context, 'Added to your basket');
                    } catch (e) {
                      message(context, e);
                    }
                  },
            icon: const Icon(Icons.shopping_bag_outlined),
            label: const Text('Add to cart'),
          ),
          const SectionTitle('Customer reviews'),
          ...p.reviews.map(
            (r) => Card(
              child: ListTile(
                title: Text('${r['name']}  ★ ${r['rating']}'),
                subtitle: Text(r['text'] ?? ''),
              ),
            ),
          ),
          const SectionTitle('You may also like'),
          ProductGrid(
            context
                .read<CatalogProvider>()
                .products
                .where((x) => x.category == p.category && x.id != p.id)
                .take(4)
                .toList(),
          ),
        ],
      ),
    );
  }
}
