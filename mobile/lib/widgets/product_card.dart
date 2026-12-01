import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/product.dart';
import '../providers/shop_provider.dart';
import '../screens/products/product_details_screen.dart';
import '../utils/app_colors.dart';
import '../utils/constants.dart';
import 'common.dart';

class ProductImage extends StatelessWidget {
  final Product product;
  final double? height;
  const ProductImage(this.product, {super.key, this.height});
  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      height: height,
      color: AppColors.lightGreen,
      child: const Center(
        child: Icon(
          Icons.shopping_basket_outlined,
          size: 40,
          color: AppColors.green,
        ),
      ),
    );
    if (product.image.startsWith('https://')) {
      return Image.network(
        product.image,
        height: height,
        width: double.infinity,
        fit: BoxFit.cover,
        cacheWidth: 800,
        errorBuilder: (_, _, _) => fallback,
      );
    }
    return Image.asset(
      product.image,
      height: height,
      width: double.infinity,
      fit: BoxFit.cover,
      cacheWidth: 800,
      errorBuilder: (_, _, _) => fallback,
    );
  }
}

class ProductCard extends StatelessWidget {
  final Product product;
  const ProductCard(this.product, {super.key});
  @override
  Widget build(BuildContext context) {
    final shop = context.watch<ShopProvider>();
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => open(context, ProductDetailsScreen(product)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ProductImage(product),
                  if (product.discount > 0)
                    Positioned(
                      top: 9,
                      left: 9,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.green,
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: Text(
                          '-${product.discount}%',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  Positioned(
                    right: 5,
                    top: 4,
                    child: IconButton.filledTonal(
                      tooltip: 'Save ${product.name}',
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.white.withValues(alpha: .95),
                      ),
                      onPressed: () =>
                          attempt(context, () => shop.toggleWish(product.id)),
                      icon: Icon(
                        shop.wishlist.contains(product.id)
                            ? Icons.favorite
                            : Icons.favorite_border,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    '${product.unit}  ·  ★ ${product.rating}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              bdt(product.salePrice),
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: AppColors.green,
                              ),
                            ),
                            if (product.discount > 0)
                              Text(
                                bdt(product.price),
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: AppColors.muted,
                                  decoration: TextDecoration.lineThrough,
                                ),
                              ),
                          ],
                        ),
                      ),
                      IconButton.filled(
                        tooltip: 'Add ${product.name} to cart',
                        style: IconButton.styleFrom(
                          minimumSize: const Size(44, 44),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: product.stock == 0
                            ? null
                            : () {
                                try {
                                  shop.add(product);
                                  message(
                                    context,
                                    '${product.name} added to cart',
                                  );
                                } catch (e) {
                                  message(context, e);
                                }
                              },
                        icon: const Icon(Icons.add, size: 21),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ProductGrid extends StatelessWidget {
  final List<Product> products;
  const ProductGrid(this.products, {super.key});
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final columns = constraints.maxWidth > 700
          ? 4
          : constraints.maxWidth > 500
          ? 3
          : 2;
      return GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: products.length,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          mainAxisExtent: 260,
        ),
        itemBuilder: (_, i) => ProductCard(products[i]),
      );
    },
  );
}
