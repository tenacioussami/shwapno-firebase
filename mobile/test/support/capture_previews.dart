import 'dart:io';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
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
import 'package:shwapno/screens/onboarding/onboarding_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final loader = FontLoader('OpenSans');
    for (final name in ['Regular', 'Semibold', 'Bold', 'ExtraBold']) {
      loader.addFont(rootBundle.load('assets/fonts/OpenSans-$name.ttf'));
    }
    await loader.load();
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
    final bengali = FontLoader('NotoSansBengali')
      ..addFont(rootBundle.load('assets/fonts/NotoSansBengali-Regular.ttf'));
    await bengali.load();
  });
  testWidgets('Render real Flutter screens at phone dimensions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 940);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final api = ApiService();
    final catalog = CatalogProvider(CatalogRepository(api, demo: true));
    await tester.runAsync(catalog.load);
    final shop = ShopProvider(prefs, api)..setUser(null);
    final boundary = GlobalKey();
    for (final entry in <String, Widget>{
      'onboarding': const OnboardingScreen(),
      'login': const AuthScreen(),
      'home': const AppShell(),
    }.entries) {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider.value(value: prefs),
            Provider.value(value: api),
            ChangeNotifierProvider(
              create: (_) => AuthProvider(api)
                ..user = const AppUser(
                  id: '1',
                  name: 'Fresh Shopper',
                  email: 'sample@example.com',
                  phone: '01712345678',
                ),
            ),
            ChangeNotifierProvider.value(value: catalog),
            ChangeNotifierProvider.value(value: shop),
            ChangeNotifierProvider(create: (_) => AiProvider(api)),
          ],
          child: RepaintBoundary(
            key: boundary,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light,
              home: entry.value,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        for (final p in catalog.products) {
          await precacheImage(AssetImage(p.image), boundary.currentContext!);
          await precacheImage(
            ResizeImage(AssetImage(p.image), width: 800),
            boundary.currentContext!,
          );
        }
      });
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        final render =
            boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final image = await render.toImage(pixelRatio: 2);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        final file = File('../docs/previews/${entry.key}.png');
        await file.parent.create(recursive: true);
        await file.writeAsBytes(data!.buffer.asUint8List());
        image.dispose();
      });
      expect(tester.takeException(), isNull);
    }
  });
}
