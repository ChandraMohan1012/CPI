import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'models/models.dart';
import 'providers/app_provider.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/unit_screen.dart';

/// Supabase client — accessible anywhere via supabase.from(...)
final supabase = Supabase.instance.client;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: 'https://motssfswqssezzxipidv.supabase.co',
    anonKey: 'sb_publishable_sfh-3-JsxGygcEJPbckTAg_wBEzexkG',
  );
  final provider = AppProvider();
  provider.tryRestoreSession(); // don't await — SplashScreen shows while restoring
  runApp(
    ChangeNotifierProvider.value(
      value: provider,
      child: const CpiApp(),
    ),
  );
}

class CpiApp extends StatelessWidget {
  const CpiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'சுழி',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0D47A1),
        ),
        appBarTheme: const AppBarTheme(
          elevation: 0,
          centerTitle: false,
        ),
      ),
      home: Consumer<AppProvider>(
        builder: (context, provider, child) {
          if (provider.isRestoring) {
            return const SplashScreen();
          }
          if (!provider.isLoggedIn) return const LoginScreen();
          final user = provider.currentUser!;
          if (user.role.isAdmin) return const HomeScreen();
          return UnitScreen(unit: user.role.accessibleUnits.first);
        },
      ),
    );
  }
}

