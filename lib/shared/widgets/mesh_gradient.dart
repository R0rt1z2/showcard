import 'package:flutter/material.dart';

import '../theme/showcard_tokens.dart';

class MeshGradient extends StatelessWidget {
  const MeshGradient({
    required this.child,
    this.colors = ShowcardTokens.meshColors,
    this.radius = ShowcardTokens.radiusLarge,
    this.padding = EdgeInsets.zero,
    this.seed = 0,
    this.opacity = 1.0,
    this.scrim = false,
    this.border = true,
    this.borderRadius,
    super.key,
  });

  final Widget child;
  final List<Color> colors;
  final double radius;
  final EdgeInsetsGeometry padding;
  final int seed;
  final double opacity;
  final bool scrim;
  final bool border;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final shape = borderRadius ?? BorderRadius.circular(radius);
    return ClipRRect(
      borderRadius: shape,
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _MeshPainter(
            colors: colors,
            seed: seed,
            opacity: opacity,
            scrim: scrim,
          ),
          foregroundPainter: border ? _MeshBorderPainter(shape) : null,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

class _MeshPainter extends CustomPainter {
  const _MeshPainter({
    required this.colors,
    required this.seed,
    required this.opacity,
    required this.scrim,
  });

  final List<Color> colors;
  final int seed;
  final double opacity;
  final bool scrim;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    if (rect.isEmpty) return;
    canvas.drawRect(rect, Paint()..color = ShowcardTokens.panel);
  }

  @override
  bool shouldRepaint(covariant _MeshPainter oldDelegate) =>
      oldDelegate.colors != colors ||
      oldDelegate.seed != seed ||
      oldDelegate.opacity != opacity ||
      oldDelegate.scrim != scrim;
}

class _MeshBorderPainter extends CustomPainter {
  const _MeshBorderPainter(this.shape);
  final BorderRadius shape;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = ShowcardTokens.lineStrong;
    canvas.drawRRect(shape.toRRect(Offset.zero & size).deflate(0.5), paint);
  }

  @override
  bool shouldRepaint(covariant _MeshBorderPainter oldDelegate) =>
      oldDelegate.shape != shape;
}

class GlassBadge extends StatelessWidget {
  const GlassBadge({
    required this.child,
    this.size,
    this.padding = const EdgeInsets.all(10),
    this.radius = ShowcardTokens.radiusPill,
    this.color,
    super.key,
  });

  final Widget child;
  final double? size;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(radius);
    return Container(
      width: size,
      height: size,
      padding: padding,
      alignment: size == null ? null : Alignment.center,
      decoration: BoxDecoration(
        color: color ?? ShowcardTokens.raised,
        borderRadius: shape,
        border: Border.all(color: ShowcardTokens.glassBorder),
      ),
      child: child,
    );
  }
}

class MeshIconBadge extends StatelessWidget {
  const MeshIconBadge({
    required this.icon,
    this.size = 46,
    this.seed = 0,
    this.iconSize,
    this.radius = 16,
    super.key,
  });

  final IconData icon;
  final double size;
  final int seed;
  final double? iconSize;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: MeshGradient(
        radius: radius,
        seed: seed,
        opacity: 0.94,
        border: false,
        child: Center(
          child: Icon(
            icon,
            color: ShowcardTokens.text,
            size: iconSize ?? size * 0.46,
          ),
        ),
      ),
    );
  }
}
