import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../widgets/common.dart';
import '../../widgets/ai_result_card.dart';
import '../auth/auth_screen.dart';

class RecipeScreen extends StatefulWidget {
  const RecipeScreen({super.key});
  @override
  State<RecipeScreen> createState() => _RecipeScreenState();
}

class _RecipeScreenState extends State<RecipeScreen> {
  final input = TextEditingController();
  final selected = <String>{};
  bool busy = false;
  String? error;
  Map<String, dynamic>? result;
  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  Future<void> generate() async {
    final ingredients = [
      ...selected,
      input.text.trim(),
    ].where((s) => s.isNotEmpty).join(', ');
    if (ingredients.isEmpty) {
      message(context, 'Choose or enter the ingredients you have.');
      return;
    }
    setState(() {
      busy = true;
      error = null;
      result = null;
    });
    try {
      final data = Map<String, dynamic>.from(
        await context.read<ApiService>().request(
          'ai/recipe/',
          method: 'POST',
          body: {'ingredients': ingredients},
        ),
      );
      if (mounted) setState(() => result = data);
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('A recipe for your day')),
    body: context.watch<AuthProvider>().user == null
        ? EmptyState(
            icon: Icons.restaurant_menu,
            title: 'Make something delicious',
            subtitle: 'Sign in to generate recipes from your ingredients.',
            action: FilledButton(
              onPressed: () => open(context, const AuthScreen()),
              child: const Text('Sign in'),
            ),
          )
        : ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text(
                'What’s in your kitchen?',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 8),
              const Text(
                'Pick what you have. We’ll find a little inspiration.',
              ),
              const SizedBox(height: 22),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children:
                    [
                          'Rice',
                          'Eggs',
                          'Onion',
                          'Tomato',
                          'Potato',
                          'Chicken',
                          'Milk',
                          'Spinach',
                        ]
                        .map(
                          (s) => FilterChip(
                            label: Text(s),
                            selected: selected.contains(s),
                            onSelected: busy
                                ? null
                                : (v) => setState(() {
                                    if (v) {
                                      selected.add(s);
                                    } else {
                                      selected.remove(s);
                                    }
                                  }),
                          ),
                        )
                        .toList(),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: input,
                maxLines: 3,
                maxLength: 2000,
                decoration: const InputDecoration(
                  labelText: 'Other ingredients',
                  hintText: 'e.g. garlic, lentils, turmeric',
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: busy ? null : generate,
                icon: const Icon(Icons.auto_awesome),
                label: Text(
                  busy ? 'Finding inspiration…' : 'Generate a recipe',
                ),
              ),
              if (error != null) Notice(error!),
              if (busy)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                ),
              if (result != null)
                Padding(
                  padding: const EdgeInsets.only(top: 24),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: AiResultCard(result!),
                    ),
                  ),
                ),
            ],
          ),
  );
}
