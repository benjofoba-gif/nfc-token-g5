import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/dimensions.dart';
import '../../database/database_helper.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/pin_pad.dart';

/// PIN entry shown on every app open / resume. Offers a biometric prompt when
/// enabled, a lockout countdown after repeated failures, and a "Forgot PIN?"
/// nuclear reset.
class PinLockScreen extends StatefulWidget {
  const PinLockScreen({super.key});

  @override
  State<PinLockScreen> createState() => _PinLockScreenState();
}

class _PinLockScreenState extends State<PinLockScreen> {
  String _pin = '';
  bool _error = false;
  Timer? _lockoutTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeBiometric());
  }

  Future<void> _maybeBiometric() async {
    final auth = context.read<AuthProvider>();
    if (auth.biometricEnabled && await auth.canUseBiometrics()) {
      await auth.authenticateBiometric();
    }
  }

  void _tickLockout() {
    _lockoutTimer?.cancel();
    _lockoutTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (!context.read<AuthProvider>().isLockedOut) {
        t.cancel();
      }
      setState(() {});
    });
  }

  void _onDigit(String d) {
    final auth = context.read<AuthProvider>();
    if (auth.isLockedOut || _pin.length >= 6) return;
    setState(() {
      _error = false;
      _pin += d;
    });
    if (_pin.length == 6) _submit();
  }

  void _onBackspace() {
    if (_pin.isEmpty) return;
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  Future<void> _submit() async {
    final auth = context.read<AuthProvider>();
    final ok = await auth.verifyPin(_pin);
    if (!ok) {
      setState(() {
        _error = true;
        _pin = '';
      });
      if (auth.isLockedOut) _tickLockout();
    }
  }

  Future<void> _forgotPin() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Forgot PIN?'),
        content: const Text(
            'Resetting your PIN will permanently erase ALL tokens, '
            'transactions and settings on this device. This cannot be undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Erase Everything',
                style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await DatabaseHelper.instance.wipeAll();
      if (mounted) await context.read<AuthProvider>().clearPin();
    }
  }

  @override
  void dispose() {
    _lockoutTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final lockedOut = auth.isLockedOut;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppDimens.lg),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.lock_outline,
                  size: 56, color: AppColors.primaryLight),
              const SizedBox(height: AppDimens.lg),
              Text('Enter your PIN',
                  style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: AppDimens.sm),
              if (lockedOut)
                Text(
                  'Too many attempts. Try again in ${auth.lockoutRemaining}s',
                  style: Theme.of(context)
                      .textTheme
                      .bodyLarge
                      ?.copyWith(color: AppColors.error),
                )
              else if (_error)
                Text(
                  'Incorrect PIN (${auth.failedAttempts}/5)',
                  style: Theme.of(context)
                      .textTheme
                      .bodyLarge
                      ?.copyWith(color: AppColors.error),
                )
              else
                Text('Unlock to access your tokens',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: AppColors.textSecondary)),
              const SizedBox(height: AppDimens.xl),
              PinPad(
                pin: _pin,
                error: _error,
                disabled: lockedOut,
                onDigit: _onDigit,
                onBackspace: _onBackspace,
              ),
              const SizedBox(height: AppDimens.lg),
              if (auth.biometricEnabled)
                TextButton.icon(
                  onPressed: _maybeBiometric,
                  icon: const Icon(Icons.fingerprint),
                  label: const Text('Use biometrics'),
                ),
              TextButton(
                onPressed: _forgotPin,
                child: const Text('Forgot PIN?',
                    style: TextStyle(color: AppColors.textSecondary)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
