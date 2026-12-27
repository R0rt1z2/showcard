import 'package:flutter/material.dart';

abstract final class ShowcardTokens {
  static const canvas = Color(0xFF0D0D0F);
  static const canvasDeep = Color(0xFF09090B);
  static const panel = Color(0xFF1A1A1E);
  static const raised = Color(0xFF222227);
  static const elevated = Color(0xFF2A2A30);
  static const overlay = Color(0xFF34343C);

  static const line = Color(0x14FFFFFF);
  static const lineSoft = Color(0x0DFFFFFF);
  static const lineStrong = Color(0x24FFFFFF);

  static const text = Color(0xFFFFFFFF);
  static const textSoft = Color(0xFFD6D6DC);
  static const muted = Color(0xFF8E8E93);
  static const faint = Color(0xFF6C6C72);

  static const coral = Color(0xFFD6D6DC);
  static const periwinkle = Color(0xFF8E8E93);
  static const lavender = Color(0xFF8E8E93);
  static const pink = Color(0xFF6C6C72);

  static const meshColors = <Color>[coral, periwinkle, lavender, pink];

  static const meshAmbient = <Color>[
    Color(0xFFFF7D6E),
    Color(0xFF7C97FF),
    Color(0xFFB48CFF),
    Color(0xFFFF7FB8),
  ];

  static const accent = Color(0xFFFFFFFF);
  static const accentInk = Color(0xFF0D0D0F);
  static const danger = Color(0xFFFF6B6B);
  static const success = Color(0xFF5FE3A1);

  static const glassFill = Color(0x2EFFFFFF);
  static const glassBorder = Color(0x4DFFFFFF);
  static const frostedDark = Color(0xB316161A);

  static const radiusXs = 10.0;
  static const radiusSmall = 16.0;
  static const radiusMedium = 20.0;
  static const radiusCard = 24.0;
  static const radiusLarge = 28.0;
  static const radiusXl = 32.0;
  static const radiusPill = 999.0;

  static const spaceXxs = 4.0;
  static const spaceXs = 8.0;
  static const spaceSm = 12.0;
  static const spaceMd = 16.0;
  static const spaceLg = 24.0;
  static const spaceXl = 36.0;
  static const spaceXxl = 56.0;

  static const maxContentWidth = 1240.0;
  static const narrowContentWidth = 760.0;
  static const gutterMobile = 20.0;
  static const gutterDesktop = 44.0;

  static const durFast = Duration(milliseconds: 140);
  static const durMedium = Duration(milliseconds: 240);
  static const durSlow = Duration(milliseconds: 420);
  static const curve = Curves.easeOutCubic;

  static const shadowSoft = <BoxShadow>[];
  static const shadowFloating = <BoxShadow>[];
  static const shadowCard = <BoxShadow>[];
}

abstract final class ShowcardType {
  static const displayFamily = 'Outfit';
  static const bodyFamily = 'Outfit';

  static const _display = TextStyle(
    color: ShowcardTokens.text,
    fontFamily: displayFamily,
    fontFamilyFallback: ['Roboto', 'Arial'],
    fontWeight: FontWeight.w600,
    height: 1.0,
    letterSpacing: -1.6,
  );

  static TextStyle display(double size) => _display.copyWith(
    fontSize: size,
    letterSpacing: -size * 0.028,
    height: size > 40 ? 0.98 : 1.04,
  );

  static TextStyle title(BuildContext context, {double size = 20}) => TextStyle(
    color: ShowcardTokens.text,
    fontFamily: displayFamily,
    fontFamilyFallback: const ['Roboto', 'Arial'],
    fontSize: size,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.4,
    height: 1.15,
  );

  static const eyebrow = TextStyle(
    color: ShowcardTokens.muted,
    fontFamily: displayFamily,
    fontFamilyFallback: ['Roboto', 'Arial'],
    fontSize: 11,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.4,
    height: 1.25,
  );

  static const body = TextStyle(
    color: ShowcardTokens.textSoft,
    fontSize: 16,
    height: 1.5,
  );
  static const bodySmall = TextStyle(
    color: ShowcardTokens.muted,
    fontSize: 14,
    height: 1.45,
  );
  static const label = TextStyle(
    color: ShowcardTokens.text,
    fontSize: 13,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.1,
  );
  static const mono = TextStyle(fontFamily: 'monospace', letterSpacing: 0.2);
}
