import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../providers/auth_provider.dart';
import '../../models/product.dart';
import '../../providers/catalog_provider.dart';
import '../../providers/shop_provider.dart';
import '../../utils/app_colors.dart';
import '../../utils/constants.dart';
import '../../widgets/common.dart';
import '../../widgets/product_card.dart';
import '../products/product_listing_screen.dart';
import '../recipe/recipe_screen.dart';
import '../budget/budget_screen.dart';
import '../wishlist/wishlist_screen.dart';
import '../tracking/orders_screen.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback assistant;
  const HomeScreen({super.key, required this.assistant});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int banner = 0;
  Future<void> location() async {
    final prefs = context.read<SharedPreferences>();
    final value = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(
              title: Text(
                'Where should we deliver?',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            ...[
              'Dhanmondi, Dhaka',
              'Mirpur, Dhaka',
              'Uttara, Dhaka',
              'Gulshan, Dhaka',
              'Banani, Dhaka',
              'Other area',
            ].map(
              (area) => ListTile(
                leading: const Icon(Icons.location_on_outlined),
                title: Text(area),
                onTap: () => Navigator.pop(context, area),
              ),
            ),
          ],
        ),
      ),
    );
    if (value != null) {
      await prefs.setString('delivery_area', value);
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<CatalogProvider>();
    final shop = context.watch<ShopProvider>();
    final user = context.watch<AuthProvider>().user;
    if (catalog.loading && catalog.products.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (catalog.error != null && catalog.products.isEmpty) {
      return EmptyState(
        icon: Icons.wifi_off,
        title: 'Your groceries are a moment away',
        subtitle: catalog.error!,
        action: FilledButton(
          onPressed: catalog.load,
          child: const Text('Try again'),
        ),
      );
    }
    final products = catalog.products;
    final recommendations = [...products]
      ..sort((a, b) {
        final preferred = List<String>.from(
          user?.preferences['categories'] ?? [],
        );
        return (preferred.contains(b.category) ? 1000 : b.popularity).compareTo(
          preferred.contains(a.category) ? 1000 : a.popularity,
        );
      });
    return RefreshIndicator(
      onRefresh: catalog.load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        children: [
          Row(
            children: [
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: location,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'DELIVER TO',
                        style: TextStyle(
                          fontSize: 10,
                          letterSpacing: 1.8,
                          color: AppColors.muted,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on,
                            color: AppColors.green,
                            size: 18,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              context.read<SharedPreferences>().getString(
                                    'delivery_area',
                                  ) ??
                                  'Dhanmondi, Dhaka',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const Icon(Icons.keyboard_arrow_down, size: 20),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Wishlist',
                onPressed: () => open(context, const WishlistScreen()),
                icon: const Icon(Icons.favorite_border),
              ),
              IconButton(
                tooltip: 'Order updates',
                onPressed: () => open(context, const OrdersScreen()),
                icon: const Icon(Icons.notifications_none_rounded),
              ),
            ],
          ),
          const SizedBox(height: 25),
          Text(
            'Fresh finds, ${user?.name.split(' ').first ?? 'fresh days'}.',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 4),
          const Text(
            'A little goodness in every basket.',
            style: TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 20),
          TextField(
            readOnly: true,
            onTap: () =>
                open(context, const ProductListingScreen(autofocus: true)),
            decoration: const InputDecoration(
              hintText: 'Search for fresh groceries',
              prefixIcon: Icon(Icons.search),
              suffixIcon: Icon(Icons.tune, color: AppColors.green),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 195,
            child: PageView(
              onPageChanged: (i) => setState(() => banner = i),
              children: [
                _banner(
                  'FRESH PICKS, EVERY DAY',
                  'Good food.\nBetter days.',
                  'Explore fresh picks',
                  'apple',
                  () => open(
                    context,
                    const ProductListingScreen(category: 'Fruits'),
                  ),
                ),
                _banner(
                  'A LITTLE WELCOME GIFT',
                  'Your first basket,\n10% happier.',
                  'Shop with WELCOME10',
                  'orange',
                  () => open(context, const ProductListingScreen(offers: true)),
                ),
                _banner(
                  'MEET YOUR KITCHEN COMPANION',
                  'A smarter way\nto shop.',
                  'Ask Shwapno AI',
                  'spinach',
                  widget.assistant,
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              3,
              (i) => Container(
                width: i == banner ? 22 : 6,
                height: 6,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                decoration: BoxDecoration(
                  color: i == banner
                      ? AppColors.green
                      : const Color(0xFFD4DED5),
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ),
          ),
          SectionTitle(
            'Shop by category',
            onTap: () => open(context, const ProductListingScreen()),
          ),
          SizedBox(
            height: 110,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: Config.categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 16),
              itemBuilder: (_, i) => SizedBox(
                width: 70,
                child: InkWell(
                  onTap: () => open(
                    context,
                    ProductListingScreen(category: Config.categories[i]),
                  ),
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: AppColors.lightGreen,
                        child: Icon(
                          categoryIcon(Config.categories[i]),
                          size: 27,
                          color: AppColors.green,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        Config.categories[i],
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SectionTitle(
            'Best sellers',
            onTap: () => open(context, const ProductListingScreen()),
          ),
          ProductGrid(products.take(4).toList()),
          const SizedBox(height: 24),
          InkWell(
            onTap: widget.assistant,
            borderRadius: BorderRadius.circular(22),
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.lightGreen,
                borderRadius: BorderRadius.circular(22),
              ),
              child: const Row(
                children: [
                  Icon(Icons.auto_awesome, color: AppColors.green, size: 32),
                  SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Your basket, a little smarter.',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Recipes, budgets & fresh inspiration.',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.green,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.arrow_forward, color: AppColors.green),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => open(context, const RecipeScreen()),
                  icon: const Icon(Icons.restaurant_menu),
                  label: const Text('Recipes'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => open(context, const BudgetScreen()),
                  icon: const Icon(Icons.savings_outlined),
                  label: const Text('Budget plan'),
                ),
              ),
            ],
          ),
          SectionTitle(
            'Recommended for you',
            onTap: () => open(context, const ProductListingScreen()),
          ),
          ProductGrid(recommendations.skip(4).take(4).toList()),
          SectionTitle(
            'Special offers',
            onTap: () =>
                open(context, const ProductListingScreen(offers: true)),
          ),
          ProductGrid(products.where((p) => p.discount >= 10).take(4).toList()),
          if (shop.recent.isNotEmpty) ...[
            const SectionTitle('Recently viewed'),
            ProductGrid(
              shop.recent.map(catalog.byId).whereType<Product>().toList(),
            ),
          ],
          if (Config.demo)
            const Notice(
              'Sample catalog • Prices, stock, reviews and delivery estimates are illustrative. Live orders require the backend.',
            ),
        ],
      ),
    );
  }

  Widget _banner(
    String label,
    String title,
    String cta,
    String image,
    VoidCallback onTap,
  ) => Container(
    margin: const EdgeInsets.symmetric(horizontal: 1),
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: const Color(0xFF126D3B),
      borderRadius: BorderRadius.circular(24),
    ),
    child: Stack(
      children: [
        Positioned(
          right: -27,
          top: -14,
          bottom: -14,
          child: ClipOval(
            child: Image.asset(
              'assets/products/$image.jpg',
              width: 174,
              fit: BoxFit.cover,
            ),
          ),
        ),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF126D3B),
                  const Color(0xFF126D3B).withValues(alpha: 0),
                ],
                stops: const [.5, 1],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: Color(0xFFCCEDD2),
                  fontSize: 9,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 9),
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 27,
                  height: 1.05,
                ),
              ),
              const Spacer(),
              SizedBox(
                height: 36,
                child: FilledButton(
                  onPressed: onTap,
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.green,
                    minimumSize: const Size(44, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 13),
                  ),
                  child: Text(cta, style: const TextStyle(fontSize: 11)),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

IconData categoryIcon(String category) => switch (category) {
  'Fruits' => Icons.apple_outlined,
  'Vegetables' => Icons.eco_outlined,
  'Dairy & Eggs' => Icons.egg_outlined,
  'Meat & Fish' => Icons.set_meal_outlined,
  'Snacks' => Icons.cookie_outlined,
  'Beverages' => Icons.local_cafe_outlined,
  'Bakery' => Icons.bakery_dining_outlined,
  'Household' => Icons.cleaning_services_outlined,
  _ => Icons.rice_bowl_outlined,
};
