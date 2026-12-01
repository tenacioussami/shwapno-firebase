import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../services/api_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/constants.dart';
import '../../widgets/common.dart';
import '../cart/cart_screen.dart';

class OrderTrackingScreen extends StatefulWidget {
  final Map<String, dynamic> order;
  const OrderTrackingScreen(this.order, {super.key});
  @override
  State<OrderTrackingScreen> createState() => _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends State<OrderTrackingScreen> {
  late Map<String, dynamic> order = widget.order;
  bool busy = false;
  Future<void> refresh() async {
    setState(() => busy = true);
    await attempt(context, () async {
      final result = Map<String, dynamic>.from(
        await context.read<ApiService>().request('orders/${order['id']}/'),
      );
      if (mounted) setState(() => order = result);
    });
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final steps = ['confirmed', 'processing', 'out_for_delivery', 'delivered'];
    final current = steps.indexOf(order['status']);
    final created = DateTime.parse(order['created_at']).toLocal();
    final eta = created.add(
      Duration(minutes: order['delivery_option'] == 'express' ? 45 : 90),
    );
    return Scaffold(
      appBar: AppBar(
        title: const Text('Your fresh delivery'),
        actions: [
          IconButton(
            tooltip: 'Refresh status',
            onPressed: busy ? null : refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Icon(
            Icons.local_shipping_outlined,
            size: 70,
            color: AppColors.green,
          ),
          const SizedBox(height: 20),
          Text(
            'Order #${order['id'].toString().substring(0, 8).toUpperCase()}',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          Text(
            order['status'] == 'delivered'
                ? 'Delivered. Enjoy your fresh picks!'
                : 'Estimated by ${eta.hour.toString().padLeft(2, '0')}:${eta.minute.toString().padLeft(2, '0')} on ${eta.day}/${eta.month}',
          ),
          const Notice(
            'Status updates come from the store. Pull to refresh using the button above; the timeline does not advance automatically.',
          ),
          ...List.generate(
            steps.length,
            (i) => ListTile(
              leading: CircleAvatar(
                backgroundColor: i <= current
                    ? AppColors.green
                    : AppColors.lightGreen,
                child: Icon(
                  i <= current ? Icons.check : Icons.circle_outlined,
                  color: i <= current ? Colors.white : AppColors.muted,
                ),
              ),
              title: Text(switch (steps[i]) {
                'confirmed' => 'Order confirmed',
                'processing' => 'Preparing your basket',
                'out_for_delivery' => 'Out for delivery',
                _ => 'Delivered',
              }),
              subtitle: i == current ? const Text('Current status') : null,
            ),
          ),
          const SectionTitle('In your basket'),
          ...(order['items'] as List).map(
            (item) => SummaryRow(
              '${item['name']} × ${item['quantity']}',
              bdt(toPaisa(item['price']) * (item['quantity'] as int)),
            ),
          ),
          const Divider(height: 30),
          SummaryRow('Subtotal', bdt(toPaisa(order['subtotal']))),
          SummaryRow('Coupon', '-${bdt(toPaisa(order['discount']))}'),
          SummaryRow('Delivery', bdt(toPaisa(order['delivery']))),
          SummaryRow('Total', bdt(toPaisa(order['total'])), bold: true),
          const SizedBox(height: 14),
          Text('Cash on Delivery • ${order['payment_status']}'),
          Text(
            'Deliver to ${order['address']['street']}, ${order['address']['area']}',
          ),
        ],
      ),
    );
  }
}
