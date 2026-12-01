import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/catalog_provider.dart';
import '../providers/shop_provider.dart';
import '../utils/app_colors.dart';
import '../utils/constants.dart';
import 'common.dart';

class AiResultCard extends StatelessWidget {
  final Map<String, dynamic> result;
  final bool showReply;
  const AiResultCard(this.result, {super.key, this.showReply = true});
  @override
  Widget build(BuildContext context) {
    final items = (result['items'] as List? ?? []).cast<Map<String, dynamic>>();
    final recipe = result['recipe'] as Map<String, dynamic>?;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showReply) Text(result['reply'] ?? ''),
        if (recipe != null) ...[
          const SizedBox(height: 16),
          Text(recipe['title'], style: Theme.of(context).textTheme.titleLarge),
          Text('${recipe['minutes']} minutes'),
          const SectionTitle('Ingredients'),
          ...(recipe['ingredients'] as List).map((s) => Text('• $s')),
          const SectionTitle('Let’s cook'),
          ...List.generate(
            (recipe['steps'] as List).length,
            (i) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text('${i + 1}. ${recipe['steps'][i]}'),
            ),
          ),
          if ((recipe['missing_ingredients'] as List).isNotEmpty) ...[
            const SectionTitle('Missing ingredients'),
            ...(recipe['missing_ingredients'] as List).map((s) => Text('• $s')),
          ],
        ],
        if (items.isNotEmpty) ...[
          const SizedBox(height: 16),
          ...items.map(
            (item) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  Expanded(
                    child: Text('${item['name']} × ${item['quantity']}'),
                  ),
                  Text(
                    bdt(
                      toPaisa(item['unit_price']) * (item['quantity'] as int),
                    ),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.green,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (result['quote'] != null)
            Text(
              'Estimated with standard delivery: ${bdt(toPaisa(result['quote']['total']))}',
              style: const TextStyle(fontSize: 12, color: AppColors.muted),
            ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: () {
              final shop = context.read<ShopProvider>(),
                  catalog = context.read<CatalogProvider>();
              try {
                for (final item in items) {
                  final p = catalog.byId(item['product_id']);
                  if (p == null ||
                      (shop.cart[p.id] ?? 0) + (item['quantity'] as int) >
                          p.stock ||
                      (shop.cart[p.id] ?? 0) + (item['quantity'] as int) > 99) {
                    throw Exception(
                      'Some suggested quantities are unavailable. Refresh the catalog.',
                    );
                  }
                }
                for (final item in items) {
                  shop.add(
                    catalog.byId(item['product_id'])!,
                    item['quantity'] as int,
                  );
                }
                message(context, 'Suggested items added to your basket');
              } catch (e) {
                message(context, e);
              }
            },
            icon: const Icon(Icons.add_shopping_cart),
            label: Text(
              recipe == null
                  ? 'Add suggested items'
                  : 'Add missing ingredients',
            ),
          ),
        ],
      ],
    );
  }
}
