import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../widgets/common.dart';
import '../../widgets/ai_result_card.dart';
import '../auth/auth_screen.dart';

class BudgetScreen extends StatefulWidget {
  const BudgetScreen({super.key});
  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  final form = GlobalKey<FormState>();
  final budget = TextEditingController(text: '2000'),
      days = TextEditingController(text: '5'),
      people = TextEditingController(text: '2');
  bool busy = false;
  String? error;
  Map<String, dynamic>? result;
  @override
  void dispose() {
    for (final c in [budget, days, people]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> generate() async {
    if (!form.currentState!.validate()) return;
    setState(() {
      busy = true;
      error = null;
      result = null;
    });
    try {
      final data = Map<String, dynamic>.from(
        await context.read<ApiService>().request(
          'ai/budget/',
          method: 'POST',
          body: {
            'budget': budget.text,
            'days': int.parse(days.text),
            'household': int.parse(people.text),
          },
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
    appBar: AppBar(title: const Text('Make your budget go further')),
    body: context.watch<AuthProvider>().user == null
        ? EmptyState(
            icon: Icons.savings_outlined,
            title: 'Thoughtful shopping starts here',
            subtitle: 'Sign in to build a budget-friendly grocery list.',
            action: FilledButton(
              onPressed: () => open(context, const AuthScreen()),
              child: const Text('Sign in'),
            ),
          )
        : Form(
            key: form,
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Text(
                  'Good food.\nA thoughtful budget.',
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
                const SizedBox(height: 10),
                const Text(
                  'Tell us a little about your household. Your plan includes standard delivery.',
                ),
                const SizedBox(height: 26),
                TextFormField(
                  controller: budget,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Shopping budget (৳)',
                    prefixIcon: Icon(Icons.account_balance_wallet_outlined),
                  ),
                  validator: (v) {
                    final n = double.tryParse(v ?? '');
                    return n == null || !n.isFinite || n < 100 || n > 100000
                        ? 'Enter ৳100–100,000'
                        : null;
                  },
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: days,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Number of days',
                        ),
                        validator: (v) {
                          final n = int.tryParse(v ?? '');
                          return n == null || n < 1 || n > 30
                              ? 'Use 1–30 days'
                              : null;
                        },
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: TextFormField(
                        controller: people,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Household size',
                        ),
                        validator: (v) {
                          final n = int.tryParse(v ?? '');
                          return n == null || n < 1 || n > 20
                              ? 'Use 1–20 people'
                              : null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: busy ? null : generate,
                  icon: const Icon(Icons.auto_awesome),
                  label: Text(
                    busy ? 'Planning your basket…' : 'Generate grocery plan',
                  ),
                ),
                const Notice(
                  'This is a shopping estimate. Availability and household needs vary. Adding items to an existing cart changes your final basket total.',
                ),
                if (error != null) Notice(error!),
                if (busy) const Center(child: CircularProgressIndicator()),
                if (result != null)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: AiResultCard(result!),
                    ),
                  ),
              ],
            ),
          ),
  );
}
