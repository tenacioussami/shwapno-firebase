import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/catalog_provider.dart';
import '../../providers/shop_provider.dart';
import '../../utils/app_colors.dart';
import '../../utils/constants.dart';
import '../../widgets/common.dart';
import '../../widgets/product_card.dart';
import '../checkout/checkout_screen.dart';

class CartScreen extends StatefulWidget {
  final VoidCallback? shopMore;
  const CartScreen({super.key, this.shopMore});
  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final coupon = TextEditingController();
  @override
  void dispose() {
    coupon.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shop = context.watch<ShopProvider>();
    final catalog = context.watch<CatalogProvider>();
    final products = catalog.products
        .where((p) => shop.cart.containsKey(p.id))
        .toList();
    final quote = shop.quote(products);
    if (shop.cart.isEmpty) {
      return EmptyState(
        icon: Icons.shopping_bag_outlined,
        title: 'Your basket is feeling light',
        subtitle: 'Fill it with a few fresh favourites.',
        action: widget.shopMore == null
            ? null
            : FilledButton(
                onPressed: widget.shopMore,
                child: const Text('Explore groceries'),
              ),
      );
    }
    final missing = shop.cart.keys
        .where((id) => catalog.byId(id) == null)
        .toList();
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'Your fresh basket',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        Text(
          '${shop.count} items, plenty of goodness',
          style: const TextStyle(color: AppColors.muted),
        ),
        const SizedBox(height: 20),
        ...missing.map(
          (id) => Card(
            child: ListTile(
              title: const Text('Unavailable product'),
              subtitle: Text(id),
              trailing: IconButton(
                tooltip: 'Remove unavailable product',
                icon: const Icon(Icons.delete_outline),
                onPressed: () => shop.remove(id),
              ),
            ),
          ),
        ),
        ...products.map(
          (p) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: SizedBox(
                        width: 75,
                        height: 85,
                        child: ProductImage(p),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.name,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          Text(
                            p.unit,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.muted,
                            ),
                          ),
                          Text(
                            bdt(p.salePrice * shop.cart[p.id]!),
                            style: const TextStyle(
                              color: AppColors.green,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Row(
                            children: [
                              IconButton(
                                tooltip: 'Decrease ${p.name}',
                                onPressed: () =>
                                    shop.quantity(p, shop.cart[p.id]! - 1),
                                icon: const Icon(Icons.remove_circle_outline),
                              ),
                              Text('${shop.cart[p.id]}'),
                              IconButton(
                                tooltip: 'Increase ${p.name}',
                                onPressed: () {
                                  try {
                                    shop.quantity(p, shop.cart[p.id]! + 1);
                                  } catch (e) {
                                    message(context, e);
                                  }
                                },
                                icon: const Icon(Icons.add_circle_outline),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Remove ${p.name}',
                      onPressed: () => shop.remove(p.id),
                      icon: const Icon(
                        Icons.delete_outline,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: coupon,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(hintText: 'Coupon code'),
              ),
            ),
            const SizedBox(width: 10),
            FilledButton(
              onPressed: () {
                try {
                  shop.applyCoupon(coupon.text, catalog.products);
                  message(
                    context,
                    shop.coupon.isEmpty
                        ? 'Coupon removed'
                        : 'Coupon applied to estimate',
                  );
                } catch (e) {
                  message(context, e);
                }
              },
              child: const Text('Apply'),
            ),
          ],
        ),
        const Notice(
          'WELCOME10: 10% off your first order, minimum ৳500, up to ৳150. Free standard delivery from ৳1,000. Eligibility is checked at checkout.',
        ),
        const SectionTitle('Basket summary'),
        SummaryRow('Subtotal', bdt(quote.subtotal)),
        SummaryRow('Savings', '-${bdt(quote.discount)}'),
        SummaryRow('Standard delivery', bdt(quote.delivery)),
        const Divider(height: 30),
        SummaryRow('Estimated total', bdt(quote.total), bold: true),
        const SizedBox(height: 22),
        FilledButton(
          onPressed: missing.isNotEmpty
              ? null
              : () => open(context, const CheckoutScreen()),
          child: const Text('Proceed to checkout'),
        ),
      ],
    );
  }
}

class SummaryRow extends StatelessWidget {
  final String label, value;
  final bool bold;
  const SummaryRow(this.label, this.value, {super.key, this.bold = false});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        Expanded(child: Text(label)),
        Text(
          value,
          style: TextStyle(
            fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
            fontSize: bold ? 21 : 14,
            color: bold ? AppColors.green : null,
          ),
        ),
      ],
    ),
  );
}
