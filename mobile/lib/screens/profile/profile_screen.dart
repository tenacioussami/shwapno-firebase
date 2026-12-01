import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../providers/auth_provider.dart';
import '../../utils/app_colors.dart';
import '../../utils/constants.dart';
import '../../widgets/common.dart';
import '../auth/auth_screen.dart';
import '../tracking/orders_screen.dart';
import '../wishlist/wishlist_screen.dart';
import 'addresses_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final u = auth.user;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(
          'Your little corner',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 24),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: AppColors.lightGreen,
                  child: Text(
                    u == null
                        ? 'S'
                        : u.name.isEmpty
                        ? 'S'
                        : u.name[0].toUpperCase(),
                    style: const TextStyle(
                      fontSize: 26,
                      color: AppColors.green,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        u?.name ?? 'Hello, fresh shopper',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        u?.email ?? 'Your next fresh start is here',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (u == null) ...[
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () => open(context, const AuthScreen()),
            child: const Text('Sign in / Create account'),
          ),
        ],
        const SizedBox(height: 24),
        _tile(
          context,
          Icons.person_outline,
          'Edit profile',
          () => open(context, const EditProfileScreen()),
        ),
        _tile(
          context,
          Icons.receipt_long_outlined,
          'My orders',
          () => open(context, const OrdersScreen()),
        ),
        _tile(
          context,
          Icons.favorite_border,
          'Wishlist',
          () => open(context, const WishlistScreen()),
        ),
        _tile(
          context,
          Icons.location_on_outlined,
          'Saved addresses',
          () => open(context, const AddressesScreen()),
        ),
        _tile(
          context,
          Icons.credit_card_outlined,
          'Payment methods',
          () => showModalBottomSheet<void>(
            context: context,
            showDragHandle: true,
            builder: (_) => const SafeArea(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ways to pay',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    ListTile(
                      leading: Icon(Icons.payments_outlined),
                      title: Text('Cash on Delivery'),
                      subtitle: Text('Pay when your groceries arrive.'),
                    ),
                    ListTile(
                      leading: Icon(Icons.credit_card_outlined),
                      title: Text('bKash, Nagad & cards'),
                      subtitle: Text(
                        'Online payments are not connected yet. We do not collect or store card details.',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        _tile(
          context,
          Icons.tune,
          'Shopping preferences',
          () => open(context, const PreferencesScreen()),
        ),
        _tile(
          context,
          Icons.help_outline,
          'Help & support',
          () => open(context, const HelpScreen()),
        ),
        if (u != null) ...[
          const Divider(height: 30),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Sign out'),
            onTap: () => attempt(context, () async {
              try {
                await auth.logout();
              } finally {
                if (context.mounted) {
                  await context.read<SharedPreferences>().setBool(
                    'guest',
                    false,
                  );
                  if (context.mounted) {
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute<void>(
                        builder: (_) => const AuthScreen(),
                      ),
                      (_) => false,
                    );
                  }
                }
              }
            }),
          ),
        ],
        const SizedBox(height: 24),
        const Center(child: Brand()),
        const SizedBox(height: 6),
        const Center(
          child: Text(
            'Smart Shopping, Better Living',
            style: TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ),
      ],
    );
  }

  Widget _tile(
    BuildContext context,
    IconData icon,
    String title,
    VoidCallback onTap,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Card(
      child: ListTile(
        leading: Icon(icon, color: AppColors.green),
        title: Text(title),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    ),
  );
}

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});
  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final form = GlobalKey<FormState>();
  late final TextEditingController name, phone;
  bool busy = false;
  @override
  void initState() {
    super.initState();
    final u = context.read<AuthProvider>().user;
    name = TextEditingController(text: u?.name);
    phone = TextEditingController(text: u?.phone);
  }

  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    setState(() => busy = true);
    await attempt(context, () async {
      await context.read<AuthProvider>().update({
        'name': name.text.trim(),
        'phone': phone.text.trim(),
      });
      if (mounted) {
        message(context, 'Profile saved');
        Navigator.pop(context);
      }
    });
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Edit profile')),
    body: context.watch<AuthProvider>().user == null
        ? EmptyState(
            icon: Icons.person_outline,
            title: 'Make yourself at home',
            subtitle: 'Sign in to update your profile.',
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
                TextFormField(
                  controller: name,
                  decoration: const InputDecoration(labelText: 'Full name'),
                  validator: (v) =>
                      v!.trim().length < 2 ? 'Enter your name' : null,
                ),
                const SizedBox(height: 18),
                TextFormField(
                  controller: phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Phone number'),
                  validator: (v) =>
                      !RegExp(r'^(\+88)?01[3-9]\d{8}$').hasMatch(v!.trim())
                      ? 'Enter a valid mobile number'
                      : null,
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: busy ? null : save,
                  child: Text(busy ? 'Saving…' : 'Save changes'),
                ),
              ],
            ),
          ),
  );
}

