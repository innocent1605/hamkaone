import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/services/app_store.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_controller.dart';
import 'features/auth/login_page.dart';
import 'features/catalog/catalog_filter.dart';
import 'features/shell/app_shell.dart';
import 'features/shell/shell_controller.dart';
import 'features/splash/splash_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(
    // Provider ada di atas MaterialApp supaya halaman yang dibuka lewat
    // Navigator.push dan dialog tetap bisa mengaksesnya.
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppStore(prefs)),
        ChangeNotifierProvider(create: (_) => ThemeController(prefs)),
        ChangeNotifierProvider(create: (_) => ShellController()),
        ChangeNotifierProvider(create: (_) => CatalogFilter()),
      ],
      child: const HamkaOneApp(),
    ),
  );
}

class HamkaOneApp extends StatefulWidget {
  const HamkaOneApp({super.key});

  @override
  State<HamkaOneApp> createState() => _HamkaOneAppState();
}

class _HamkaOneAppState extends State<HamkaOneApp> {
  bool _splash = true;

  @override
  Widget build(BuildContext context) {
    final loggedIn = context.select<AppStore, bool>((s) => s.role != null);
    return MaterialApp(
      title: 'HamkaOne',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: context.watch<ThemeController>().mode,
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 500),
        child: _splash
            ? SplashPage(key: const ValueKey('splash'), onDone: () => setState(() => _splash = false))
            : loggedIn
                ? const AppShell(key: ValueKey('app'))
                : const LoginPage(key: ValueKey('login')),
      ),
    );
  }
}
