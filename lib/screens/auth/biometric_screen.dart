import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/dimensions.dart';
import '../../providers/auth_provider.dart';
import 'pin_lock_screen.dart';

/// A dedicated fingerprint / Face ID screen with a "Use PIN instead" fallback.
///
/// The main lock flow ([PinLockScreen]) already triggers biometrics inline;
/// this screen is available for an explicit biometric-first experience.
class BiometricScreen extends StatefulWidget {
  const BiometricScreen({super.key});

  @override
  State<BiometricScreen> createState() => _BiometricScreenState();
}

class _BiometricScreenState extends State<BiometricScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _authenticate());
  }

  Future<void> _authenticate() async {
    await context.read<AuthProvider>().authenticateBiometric();
  }

  void _usePin() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const PinLockScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppDimens.lg),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                iconSize: 96,
                color: AppColors.primaryLight,
                icon: const Icon(Icons.fingerprint),
                onPressed: _authenticate,
              ),
              const SizedBox(height: AppDimens.lg),
              Text('Authenticate to continue',
                  style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: AppDimens.sm),
              Text('Use your fingerprint or face to unlock',
                  style: Theme.of(context)
                      .textTheme
                      .bodyLarge
                      ?.copyWith(color: AppColors.textSecondary)),
              const SizedBox(height: AppDimens.xl),
              TextButton(
                  onPressed: _usePin, child: const Text('Use PIN instead')),
            ],
          ),
        ),
      ),
    );
  }
}
