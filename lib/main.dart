import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/splash_screen.dart';
import 'app/theme.dart';
import 'app/theme_provider.dart';
import 'auth/auth_provider.dart';
import 'auth/login_screen.dart';
import 'dashboard/dashboard_screen.dart';
import 'dashboard/task_provider.dart';
import 'services/supabase_service.dart';

/// Key used by [SharedPreferences] to track first-launch splash.
const _kHasSeenSplash = 'has_seen_splash';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseService.initialize();

  // Load persisted preferences.
  final prefs = await SharedPreferences.getInstance();
  final hasSeenSplash = prefs.getBool(_kHasSeenSplash) ?? false;
  final savedThemeMode = await ThemeProvider.loadSavedThemeMode();

  runApp(
    MiniTaskHubApp(
      hasSeenSplash: hasSeenSplash,
      initialThemeMode: savedThemeMode,
    ),
  );
}

/// Root widget for Mini TaskHub.
class MiniTaskHubApp extends StatelessWidget {
  final bool hasSeenSplash;
  final ThemeMode initialThemeMode;

  const MiniTaskHubApp({
    super.key,
    required this.hasSeenSplash,
    required this.initialThemeMode,
  });

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => TaskProvider()),
        ChangeNotifierProvider(
          create: (_) => ThemeProvider(initialMode: initialThemeMode),
        ),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProv, _) {
          return MaterialApp(
            title: 'Mini TaskHub',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeProv.themeMode,
            home: AppEntry(hasSeenSplash: hasSeenSplash),
          );
        },
      ),
    );
  }
}

/// Decides whether to show the onboarding splash or jump to [AuthGate].
class AppEntry extends StatefulWidget {
  final bool hasSeenSplash;

  const AppEntry({super.key, required this.hasSeenSplash});

  @override
  State<AppEntry> createState() => _AppEntryState();
}

class _AppEntryState extends State<AppEntry> {
  late bool _showSplash;

  @override
  void initState() {
    super.initState();
    _showSplash = !widget.hasSeenSplash;
  }

  void _onSplashComplete() {
    setState(() => _showSplash = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_showSplash) {
      return SplashScreen(onComplete: _onSplashComplete);
    }
    return const AuthGate();
  }
}

/// Listens to auth state and routes to the appropriate screen.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final isAuthenticated = context.watch<AuthProvider>().isAuthenticated;

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 500),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) {
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.05),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        );
      },
      child: isAuthenticated
          ? const DashboardScreen(key: ValueKey('dashboard'))
          : const LoginScreen(key: ValueKey('login')),
    );
  }
}
