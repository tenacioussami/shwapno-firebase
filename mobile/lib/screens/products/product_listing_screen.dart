import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/catalog_provider.dart';
import '../../utils/constants.dart';
import '../../widgets/common.dart';
import '../../widgets/product_card.dart';

class ProductListingScreen extends StatefulWidget {
  final String? category;
  final bool offers, autofocus;
  const ProductListingScreen({
    super.key,
    this.category,
    this.offers = false,
    this.autofocus = false,
  });
  @override
  State<ProductListingScreen> createState() => _ProductListingScreenState();
}

class _ProductListingScreenState extends State<ProductListingScreen> {
  String query = '', sort = 'Popular';
  String? category;
  bool offers = false;
  @override
  void initState() {
    super.initState();
    category = widget.category;
    offers = widget.offers;
  }

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<CatalogProvider>();
    final products = catalog.products
        .where(
          (p) =>
              (category == null || p.category == category) &&
              p.name.toLowerCase().contains(query.toLowerCase()) &&
              (!offers || p.discount > 0),
        )
        .toList();
    products.sort(
      (a, b) => sort == 'Price: low'
          ? a.salePrice.compareTo(b.salePrice)
          : sort == 'Price: high'
          ? b.salePrice.compareTo(a.salePrice)
          : b.popularity.compareTo(a.popularity),
    );
    return Scaffold(
      appBar: AppBar(title: Text(category ?? 'All groceries')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextField(
            autofocus: widget.autofocus,
            onChanged: (v) => setState(() => query = v),
            decoration: const InputDecoration(
              hintText: 'Find something fresh…',
              prefixIcon: Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 16),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text('All'),
                  selected: category == null,
                  onSelected: (_) => setState(() => category = null),
                ),
                const SizedBox(width: 8),
                ...Config.categories.map(
                  (c) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(c),
                      selected: category == c,
                      onSelected: (_) => setState(() => category = c),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              FilterChip(
                label: const Text('On sale'),
                selected: offers,
                onSelected: (v) => setState(() => offers = v),
              ),
              const Spacer(),
              DropdownButton<String>(
                value: sort,
                underline: const SizedBox(),
                items: ['Popular', 'Price: low', 'Price: high']
                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
                onChanged: (v) => setState(() => sort = v!),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (catalog.loading) const LinearProgressIndicator(),
          if (catalog.error != null) Notice(catalog.error!),
          Text('${products.length} fresh finds'),
          const SizedBox(height: 16),
          if (products.isEmpty)
            const EmptyState(
              icon: Icons.search_off,
              title: 'No matches just yet',
              subtitle: 'Try another name or change your filters.',
            )
          else
            ProductGrid(products),
        ],
      ),
    );
  }
}
