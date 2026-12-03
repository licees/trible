import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Deep navy canvas with the teal / blue ambient glows from the mockup.
class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF071021), AppColors.background, AppColors.backgroundDeep],
              stops: [0, 0.45, 1],
            ),
          ),
        ),
        const _Glow(alignment: Alignment.topRight, color: AppColors.glowTeal, size: 620, opacity: 0.85),
        const _Glow(alignment: Alignment(-1.15, 0.95), color: AppColors.glowBlue, size: 640, opacity: 0.8),
        const _Glow(alignment: Alignment(1.1, 0.55), color: AppColors.glowGreen, size: 420, opacity: 0.4),
        const _Glow(alignment: Alignment(-0.9, -1.2), color: Color(0xFF0A2A5C), size: 520, opacity: 0.75),
        child,
      ],
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({
    required this.alignment,
    required this.color,
    required this.size,
    required this.opacity,
  });

  final Alignment alignment;
  final Color color;
  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Align(
        alignment: alignment,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                color.withValues(alpha: opacity),
                color.withValues(alpha: 0),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
