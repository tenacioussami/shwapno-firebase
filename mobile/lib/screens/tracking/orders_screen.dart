import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../utils/constants.dart';
import '../../widgets/common.dart';
import '../auth/auth_screen.dart';
import 'order_tracking_screen.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});
  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  List<dynamic>? orders;
  String? error;
  @override
  void initState() {
    super.initState();
    if (context.read<AuthProvider>().user != null) load();
  }

  Future<void> load() async {
    try {
      final result =
          await context.read<ApiService>().request('orders/') as List;
      if (mounted) {
        setState(() {
          orders = result;
          error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Your orders'),
      actions: [
        IconButton(
          tooltip: 'Refresh orders',
          onPressed: load,
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: context.watch<AuthProvider>().user == null
        ? EmptyState(
            icon: Icons.receipt_long_outlined,
            title: 'Your orders live here',
            subtitle: 'Sign in to view orders and delivery updates.',
            action: FilledButton(
              onPressed: () => open(context, const AuthScreen()),
              child: const Text('Sign in'),
            ),
          )
        : error != null
        ? EmptyState(
            icon: Icons.wifi_off,
            title: 'Could not load orders',
            subtitle: error!,
            action: FilledButton(onPressed: load, child: const Text('Retry')),
          )
        : orders == null
        ? const Center(child: CircularProgressIndicator())
        : orders!.isEmpty
        ? const EmptyState(
            icon: Icons.receipt_long_outlined,
            title: 'Your first fresh delivery awaits',
            subtitle: 'Your confirmed orders will appear here.',
          )
        : RefreshIndicator(
            onRefresh: load,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: orders!
                  .map(
                    (o) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Card(
                        child: ListTile(
                          leading: const Icon(Icons.shopping_bag_outlined),
                          title: Text(
                            'Order #${o['id'].toString().substring(0, 8).toUpperCase()}',
                          ),
                          subtitle: Text(
                            '${o['status'].toString().replaceAll('_', ' ')} • ${bdt(toPaisa(o['total']))}',
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => open(
                            context,
                            OrderTrackingScreen(Map<String, dynamic>.from(o)),
                          ),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
  );
}
