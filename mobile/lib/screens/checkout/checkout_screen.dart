import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/catalog_provider.dart';
import '../../providers/shop_provider.dart';
import '../../services/api_service.dart';
import '../../utils/constants.dart';
import '../../widgets/common.dart';
import '../auth/auth_screen.dart';
import '../cart/cart_screen.dart';
import '../profile/addresses_screen.dart';
import '../tracking/order_tracking_screen.dart';

String requestUuid() {
  final r = Random.secure();
  final b = List.generate(16, (_) => r.nextInt(256));
  b[6] = (b[6] & 15) | 64;
  b[8] = (b[8] & 63) | 128;
  final s = b.map((v) => v.toRadixString(16).padLeft(2, '0')).join();
  return '${s.substring(0, 8)}-${s.substring(8, 12)}-${s.substring(12, 16)}-${s.substring(16, 20)}-${s.substring(20)}';
}

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});
  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  Map<String, dynamic>? address;
  Map<String, dynamic>? pending;
  String delivery = 'standard', payment = 'cod';
  bool busy = false;
  String? error;
  Future<void> place() async {
    if (address == null) {
      message(context, 'Choose your delivery address first.');
      return;
    }
    final shop = context.read<ShopProvider>();
    if (shop.cart.isEmpty) return;
    setState(() {
      busy = true;
      error = null;
    });
    pending ??= {
      'request_id': requestUuid(),
      'items': shop.cart.entries
          .map((e) => {'product_id': e.key, 'quantity': e.value})
          .toList(),
      'address_id': address!['id'],
      'delivery_option': delivery,
      'payment_method': payment,
      'coupon': shop.coupon,
    };
    try {
      final order = Map<String, dynamic>.from(
        await context.read<ApiService>().request(
          'orders/',
          method: 'POST',
          body: pending,
        ),
      );
      shop.clearCart();
      if (mounted) {
        context.read<CatalogProvider>().load();
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(builder: (_) => OrderTrackingScreen(order)),
        );
      }
    } catch (e) {
      if (e is ApiException && e.status != null && e.status != 500) {
        pending = null;
      }
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final quote = context.watch<ShopProvider>().quote(
      context.watch<CatalogProvider>().products,
      express: delivery == 'express',
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: user == null
          ? EmptyState(
              icon: Icons.lock_outline,
              title: 'A fresh basket, safely yours',
              subtitle: 'Sign in to save your address and place an order.',
              action: FilledButton(
                onPressed: () => open(context, const AuthScreen()),
                child: const Text('Sign in'),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const SectionTitle('Deliver to'),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.location_on_outlined),
                    title: Text(
                      address == null
                          ? 'Choose an address'
                          : address!['recipient'],
                    ),
                    subtitle: Text(
                      address == null
                          ? 'Add or select your delivery address'
                          : '${address!['street']}, ${address!['area']}, ${address!['city']}',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: busy || pending != null
                        ? null
                        : () async {
                            final result = await Navigator.of(context)
                                .push<Map<String, dynamic>>(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        const AddressesScreen(select: true),
                                  ),
                                );
                            if (result != null && mounted) {
                              setState(() => address = result);
                            }
                          },
                  ),
                ),
                const SectionTitle('Delivery option'),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: delivery,
                  items: const [
                    DropdownMenuItem(
                      value: 'standard',
                      child: Text('Standard • usually 60–90 minutes'),
                    ),
                    DropdownMenuItem(
                      value: 'express',
                      child: Text('Express • usually 30–45 minutes'),
                    ),
                  ],
                  onChanged: busy || pending != null
                      ? null
                      : (v) => setState(() => delivery = v!),
                ),
                const Notice(
                  'Delivery times are estimates for local development. Confirm your delivery area with the store.',
                ),
                const SectionTitle('Payment method'),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: payment,
                  items: const [
                    DropdownMenuItem(
                      value: 'cod',
                      child: Text('Cash on Delivery'),
                    ),
                    DropdownMenuItem(
                      value: 'bkash',
                      child: Text('bKash • not connected'),
                    ),
                    DropdownMenuItem(
                      value: 'nagad',
                      child: Text('Nagad • not connected'),
                    ),
                    DropdownMenuItem(
                      value: 'card',
                      child: Text('Debit / Credit Card • not connected'),
                    ),
                  ],
                  onChanged: busy || pending != null
                      ? null
                      : (v) => setState(() => payment = v!),
                ),
                if (payment != 'cod')
                  const Notice(
                    'This payment gateway is not connected. No payment can be taken. Choose Cash on Delivery to place an order.',
                  ),
                const SectionTitle('Order summary'),
                SummaryRow('Subtotal', bdt(quote.subtotal)),
                SummaryRow('Coupon estimate', '-${bdt(quote.discount)}'),
                SummaryRow('Delivery', bdt(quote.delivery)),
                const Divider(height: 30),
                SummaryRow('Estimated total', bdt(quote.total), bold: true),
                const Notice(
                  'Final prices, coupon eligibility and stock are validated by the store before your order is confirmed.',
                ),
                if (error != null)
                  Text(
                    error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                if (pending != null && !busy)
                  const Notice(
                    'The previous request may still have reached the store. Retry to safely recover that same order.',
                  ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: busy || payment != 'cod' ? null : place,
                  child: Text(
                    busy
                        ? 'Confirming…'
                        : pending != null
                        ? 'Retry order safely'
                        : 'Place order • Cash on Delivery',
                  ),
                ),
              ],
            ),
    );
  }
}
