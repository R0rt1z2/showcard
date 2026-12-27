import 'package:flutter/material.dart';

import '../../core/services/haptics.dart';
import '../theme/showcard_tokens.dart';

class SurfaceCard extends StatelessWidget {
  const SurfaceCard({
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.color,
    this.radius = ShowcardTokens.radiusCard,
    this.onTap,
    this.borderColor,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final double radius;
  final VoidCallback? onTap;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(radius);
    final border = BorderSide(
      color: borderColor ?? ShowcardTokens.line,
    );
    Widget inner = Padding(padding: padding, child: child);
    if (onTap != null) {
      inner = InkWell(
        onTap: () {
          Haptics.tap();
          onTap!();
        },
        borderRadius: shape,
        splashColor: Colors.transparent,
        highlightColor: Colors.white.withValues(alpha: 0.025),
        child: inner,
      );
    }
    return Material(
      color: color ?? ShowcardTokens.panel,
      shape: RoundedRectangleBorder(borderRadius: shape, side: border),
      child: inner,
    );
  }
}

class PressableScale extends StatefulWidget {
  const PressableScale({
    required this.child,
    this.onTap,
    this.onLongPress,
    this.scale = 0.972,
    this.duration = ShowcardTokens.durFast,
    super.key,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double scale;
  final Duration duration;

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale> {
  bool _pressed = false;

  void _set(bool value) {
    if (_pressed != value && mounted) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null || widget.onLongPress != null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap == null
          ? null
          : () {
              Haptics.tap();
              widget.onTap!();
            },
      onLongPress: widget.onLongPress == null
          ? null
          : () {
              Haptics.tap();
              widget.onLongPress!();
            },
      onTapDown: enabled ? (_) => _set(true) : null,
      onTapUp: enabled ? (_) => _set(false) : null,
      onTapCancel: enabled ? () => _set(false) : null,
      child: AnimatedScale(
        scale: _pressed ? widget.scale : 1,
        duration: widget.duration,
        curve: ShowcardTokens.curve,
        child: AnimatedOpacity(
          opacity: _pressed ? 0.92 : 1,
          duration: widget.duration,
          child: widget.child,
        ),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {this.trailing, this.subtitle, super.key});
  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: ShowcardType.title(context, size: 21)),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(subtitle!, style: ShowcardType.bodySmall),
              ],
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}

class Eyebrow extends StatelessWidget {
  const Eyebrow(this.text, {this.color, super.key});
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    style: ShowcardType.eyebrow.copyWith(color: color ?? ShowcardTokens.muted),
  );
}
