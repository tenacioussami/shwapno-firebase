import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../utils/app_colors.dart';
import '../../widgets/common.dart';
import '../auth/auth_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final controller = PageController();
  int index = 0;
  final slides = const [
    (
      'Fresh picks.\nHappy everyday.',
      'Your favourite groceries, thoughtfully selected and delivered to your doorstep.',
      'apple',
      Icons.shopping_basket_outlined,
    ),
    (
      'A little help.\nA smarter basket.',
      'Meet your AI shopping companion. Discover recipes and plan groceries around your budget.',
      'spinach',
      Icons.auto_awesome,
    ),
    (
      'Less waiting.\nMore living.',
      'Choose your delivery, keep an eye on your order, and make time for what matters.',
      'orange',
      Icons.local_shipping_outlined,
    ),
  ];
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> finish() async {
    await context.read<SharedPreferences>().setBool('onboarded', true);
    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const AuthScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Brand(),
                TextButton(onPressed: finish, child: const Text('Skip')),
              ],
            ),
          ),
          Expanded(
            child: PageView.builder(
              controller: controller,
              onPageChanged: (i) => setState(() => index = i),
              itemCount: slides.length,
              itemBuilder: (_, i) {
                final s = slides[i];
                return SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: Column(
                    children: [
                      const SizedBox(height: 24),
                      Container(
                        height: 300,
                        decoration: BoxDecoration(
                          color: AppColors.lightGreen,
                          borderRadius: BorderRadius.circular(80),
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(130),
                              child: Image.asset(
                                'assets/products/${s.$3}.jpg',
                                width: 235,
                                height: 235,
                                fit: BoxFit.cover,
                              ),
                            ),
                            Positioned(
                              right: 12,
                              bottom: 15,
                              child: CircleAvatar(
                                radius: 36,
                                backgroundColor: AppColors.green,
                                child: Icon(
                                  s.$4,
                                  color: Colors.white,
                                  size: 34,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 38),
                      Text(
                        s.$1,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineLarge,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        s.$2,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    3,
                    (i) => AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      width: i == index ? 28 : 8,
                      height: 8,
                      margin: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: i == index
                            ? AppColors.green
                            : const Color(0xFFD8E5DA),
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: index == 2
                        ? finish
                        : () => controller.nextPage(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeOut,
                          ),
                    child: Text(index == 2 ? 'Get started' : 'Continue'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
