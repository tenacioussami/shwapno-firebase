import 'package:material_ui/material_ui.dart';

import '../../utils/constants.dart';
import '../../utils/app_colors.dart';
import '../../widgets/common.dart';
import '../home/home_screen.dart';
import '../products/product_listing_screen.dart';

class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key});
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      Text(
        'Aisles of goodness',
        style: Theme.of(context).textTheme.headlineMedium,
      ),
      const SizedBox(height: 8),
      const Text('Everything your home needs, all together.'),
      const SizedBox(height: 24),
      ...Config.categories.map(
        (category) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Card(
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 12,
              ),
              leading: CircleAvatar(
                backgroundColor: AppColors.lightGreen,
                child: Icon(categoryIcon(category), color: AppColors.green),
              ),
              title: Text(
                category,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () =>
                  open(context, ProductListingScreen(category: category)),
            ),
          ),
        ),
      ),
    ],
  );
}
