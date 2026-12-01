import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../widgets/common.dart';
import '../auth/auth_screen.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});
  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  int tab = 0;
  bool loading = true;
  String? error;
  dynamic data;
  final search = TextEditingController();
  final paths = [
    'monitor/',
    'monitor/users/',
    'monitor/products/',
    'monitor/orders/',
  ];
  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final value = await context.read<ApiService>().request(
        '${paths[tab]}?q=${Uri.encodeQueryComponent(search.text)}',
      );
      if (mounted) setState(() => data = value);
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    }
    if (mounted) setState(() => loading = false);
  }

  Future<void> update(String path, Map<String, dynamic> body) async {
    await attempt(context, () async {
      await context.read<ApiService>().request(
        path,
        method: 'PATCH',
        body: body,
      );
      await load();
    });
  }

  Future<void> block(Map<String, dynamic> u) async {
    final active = u['is_active'] == true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(active ? 'Block this customer?' : 'Restore this customer?'),
        content: Text(
          '${u['email']}\n${active ? 'Their sessions will be revoked and login will be blocked. Order history will remain available.' : 'They can sign in again with their existing password.'}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(active ? 'Block user' : 'Restore user'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await update('monitor/users/${u['id']}/', {'is_active': !active});
    }
  }

  Future<void> editProduct(Map<String, dynamic> p) async {
    final price = TextEditingController(text: p['price'].toString());
    final stock = TextEditingController(text: p['stock'].toString());
    final discount = TextEditingController(text: p['discount'].toString());
    final form = GlobalKey<FormState>();
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(p['name']),
        content: Form(
          key: form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: price,
                  decoration: const InputDecoration(labelText: 'Price (BDT)'),
                  keyboardType: TextInputType.number,
                  validator: (s) {
                    final n = double.tryParse(s ?? '');
                    return n == null || !n.isFinite || n <= 0
                        ? 'Enter a positive price'
                        : null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: stock,
                  decoration: const InputDecoration(labelText: 'Stock'),
                  keyboardType: TextInputType.number,
                  validator: (s) => (int.tryParse(s ?? '') ?? -1) < 0
                      ? 'Use a nonnegative whole number'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: discount,
                  decoration: const InputDecoration(labelText: 'Discount (%)'),
                  keyboardType: TextInputType.number,
                  validator: (s) {
                    final n = int.tryParse(s ?? '');
                    return n == null || n < 0 || n > 90 ? 'Use 0–90' : null;
                  },
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) {
                Navigator.pop(c, {
                  'price': price.text,
                  'stock': int.parse(stock.text),
                  'discount': int.parse(discount.text),
                });
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    // Controllers belong to the closing route until its exit animation finishes.
    if (result != null) await update('monitor/products/${p['id']}/', result);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (auth.user == null || !auth.user!.isAdmin) {
      return const Scaffold(body: Center(child: Text('Admin access required')));
    }
    Widget content;
    if (loading) {
      content = const Center(child: CircularProgressIndicator());
    } else if (error != null) {
      content = EmptyState(
        icon: Icons.error_outline,
        title: 'Unable to load dashboard',
        subtitle: error!,
        action: FilledButton(onPressed: load, child: const Text('Retry')),
      );
    } else if (tab == 0) {
      const labels = <String, String>{
        'users': 'Registered accounts',
        'active_users': 'Active accounts',
        'products': 'Products',
        'low_stock': 'Low stock (10 or less)',
        'orders': 'Total orders',
        'pending_orders': 'Pending delivery',
        'order_value': 'Order value (BDT)',
        'collected': 'Recorded collections (BDT)',
      };
      content = ListView(
        padding: const EdgeInsets.all(16),
        children: labels.entries
            .map(
              (e) => Card(
                child: ListTile(
                  title: Text(e.value),
                  trailing: Text('${data[e.key]}'),
                ),
              ),
            )
            .toList(),
      );
    } else {
      final rows = data as List;
      content = rows.isEmpty
          ? const Center(child: Text('No records found'))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: rows.length,
              itemBuilder: (context, i) {
                final row = Map<String, dynamic>.from(rows[i]);
                if (tab == 1) {
                  return Card(
                    child: ListTile(
                      title: Text(
                        '${row['name']} (${row['is_staff'] ? 'Admin' : 'Customer'})',
                      ),
                      subtitle: Text(
                        '${row['email']}\n${row['phone']} • ${row['orders']} orders • ${row['is_active'] ? 'Active' : 'Blocked'}',
                      ),
                      trailing: row['is_staff'] || row['is_superuser']
                          ? const Icon(Icons.admin_panel_settings_outlined)
                          : TextButton(
                              onPressed: () => block(row),
                              child: Text(
                                row['is_active'] ? 'Block' : 'Restore',
                              ),
                            ),
                    ),
                  );
                }
                if (tab == 2) {
                  return Card(
                    child: ListTile(
                      title: Text(row['name']),
                      subtitle: Text(
                        '৳${row['price']} • Stock ${row['stock']} • ${row['discount']}% off',
                      ),
                      trailing: IconButton(
                        tooltip: 'Edit inventory',
                        onPressed: () => editProduct(row),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                    ),
                  );
                }
                const steps = [
                  'confirmed',
                  'processing',
                  'out_for_delivery',
                  'delivered',
                ];
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Order #${row['id'].toString().substring(0, 8)} • ৳${row['total']}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          '${row['customer']['name']} • ${row['customer']['email']}\n${row['customer']['phone']}',
                        ),
                        Text(
                          '${row['address']['street']}, ${row['address']['area']}',
                        ),
                        for (final item in row['items'])
                          Text('${item['name']} × ${item['quantity']}'),
                        Text(
                          'Status: ${row['status']} • Payment: ${row['payment_status']}',
                        ),
                        if (row['status'] != 'delivered')
                          TextButton(
                            onPressed: () =>
                                update('monitor/orders/${row['id']}/', {
                                  'status':
                                      steps[steps.indexOf(row['status']) + 1],
                                }),
                            child: const Text('Advance delivery stage'),
                          ),
                        if (row['status'] == 'delivered' &&
                            row['payment_status'] == 'unpaid')
                          TextButton(
                            onPressed: () async {
                              final yes = await showDialog<bool>(
                                context: context,
                                builder: (c) => AlertDialog(
                                  title: const Text('Confirm cash collection'),
                                  content: Text(
                                    'Have you received ৳${row['total']}?',
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(c, false),
                                      child: const Text('Cancel'),
                                    ),
                                    FilledButton(
                                      onPressed: () => Navigator.pop(c, true),
                                      child: const Text('Cash received'),
                                    ),
                                  ],
                                ),
                              );
                              if (yes == true) {
                                await update('monitor/orders/${row['id']}/', {
                                  'payment_status': 'paid',
                                });
                              }
                            },
                            child: const Text('Record COD collection'),
                          ),
                      ],
                    ),
                  ),
                );
              },
            );
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Shwapno Admin'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: loading ? null : load,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Sign out',
            onPressed: () async {
              await attempt(context, auth.logout);
              if (context.mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute<void>(builder: (_) => const AuthScreen()),
                  (_) => false,
                );
              }
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Column(
        children: [
          if (tab == 1 || tab == 2)
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                controller: search,
                onSubmitted: (_) => load(),
                decoration: InputDecoration(
                  hintText: 'Search records',
                  suffixIcon: IconButton(
                    onPressed: load,
                    icon: const Icon(Icons.search),
                  ),
                ),
              ),
            ),
          Expanded(child: content),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: loading
            ? null
            : (i) {
                setState(() {
                  tab = i;
                  search.clear();
                });
                load();
              },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            label: 'Overview',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            label: 'Users',
          ),
          NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            label: 'Products',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            label: 'Orders',
          ),
        ],
      ),
    );
  }
}
