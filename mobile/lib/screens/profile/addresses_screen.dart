import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../services/api_service.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common.dart';
import '../auth/auth_screen.dart';

class AddressesScreen extends StatefulWidget {
  final bool select;
  const AddressesScreen({super.key, this.select = false});
  @override
  State<AddressesScreen> createState() => _AddressesScreenState();
}

class _AddressesScreenState extends State<AddressesScreen> {
  List<dynamic>? addresses;
  String? error;
  @override
  void initState() {
    super.initState();
    if (context.read<AuthProvider>().user != null) load();
  }

  Future<void> load() async {
    try {
      final data =
          await context.read<ApiService>().request('addresses/') as List;
      if (mounted) {
        setState(() {
          addresses = data;
          error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    }
  }

  Future<void> edit([Map<String, dynamic>? address]) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => AddressForm(address: address)),
    );
    if (mounted) load();
  }

  @override
  Widget build(BuildContext context) {
    final signedIn = context.watch<AuthProvider>().user != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.select ? 'Choose delivery address' : 'Saved addresses',
        ),
      ),
      floatingActionButton: signedIn
          ? FloatingActionButton.extended(
              onPressed: edit,
              icon: const Icon(Icons.add),
              label: const Text('Add address'),
            )
          : null,
      body: !signedIn
          ? EmptyState(
              icon: Icons.location_on_outlined,
              title: 'An address for your favourites',
              subtitle: 'Sign in to securely save delivery addresses.',
              action: FilledButton(
                onPressed: () => open(context, const AuthScreen()),
                child: const Text('Sign in'),
              ),
            )
          : error != null
          ? EmptyState(
              icon: Icons.wifi_off,
              title: 'Could not load addresses',
              subtitle: error!,
              action: FilledButton(onPressed: load, child: const Text('Retry')),
            )
          : addresses == null
          ? const Center(child: CircularProgressIndicator())
          : addresses!.isEmpty
          ? const EmptyState(
              icon: Icons.location_on_outlined,
              title: 'Where is home?',
              subtitle: 'Add your first delivery address below.',
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
              children: addresses!
                  .map(
                    (a) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Card(
                        child: Column(
                          children: [
                            ListTile(
                              leading: const Icon(Icons.location_on_outlined),
                              title: Text('${a['label']} • ${a['recipient']}'),
                              subtitle: Text(
                                '${a['street']}, ${a['area']}, ${a['city']}\n${a['phone']}',
                              ),
                              onTap: widget.select
                                  ? () => Navigator.pop(context, a)
                                  : () => edit(Map<String, dynamic>.from(a)),
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                TextButton(
                                  onPressed: () =>
                                      edit(Map<String, dynamic>.from(a)),
                                  child: const Text('Edit'),
                                ),
                                TextButton(
                                  onPressed: () => attempt(context, () async {
                                    await context.read<ApiService>().request(
                                      'addresses/${a['id']}/',
                                      method: 'DELETE',
                                    );
                                    await load();
                                  }),
                                  child: const Text('Delete'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
    );
  }
}

class AddressForm extends StatefulWidget {
  final Map<String, dynamic>? address;
  const AddressForm({super.key, this.address});
  @override
  State<AddressForm> createState() => _AddressFormState();
}

class _AddressFormState extends State<AddressForm> {
  final form = GlobalKey<FormState>();
  late final Map<String, TextEditingController> fields;
  bool busy = false;
  @override
  void initState() {
    super.initState();
    final u = context.read<AuthProvider>().user;
    fields = {
      for (final k in ['label', 'recipient', 'phone', 'street', 'area', 'city'])
        k: TextEditingController(
          text:
              widget.address?[k]?.toString() ??
              switch (k) {
                'label' => 'Home',
                'city' => 'Dhaka',
                'recipient' => u?.name ?? '',
                'phone' => u?.phone ?? '',
                _ => '',
              },
        ),
    };
  }

  @override
  void dispose() {
    for (final c in fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    setState(() => busy = true);
    await attempt(context, () async {
      await context.read<ApiService>().request(
        widget.address == null
            ? 'addresses/'
            : 'addresses/${widget.address!['id']}/',
        method: widget.address == null ? 'POST' : 'PATCH',
        body: fields.map((k, v) => MapEntry(k, v.text.trim())),
      );
      if (mounted) Navigator.pop(context);
    });
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.address == null ? 'New address' : 'Edit address'),
    ),
    body: Form(
      key: form,
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          ...fields.entries.map(
            (e) => Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: TextFormField(
                controller: e.value,
                keyboardType: e.key == 'phone'
                    ? TextInputType.phone
                    : TextInputType.streetAddress,
                decoration: InputDecoration(
                  labelText: switch (e.key) {
                    'street' => 'House, road & street',
                    'recipient' => 'Recipient name',
                    _ => e.key[0].toUpperCase() + e.key.substring(1),
                  },
                ),
                validator: (v) => v!.trim().isEmpty
                    ? 'This field is required'
                    : e.key == 'phone' &&
                          !RegExp(r'^(\+88)?01[3-9]\d{8}$').hasMatch(v.trim())
                    ? 'Enter a valid mobile number'
                    : null,
              ),
            ),
          ),
          FilledButton(
            onPressed: busy ? null : save,
            child: Text(busy ? 'Saving…' : 'Save address'),
          ),
        ],
      ),
    ),
  );
}
