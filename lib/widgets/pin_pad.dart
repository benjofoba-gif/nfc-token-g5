import 'package:flutter/material.dart';

import '../core/constants/colors.dart';
import '../core/constants/dimensions.dart';

/// A 6-dot PIN display + numeric keypad used by the PIN setup and lock screens.
class PinPad extends StatelessWidget {
  /// Current entered PIN.
  final String pin;

  /// Maximum PIN length.
  final int length;

  /// Called when a digit is pressed.
  final ValueChanged<String> onDigit;

  /// Called when backspace is pressed.
  final VoidCallback onBackspace;

  /// Whether input is currently disabled (e.g. during lockout).
  final bool disabled;

  /// Whether to render the dots in the error colour.
  final bool error;

  const PinPad({
    super.key,
    required this.pin,
    required this.onDigit,
    required this.onBackspace,
    this.length = 6,
    this.disabled = false,
    this.error = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _dots(),
        const SizedBox(height: AppDimens.xl),
        _keypad(),
      ],
    );
  }

  Widget _dots() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(length, (i) {
        final filled = i < pin.length;
        final color = error
            ? AppColors.error
            : filled
                ? AppColors.primaryLight
                : AppColors.border;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          margin: const EdgeInsets.symmetric(horizontal: 8),
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: filled ? color : Colors.transparent,
            border: Border.all(color: color, width: 2),
          ),
        );
      }),
    );
  }

  Widget _keypad() {
    final keys = ['1', '2', '3', '4', '5', '6', '7', '8', '9', '', '0', '←'];
    return SizedBox(
      width: 280,
      child: GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: AppDimens.md,
        crossAxisSpacing: AppDimens.md,
        children: keys.map((k) {
          if (k.isEmpty) return const SizedBox.shrink();
          final isBackspace = k == '←';
          return Material(
            color: AppColors.surface,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: disabled
                  ? null
                  : () => isBackspace ? onBackspace() : onDigit(k),
              child: Center(
                child: isBackspace
                    ? const Icon(Icons.backspace_outlined,
                        color: AppColors.textPrimary)
                    : Text(k,
                        style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary)),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