class PreferencesScreen extends StatefulWidget {
  const PreferencesScreen({super.key});
  @override
  State<PreferencesScreen> createState() => _PreferencesScreenState();
}

class _PreferencesScreenState extends State<PreferencesScreen> {
  late Set<String> selected;
  bool busy = false;
  @override
  void initState() {
    super.initState();
    selected = List<String>.from(
      context.read<AuthProvider>().user?.preferences['categories'] ?? [],
    ).toSet();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Shopping preferences')),
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(
          'More of what you love.',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 12),
        const Text(
          'Choose your favourite aisles to personalize recommendations.',
        ),
        const SizedBox(height: 24),
        Wrap(
          spacing: 8,
          runSpacing: 10,
          children: Config.categories
              .map(
                (c) => FilterChip(
                  label: Text(c),
                  selected: selected.contains(c),
                  onSelected: busy
                      ? null
                      : (v) => setState(() {
                          if (v) {
                            selected.add(c);
                          } else {
                            selected.remove(c);
                          }
                        }),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 28),
        FilledButton(
          onPressed: busy
              ? null
              : () async {
                  final auth = context.read<AuthProvider>();
                  if (auth.user == null) {
                    open(context, const AuthScreen());
                    return;
                  }
                  setState(() => busy = true);
                  await attempt(context, () async {
                    await auth.update({
                      'preferences': {'categories': selected.toList()},
                    });
                    if (context.mounted) {
                      message(context, 'Your preferences are saved');
                    }
                  });
                  if (mounted) setState(() => busy = false);
                },
          child: Text(busy ? 'Saving…' : 'Save preferences'),
        ),
      ],
    ),
  );
}

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('A little help')),
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: const [
        Brand(),
        SizedBox(height: 24),
        ExpansionTile(
          title: Text('How do I place an order?'),
          children: [
            Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Add groceries, sign in, save your delivery address and choose Cash on Delivery at checkout.',
              ),
            ),
          ],
        ),
        ExpansionTile(
          title: Text('How much does delivery cost?'),
          children: [
            Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Standard delivery is ৳60, free for a subtotal of ৳1,000 or more. Express delivery is ৳100. These are development store rates.',
              ),
            ),
          ],
        ),
        ExpansionTile(
          title: Text('Where can I see delivery updates?'),
          children: [
            Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Open Profile My orders and select an order. Refresh to see the latest store status.',
              ),
            ),
          ],
        ),
        ExpansionTile(
          title: Text('Can I pay with bKash or Nagad?'),
          children: [
            Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'These payment methods need an approved payment gateway. Cash on Delivery is available in this project.',
              ),
            ),
          ],
        ),
        ExpansionTile(
          title: Text('Are AI suggestions guaranteed?'),
          children: [
            Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Check ingredients, quantities, allergens and prices. AI suggestions can contain errors. The store validates the final order.',
              ),
            ),
          ],
        ),
        Padding(
          padding: EdgeInsets.only(top: 24),
          child: Text(
            'Shwapno • Academic development project. Store contact details can be added here before launch.',
          ),
        ),
      ],
    ),
  );
}
