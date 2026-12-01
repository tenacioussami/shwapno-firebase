import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shwapno/models/app_user.dart';
import 'package:shwapno/providers/auth_provider.dart';
import 'package:shwapno/services/api_service.dart';
import 'package:shwapno/widgets/app_shell.dart';
import 'package:shwapno/utils/app_theme.dart';

void main() {
  Widget app({bool admin = false}) {
    final api = ApiService(
      client: MockClient(
        (r) async => http.Response(
          jsonEncode({
            'users': 12,
            'active_users': 10,
            'products': 23,
            'low_stock': 2,
            'orders': 5,
            'pending_orders': 3,
            'order_value': '7500',
            'collected': '1000',
          }),
          200,
        ),
      ),
    );
    final auth = AuthProvider(api);
    if (admin) {
      auth.user = const AppUser(
        id: '1',
        name: 'Admin',
        email: 'admin@example.com',
        phone: '01712345678',
        isAdmin: true,
      );
    }
    return MultiProvider(
      providers: [
        Provider.value(value: api),
        ChangeNotifierProvider.value(value: auth),
      ],
      child: MaterialApp(theme: AppTheme.light, home: const AppShell()),
    );
  }

  testWidgets('Guest cannot enter shopping shell or use guest bypass', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(find.text('Welcome back!'), findsOneWidget);
    expect(find.text('Continue as guest'), findsNothing);
    expect(find.text('Your fresh basket'), findsNothing);
  });
  testWidgets('Administrator is routed to monitoring dashboard', (
    tester,
  ) async {
    await tester.pumpWidget(app(admin: true));
    await tester.pumpAndSettle();
    expect(find.text('Shwapno Admin'), findsOneWidget);
    expect(find.text('Registered accounts'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.text('Users'), findsOneWidget);
    expect(find.text('Products'), findsWidgets);
    expect(find.text('Orders'), findsOneWidget);
  });
}
