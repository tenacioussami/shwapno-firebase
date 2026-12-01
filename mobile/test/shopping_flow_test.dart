import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shwapno/providers/auth_provider.dart';
import 'package:shwapno/models/app_user.dart';
import 'package:shwapno/providers/catalog_provider.dart';
import 'package:shwapno/providers/shop_provider.dart';
import 'package:shwapno/providers/ai_provider.dart';
import 'package:shwapno/repositories/catalog_repository.dart';
import 'package:shwapno/services/api_service.dart';
import 'package:shwapno/utils/app_theme.dart';
import 'package:shwapno/widgets/app_shell.dart';
import 'package:shwapno/screens/auth/auth_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  Future<Widget> setup(Widget home) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final api = ApiService();
    final catalog = CatalogProvider(CatalogRepository(api, demo: true));
    await catalog.load();
    return MultiProvider(
      providers: [
        Provider.value(value: prefs),
        Provider.value(value: api),
        ChangeNotifierProvider(
          create: (_) => AuthProvider(api)
            ..user = const AppUser(
              id: '1',
              name: 'Test Customer',
              email: 'test@example.com',
              phone: '01712345678',
            ),
        ),
        ChangeNotifierProvider.value(value: catalog),
        ChangeNotifierProvider(
          create: (_) => ShopProvider(prefs, api)..setUser(null),
        ),
        ChangeNotifierProvider(create: (_) => AiProvider(api)),
      ],
      child: MaterialApp(theme: AppTheme.light, home: home),
    );
  }

  testWidgets('Registration validates required fields before networking', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final app = await tester.runAsync(
      () => setup(const AuthScreen(register: true)),
    );
    await tester.pumpWidget(app!);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Create account'));
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();
    expect(find.text('Enter your full name'), findsOneWidget);
    expect(find.text('Enter a valid email'), findsOneWidget);
  });
  testWidgets('Login remains usable at 320 logical pixels', (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final app = await tester.runAsync(() => setup(const AuthScreen()));
    await tester.pumpWidget(app!);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
  testWidgets('Registered customer can shop and reach checkout', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 950);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final app = await tester.runAsync(() => setup(const AppShell()));
    await tester.pumpWidget(app!);
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -500));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add Fresh red apples to cart'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cart').last);
    await tester.pumpAndSettle();
    expect(find.text('Your fresh basket'), findsOneWidget);
    await tester.tap(find.byTooltip('Increase Fresh red apples'));
    await tester.pumpAndSettle();
    expect(find.text('৳636'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Proceed to checkout'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Proceed to checkout'));
    await tester.pumpAndSettle();
    expect(find.text('Choose an address'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
