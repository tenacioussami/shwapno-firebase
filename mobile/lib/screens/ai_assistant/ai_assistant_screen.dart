import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/ai_provider.dart';
import '../../utils/app_colors.dart';
import '../../widgets/common.dart';
import '../../widgets/ai_result_card.dart';
import '../auth/auth_screen.dart';
import '../recipe/recipe_screen.dart';
import '../budget/budget_screen.dart';

class AiAssistantScreen extends StatefulWidget {
  const AiAssistantScreen({super.key});
  @override
  State<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends State<AiAssistantScreen> {
  final input = TextEditingController();
  final scroll = ScrollController();
  @override
  void dispose() {
    input.dispose();
    scroll.dispose();
    super.dispose();
  }

  Future<void> send(String text) async {
    if (text.trim().isEmpty) return;
    input.clear();
    await context.read<AiProvider>().send(text.trim());
    if (mounted && scroll.hasClients) {
      scroll.animateTo(
        scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ai = context.watch<AiProvider>();
    if (context.watch<AuthProvider>().user == null) {
      return EmptyState(
        icon: Icons.auto_awesome,
        title: 'Meet your shopping companion',
        subtitle: 'Sign in for recipes, smart shopping lists and budget ideas.',
        action: FilledButton(
          onPressed: () => open(context, const AuthScreen()),
          child: const Text('Sign in to chat'),
        ),
      );
    }
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 12, 4),
          child: Row(
            children: [
              const CircleAvatar(
                backgroundColor: AppColors.lightGreen,
                child: Icon(Icons.auto_awesome, color: AppColors.green),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Shwapno AI',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'A little inspiration for your basket',
                      style: TextStyle(fontSize: 11, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Clear conversation',
                onPressed: ai.busy ? null : ai.clear,
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            controller: scroll,
            padding: const EdgeInsets.all(20),
            children: [
              if (ai.messages.isEmpty) ...[
                const SizedBox(height: 25),
                Text(
                  'What’s on your\nshopping list?',
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
                const SizedBox(height: 12),
                const Text('Let’s make everyday shopping a little easier.'),
                const SizedBox(height: 24),
                ...[
                  'I have 1000 taka. Suggest groceries for 3 days.',
                  'Suggest a healthy breakfast basket.',
                  'What can I cook with rice, eggs and tomato?',
                ].map(
                  (p) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: OutlinedButton(
                      onPressed: () => send(p),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Expanded(child: Text(p)),
                            const Icon(Icons.north_east, size: 17),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: TextButton.icon(
                        onPressed: () => open(context, const RecipeScreen()),
                        icon: const Icon(Icons.restaurant_menu),
                        label: const Text('Recipes'),
                      ),
                    ),
                    Expanded(
                      child: TextButton.icon(
                        onPressed: () => open(context, const BudgetScreen()),
                        icon: const Icon(Icons.savings_outlined),
                        label: const Text('Budget planner'),
                      ),
                    ),
                  ],
                ),
              ],
              ...ai.messages.map(
                (m) => Align(
                  alignment: m.role == 'user'
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 420),
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(17),
                    decoration: BoxDecoration(
                      color: m.role == 'user' ? AppColors.green : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: m.result == null
                        ? Text(
                            m.text,
                            style: TextStyle(
                              color: m.role == 'user'
                                  ? Colors.white
                                  : AppColors.ink,
                            ),
                          )
                        : AiResultCard(m.result!),
                  ),
                ),
              ),
              if (ai.busy)
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: EdgeInsets.all(15),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        SizedBox(width: 10),
                        Text('Thinking of fresh ideas…'),
                      ],
                    ),
                  ),
                ),
              if (ai.error != null) Notice(ai.error!),
              const SizedBox(height: 20),
              const Text(
                'AI suggestions can be imperfect. Check ingredients, allergies and prices before ordering.',
                style: TextStyle(fontSize: 11, color: AppColors.muted),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: input,
                  minLines: 1,
                  maxLines: 4,
                  maxLength: 3000,
                  decoration: const InputDecoration(
                    hintText: 'Ask your shopping companion…',
                    counterText: '',
                  ),
                  onSubmitted: ai.busy ? null : send,
                ),
              ),
              const SizedBox(width: 10),
              IconButton.filled(
                tooltip: 'Send message',
                onPressed: ai.busy ? null : () => send(input.text),
                icon: const Icon(Icons.arrow_upward),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
