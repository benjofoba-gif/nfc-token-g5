import 'package:flutter/material.dart';

import '../core/constants/colors.dart';

/// A breathing NFC pulse-wave animation drawn between two phone illustrations.
///
/// Honours the system "reduce motion" setting by rendering a static glow when
/// animations are disabled.
class NfcAnimation extends StatefulWidget {
  /// Tint of the pulse rings.
  final Color color;

  /// Overall size of the square animation area.
  final double size;

  const NfcAnimation({
    super.key,
    this.color = AppColors.accent,
    this.size = 160,
  });

  @override
  State<NfcAnimation> createState() => _NfcAnimationState();
}

class _NfcAnimationState extends State<NfcAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    if (reduceMotion) {
      _controller.stop();
      return SizedBox(
        width: widget.size,
        height: widget.size,
        child: Center(
          child: Icon(Icons.nfc, size: widget.size * 0.4, color: widget.color),
        ),
      );
    }
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return CustomPaint(
            painter: _PulsePainter(_controller.value, widget.color),
            child: Center(
              child: Icon(Icons.nfc,
                  size: widget.size * 0.32, color: widget.color),
            ),
          );
        },
      ),
    );
  }
}

class _PulsePainter extends CustomPainter {
  final double progress;
  final Color color;
  _PulsePainter(this.progress, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = size.width / 2;
    // Three staggered rings expanding and fading out.
    for (var i = 0; i < 3; i++) {
      final t = (progress + i / 3) % 1.0;
      final radius = maxRadius * t;
      final opacity = (1 - t).clamp(0.0, 1.0);
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = color.withValues(alpha: opacity * 0.6);
      canvas.drawCircle(center, radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _PulsePainter old) =>
      old.progress != progress || old.color != color;
}
