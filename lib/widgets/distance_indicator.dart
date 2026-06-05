import 'package:flutter/material.dart';

import '../core/constants/colors.dart';
import '../core/constants/dimensions.dart';

/// A live 0–4 cm proximity indicator: a colour-coded progress bar that fills as
/// devices get closer, a riding dot, and a large animated distance readout.
///
/// Colours: red > 3 cm, amber 2–3 cm, green < 2 cm.
class DistanceIndicator extends StatelessWidget {
  /// Current distance in centimetres.
  final double distance;

  const DistanceIndicator({super.key, required this.distance});

  static const double _maxCm = AppDimens.maxTransferCm;

  Color _colorFor(double d) {
    if (d > 3.0) return AppColors.distanceFar;
    if (d >= 2.0) return AppColors.distanceClose;
    return AppColors.distanceSafe;
  }

  @override
  Widget build(BuildContext context) {
    // Clamp the displayed distance to the 0–4 cm scale; "fill" grows as the
    // device gets closer (i.e. inverse of distance).
    final clamped = distance.clamp(0.0, _maxCm);
    final fill = (1 - clamped / _maxCm).clamp(0.0, 1.0);
    final color = _colorFor(distance);
    final reduceMotion = MediaQuery.of(context).disableAnimations;

    return Column(
      children: [
        // Large live number.
        AnimatedDefaultTextStyle(
          duration: Duration(milliseconds: reduceMotion ? 0 : 200),
          style: TextStyle(
            color: color,
            fontSize: 48,
            fontWeight: FontWeight.w800,
          ),
          child: Text(distance > _maxCm
              ? '> 4 cm'
              : '${distance.toStringAsFixed(1)} cm'),
        ),
        const SizedBox(height: AppDimens.sm),
        Text(
          distance <= _maxCm ? 'In range — hold steady' : 'Bring devices closer',
          style: TextStyle(color: color, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: AppDimens.md),
        // Progress bar with riding dot.
        LayoutBuilder(builder: (context, constraints) {
          final width = constraints.maxWidth;
          return SizedBox(
            height: 28,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Align(
                  alignment: Alignment.center,
                  child: Container(
                    height: 12,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariant,
                      borderRadius:
                          BorderRadius.circular(AppDimens.radiusFull),
                    ),
                  ),
                ),
                AnimatedAlign(
                  duration: Duration(milliseconds: reduceMotion ? 0 : 200),
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: fill,
                    child: Container(
                      height: 12,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius:
                            BorderRadius.circular(AppDimens.radiusFull),
                        boxShadow: [
                          BoxShadow(
                              color: color.withValues(alpha: 0.5),
                              blurRadius: 8),
                        ],
                      ),
                    ),
                  ),
                ),
                // Riding dot at the current fill position.
                AnimatedPositioned(
                  duration: Duration(milliseconds: reduceMotion ? 0 : 200),
                  left: (fill * width - 9).clamp(0.0, width - 18),
                  top: 2,
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      border: Border.all(color: color, width: 3),
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
        const SizedBox(height: AppDimens.xs),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: const [
            Text('0 cm', style: TextStyle(color: AppColors.textSecondary)),
            Text('4 cm', style: TextStyle(color: AppColors.textSecondary)),
          ],
        ),
      ],
    );
  }
}
