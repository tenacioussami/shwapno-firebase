import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../providers/auth_provider.dart';
import '../../providers/catalog_provider.dart';
import '../../utils/app_colors.dart';
import '../../widgets/common.dart';
import '../../widgets/app_shell.dart';
import '../admin/admin_screen.dart';
import '../onboarding/onboarding_screen.dart';
import '../auth/auth_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => start());
  }

  Future<void> start() async {
    final prefs = context.read<SharedPreferences>();
    final auth = context.read<AuthProvider>();
    await Future.wait([
      auth.restore(),
      Future<void>.delayed(const Duration(milliseconds: 900)),
    ]);
    if (!mounted) return;
    if (auth.user != null) await context.read<CatalogProvider>().load();
    if (!mounted) return;
    final Widget next = !(prefs.getBool('onboarded') ?? false)
        ? const OnboardingScreen()
        : auth.user != null
        ? (auth.user!.isAdmin ? const AdminScreen() : const AppShell())
        : const AuthScreen();
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        pageBuilder: (_, a, _) => FadeTransition(opacity: a, child: next),
        transitionDuration: const Duration(milliseconds: 350),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => const Scaffold(
    backgroundColor: AppColors.green,
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Brand(white: true),
          SizedBox(height: 12),
          Text(
            'Smart Shopping, Better Living',
            style: TextStyle(color: Colors.white, fontSize: 14),
          ),
          SizedBox(height: 42),
          SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
              color: Colors.white,
              strokeWidth: 2,
            ),
          ),
        ],
      ),
    ),
  );
}
