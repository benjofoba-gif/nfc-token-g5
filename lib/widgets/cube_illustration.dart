import 'dart:math';

import 'package:flutter/material.dart';

import '../core/constants/colors.dart';

/// A pseudo-3D rotating cube with a pulsing purple glow, drawn with
/// [CustomPainter]. Used as the hero element on the Create Token screen.
///
/// Respects the system "reduce motion" setting (renders a static cube).
class CubeIllustration extends StatefulWidget {
  /// Size of the square drawing area.
  final double size;

  const CubeIllustration({super.key, this.size = 140});

  @override
  State<CubeIllustration> createState() => _CubeIllustrationState();
}

class _CubeIllustrationState extends State<CubeIllustration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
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
    if (reduceMotion) _controller.stop();
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final angle = reduceMotion ? 0.6 : _controller.value * 2 * pi;
          final glow = reduceMotion
              ? 0.5
              : 0.4 + 0.3 * sin(_controller.value * 2 * pi);
          return CustomPaint(
            painter: _CubePainter(angle, glow),
          );
        },
      ),
    );
  }
}

class _CubePainter extends CustomPainter {
  final double angle;
  final double glow;
  _CubePainter(this.angle, this.glow);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.28;

    // Pulsing glow beneath the cube.
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          AppColors.primary.withValues(alpha: glow),
          AppColors.primary.withValues(alpha: 0),
        ],
      ).createShader(
          Rect.fromCircle(center: center.translate(0, r), radius: r * 1.8));
    canvas.drawCircle(center.translate(0, r), r * 1.8, glowPaint);

    // 8 cube vertices in 3D, rotated around Y, projected to 2D.
    final verts = <List<double>>[
      [-1, -1, -1],
      [1, -1, -1],
      [1, 1, -1],
      [-1, 1, -1],
      [-1, -1, 1],
      [1, -1, 1],
      [1, 1, 1],
      [-1, 1, 1],
    ];
    final projected = verts.map((v) {
      final x = v[0] * cos(angle) - v[2] * sin(angle);
      final z = v[0] * sin(angle) + v[2] * cos(angle);
      final y = v[1] - z * 0.18; // slight tilt for depth
      final scale = r / (1 + z * 0.0); // simple ortho-ish projection
      return center + Offset(x * scale, y * scale);
    }).toList();

    const edges = <List<int>>[
      [0, 1], [1, 2], [2, 3], [3, 0], // back face
      [4, 5], [5, 6], [6, 7], [7, 4], // front face
      [0, 4], [1, 5], [2, 6], [3, 7], // connectors
    ];

    final facePaint = Paint()
      ..style = PaintingStyle.fill
      ..color = AppColors.primary.withValues(alpha: 0.35);
    final frontFace = Path()
      ..moveTo(projected[4].dx, projected[4].dy)
      ..lineTo(projected[5].dx, projected[5].dy)
      ..lineTo(projected[6].dx, projected[6].dy)
      ..lineTo(projected[7].dx, projected[7].dy)
      ..close();
    canvas.drawPath(frontFace, facePaint);

    final edgePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..color = AppColors.primaryLight;
    for (final e in edges) {
      canvas.drawLine(projected[e[0]], projected[e[1]], edgePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _CubePainter old) =>
      old.angle != angle || old.glow != glow;
}
