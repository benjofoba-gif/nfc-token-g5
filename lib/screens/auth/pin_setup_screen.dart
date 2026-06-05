import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/dimensions.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/pin_pad.dart';

/// First-time PIN creation with a confirmation step.
class PinSetupScreen extends StatefulWidget {
  const PinSetupScreen({super.key});

  @override
  State<PinSetupScreen> createState() => _PinSetupScreenState();
}

class _PinSetupScreenState extends State<PinSetupScreen> {
  String _pin = '';
  String? _firstEntry;
  bool _error = false;

  String get _title =>
      _firstEntry == null ? 'Create a 6-digit PIN' : 'Confirm your PIN';

  void _onDigit(String d) {
    if (_pin.length >= 6) return;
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
    await Future<void>.delayed(const Duration(milliseconds: 150));
    if (_firstEntry == null) {
      setState(() {
        _firstEntry = _pin;
        _pin = '';
      });
    } else if (_firstEntry == _pin) {
      // ignore: use_build_context_synchronously
      final auth = context.read<AuthProvider>();
      await auth.setupPin(_pin);
    } else {
      setState(() {
        _error = true;
        _pin = '';
        _firstEntry = null;
      });
    }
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
              const Icon(Icons.shield_outlined,
                  size: 56, color: AppColors.primaryLight),
              const SizedBox(height: AppDimens.lg),
              Text(_title,
                  style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: AppDimens.sm),
              Text(
                _error
                    ? 'PINs did not match. Try again.'
                    : 'This PIN secures access to your tokens.',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color:
                        _error ? AppColors.error : AppColors.textSecondary),
              ),
              const SizedBox(height: AppDimens.xxl),
              PinPad(
                pin: _pin,
                error: _error,
                onDigit: _onDigit,
                onBackspace: _onBackspace,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
