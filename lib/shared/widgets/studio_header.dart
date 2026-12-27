import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/showcard_tokens.dart';
import 'mesh_gradient.dart';
import 'surface_card.dart';

class StudioBackdrop extends StatelessWidget {
  const StudioBackdrop({
    required this.child,
    this.tint = const [ShowcardTokens.coral, ShowcardTokens.periwinkle],
    super.key,
  });

  final Widget child;
  final List<Color> tint;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(color: ShowcardTokens.canvas),
      child: Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(
            child: RepaintBoundary(
              child: CustomPaint(painter: _BackdropPainter(tint)),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _BackdropPainter extends CustomPainter {
  const _BackdropPainter(this.tint);
  final List<Color> tint;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = ShowcardTokens.canvas);
    if (rect.isEmpty || tint.isEmpty) return;
    final span = math.max(size.width, size.height);

    void glow(Offset center, double radius, Color color, double alpha) {
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: alpha),
            color.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: radius));
      canvas.drawRect(rect, paint);
    }

    glow(
      Offset(size.width * 0.92, -size.height * 0.04),
      span * 0.72,
      tint[0],
      0.2,
    );
    if (tint.length > 1) {
      glow(
        Offset(size.width * 0.04, size.height * 0.82),
        span * 0.68,
        tint[1],
        0.14,
      );
    }
    if (tint.length > 2) {
      glow(
        Offset(size.width * 0.5, size.height * 0.35),
        span * 0.5,
        tint[2],
        0.07,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BackdropPainter oldDelegate) =>
      oldDelegate.tint != tint;
}

class StudioIconButton extends StatelessWidget {
  const StudioIconButton({
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.filled = false,
    this.glass = false,
    this.size = 44,
    super.key,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final String? tooltip;
  final bool filled;
  final bool glass;
  final double size;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final onAccent = accent.computeLuminance() > 0.55
        ? ShowcardTokens.accentInk
        : ShowcardTokens.text;
    final Widget visual;
    if (glass) {
      visual = GlassBadge(
        size: size,
        padding: EdgeInsets.zero,
        child: Icon(icon, size: size * 0.46, color: ShowcardTokens.text),
      );
    } else {
      visual = Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: filled ? accent : ShowcardTokens.panel,
          border: filled ? null : Border.all(color: ShowcardTokens.line),
        ),
        child: Icon(
          icon,
          size: size * 0.46,
          color: filled ? onAccent : ShowcardTokens.text,
        ),
      );
    }
    final button = Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: visual,
      ),
    );
    final withTip = tooltip == null
        ? button
        : Tooltip(message: tooltip!, child: button);
    return PressableScale(onTap: onTap, child: withTip);
  }
}

class StudioHeader extends StatelessWidget {
  const StudioHeader({
    required this.title,
    this.subtitle,
    this.leading,
    this.actions = const [],
    this.horizontalPadding = ShowcardTokens.gutterMobile,
    super.key,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final List<Widget> actions;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        horizontalPadding,
        14,
        horizontalPadding,
        12,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 12)],
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ShowcardType.display(28)
                      .copyWith(height: 1.05, color: ShowcardTokens.text),
                ),
                if (subtitle != null && subtitle!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ShowcardType.bodySmall.copyWith(
                        color: ShowcardTokens.muted,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (actions.isNotEmpty) ...[
            const SizedBox(width: 12),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < actions.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  actions[i],
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}
