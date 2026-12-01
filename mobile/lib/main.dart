import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'providers/auth_provider.dart';
import 'providers/catalog_provider.dart';
import 'providers/shop_provider.dart';
import 'providers/ai_provider.dart';
import 'repositories/catalog_repository.dart';
import 'services/api_service.dart';
import 'utils/app_theme.dart';
import 'screens/splash/splash_screen.dart';
import 'services/firebase_bootstrap.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );
  try {
    await FirebaseBootstrap.initialize();
  } catch (e) {
    runApp(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text('Firebase setup required: $e'),
            ),
          ),
        ),
      ),
    );
    return;
  }
  final prefs = await SharedPreferences.getInstance();
  final api = ApiService();
  final session = AuthProvider(api);
  final shop = ShopProvider(prefs, api)..setUser(null);
  final ai = AiProvider(api);
  String? account;
  session.addListener(() {
    if (account != session.user?.id) {
      account = session.user?.id;
      shop.setUser(account);
      ai.clear();
    }
  });
  runApp(
    MultiProvider(
      providers: [
        Provider.value(value: prefs),
        Provider.value(value: api),
        ChangeNotifierProvider.value(value: session),
        ChangeNotifierProvider(
          create: (_) => CatalogProvider(CatalogRepository(api)),
        ),
        ChangeNotifierProvider.value(value: shop),
        ChangeNotifierProvider.value(value: ai),
      ],
      child: const ShwapnoApp(),
    ),
  );
}

class ShwapnoApp extends StatelessWidget {
  const ShwapnoApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Shwapno',
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light,
    home: const SplashScreen(),
  );
}
