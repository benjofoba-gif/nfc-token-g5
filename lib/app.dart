import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'providers/auth_provider.dart';
import 'providers/theme_provider.dart';
import 'screens/auth/pin_lock_screen.dart';
import 'screens/auth/pin_setup_screen.dart';
import 'screens/home/home_screen.dart';
import 'screens/onboarding/onboarding_screen.dart';

/// Root widget: builds [MaterialApp] from the active theme and renders the
/// [_AuthGate] which decides between onboarding, PIN setup, lock and home.
class NfcTokenApp extends StatelessWidget {
  const NfcTokenApp({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>();
    return MaterialApp(
      title: 'NFC Token App',
      debugShowCheckedModeBanner: false,
      themeMode: theme.mode,
      theme: AppTheme.light(accent: theme.accent),
      darkTheme: AppTheme.dark(accent: theme.accent),
      home: const _AuthGate(),
    );
  }
}

/// Decides which top-level screen to show based on onboarding + auth state, and
/// re-locks the app when it returns from the background.
class _AuthGate extends StatefulWidget {
  const _AuthGate();

  @override
  State<_AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<_AuthGate> with WidgetsBindingObserver {
  static const _onboardingKey = 'onboarding_done';
  final _storage = const FlutterSecureStorage();
  bool _checkingOnboarding = true;
  bool _onboardingDone = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadOnboarding();
  }

  Future<void> _loadOnboarding() async {
    final done = await _storage.read(key: _onboardingKey);
    setState(() {
      _onboardingDone = done == 'true';
      _checkingOnboarding = false;
    });
  }

  Future<void> _completeOnboarding() async {
    await _storage.write(key: _onboardingKey, value: 'true');
    setState(() => _onboardingDone = true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Re-lock the app whenever it is paused/backgrounded.
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      context.read<AuthProvider>().lock();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_checkingOnboarding) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (!_onboardingDone) {
      return OnboardingScreen(onDone: _completeOnboarding);
    }

    final auth = context.watch<AuthProvider>();
    switch (auth.status) {
      case AuthStatus.needsSetup:
        return const PinSetupScreen();
      case AuthStatus.locked:
      case AuthStatus.unknown:
        return const PinLockScreen();
      case AuthStatus.unlocked:
        return const HomeScreen();
    }
  }
}
