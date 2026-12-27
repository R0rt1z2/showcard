import 'package:flutter/material.dart';

import '../theme/showcard_tokens.dart';

class ShowcardMark extends StatelessWidget {
  const ShowcardMark({this.size = 34, super.key});
  final double size;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: ShowcardTokens.raised,
        borderRadius: BorderRadius.circular(size * 0.3),
        border: Border.all(color: ShowcardTokens.line),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Transform.translate(
            offset: Offset(-size * 0.08, 0),
            child: Transform.rotate(
              angle: -0.2,
              child: Container(
                width: size * 0.36,
                height: size * 0.48,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(size * 0.07),
                  border: Border.all(
                    color: ShowcardTokens.muted,
                    width: size * 0.045,
                  ),
                ),
              ),
            ),
          ),
          Transform.translate(
            offset: Offset(size * 0.07, size * 0.01),
            child: Transform.rotate(
              angle: 0.12,
              child: Container(
                width: size * 0.36,
                height: size * 0.48,
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(size * 0.07),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ShowcardBrand extends StatelessWidget {
  const ShowcardBrand({
    this.size = 30,
    this.showVersion = false,
    this.markOnly = false,
    super.key,
  });
  final double size;
  final bool showVersion;
  final bool markOnly;

  @override
  Widget build(BuildContext context) {
    if (markOnly) return ShowcardMark(size: size);
    final accent = Theme.of(context).colorScheme.primary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ShowcardMark(size: size),
        const SizedBox(width: 10),
        Text(
          'showcard',
          style: TextStyle(
            color: ShowcardTokens.text,
            fontSize: size * 0.66,
            fontFamily: ShowcardType.displayFamily,
            fontWeight: FontWeight.w800,
            letterSpacing: -size * 0.03,
            height: 1,
          ),
        ),
        if (showVersion) ...[
          const SizedBox(width: 6),
          Text(
            '2.0',
            style: TextStyle(
              fontFamily: ShowcardType.displayFamily,
              fontSize: size * 0.32,
              fontWeight: FontWeight.w700,
              color: accent,
              height: 1.2,
            ),
          ),
        ],
      ],
    );
  }
}
