import 'package:flutter/material.dart';

import 'showcard_tokens.dart';

abstract final class ShowcardTheme {
  static ThemeData dark({Color accent = ShowcardTokens.accent}) {
    final onAccent = _readableOn(accent);
    final scheme = ColorScheme.dark(
      brightness: Brightness.dark,
      primary: accent,
      onPrimary: onAccent,
      primaryContainer: ShowcardTokens.raised,
      onPrimaryContainer: ShowcardTokens.text,
      secondary: ShowcardTokens.lavender,
      onSecondary: ShowcardTokens.canvas,
      secondaryContainer: ShowcardTokens.raised,
      onSecondaryContainer: ShowcardTokens.text,
      surface: ShowcardTokens.canvas,
      onSurface: ShowcardTokens.text,
      surfaceContainerHighest: ShowcardTokens.elevated,
      outline: ShowcardTokens.line,
      outlineVariant: ShowcardTokens.lineSoft,
      error: ShowcardTokens.danger,
      onError: ShowcardTokens.canvas,
    );
    final baseText = Typography.whiteMountainView.apply(
      fontFamily: ShowcardType.bodyFamily,
      bodyColor: ShowcardTokens.text,
      displayColor: ShowcardTokens.text,
    );
    return ThemeData(
      brightness: Brightness.dark,
      useMaterial3: true,
      fontFamily: ShowcardType.bodyFamily,
      scaffoldBackgroundColor: ShowcardTokens.canvas,
      canvasColor: ShowcardTokens.canvas,
      colorScheme: scheme,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      hoverColor: Colors.white.withValues(alpha: 0.03),
      textTheme: baseText.copyWith(
        displayLarge: baseText.displayLarge?.copyWith(
          fontFamily: ShowcardType.displayFamily,
          fontWeight: FontWeight.w700,
          letterSpacing: -2.0,
          height: 0.98,
        ),
        displaySmall: baseText.displaySmall?.copyWith(
          fontFamily: ShowcardType.displayFamily,
          fontWeight: FontWeight.w700,
          letterSpacing: -1.4,
          height: 1.0,
        ),
        headlineMedium: baseText.headlineMedium?.copyWith(
          fontFamily: ShowcardType.displayFamily,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.9,
          height: 1.06,
        ),
        headlineSmall: baseText.headlineSmall?.copyWith(
          fontFamily: ShowcardType.displayFamily,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.5,
          height: 1.12,
        ),
        titleLarge: baseText.titleLarge?.copyWith(
          fontFamily: ShowcardType.displayFamily,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.4,
        ),
        titleMedium: baseText.titleMedium?.copyWith(
          fontFamily: ShowcardType.displayFamily,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.2,
        ),
        titleSmall: baseText.titleSmall?.copyWith(
          fontFamily: ShowcardType.displayFamily,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: baseText.bodyLarge?.copyWith(fontSize: 16.5, height: 1.5),
        bodyMedium: baseText.bodyMedium?.copyWith(
          fontSize: 15.5,
          height: 1.5,
          color: ShowcardTokens.textSoft,
        ),
        bodySmall: baseText.bodySmall?.copyWith(
          fontSize: 14,
          color: ShowcardTokens.muted,
          height: 1.45,
        ),
        labelLarge: baseText.labelLarge?.copyWith(
          fontWeight: FontWeight.w600,
          letterSpacing: 0.1,
          fontSize: 14.5,
        ),
        labelSmall: baseText.labelSmall?.copyWith(
          color: ShowcardTokens.muted,
          letterSpacing: 1.4,
          fontWeight: FontWeight.w600,
          fontSize: 11,
        ),
      ),
      iconTheme: const IconThemeData(color: ShowcardTokens.textSoft, size: 21),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        foregroundColor: ShowcardTokens.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: 4,
        titleTextStyle: TextStyle(
          color: ShowcardTokens.text,
          fontFamily: ShowcardType.displayFamily,
          fontSize: 20,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.3,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          backgroundColor: ShowcardTokens.panel,
          foregroundColor: ShowcardTokens.text,
          disabledBackgroundColor: ShowcardTokens.panel,
          disabledForegroundColor: ShowcardTokens.faint,
          shape: const CircleBorder(),
          side: const BorderSide(color: ShowcardTokens.line),
          iconSize: 20,
        ),
      ),
      cardTheme: CardThemeData(
        color: ShowcardTokens.panel,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ShowcardTokens.radiusCard),
          side: const BorderSide(color: ShowcardTokens.line),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: ShowcardTokens.lineSoft,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: ShowcardTokens.raised,
        hintStyle: const TextStyle(
          color: ShowcardTokens.muted,
          fontSize: 15,
          fontWeight: FontWeight.w400,
        ),
        labelStyle: const TextStyle(color: ShowcardTokens.muted, fontSize: 14),
        floatingLabelStyle: TextStyle(color: accent, fontSize: 12.5),
        prefixIconColor: ShowcardTokens.muted,
        suffixIconColor: ShowcardTokens.muted,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 15,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(ShowcardTokens.radiusMedium),
          borderSide: const BorderSide(color: ShowcardTokens.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(ShowcardTokens.radiusMedium),
          borderSide: const BorderSide(color: ShowcardTokens.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(ShowcardTokens.radiusMedium),
          borderSide: BorderSide(color: accent, width: 1.4),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(ShowcardTokens.radiusMedium),
          borderSide: const BorderSide(color: ShowcardTokens.danger),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: onAccent,
          disabledBackgroundColor: ShowcardTokens.raised,
          disabledForegroundColor: ShowcardTokens.muted,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          textStyle: const TextStyle(
            fontFamily: ShowcardType.bodyFamily,
            fontWeight: FontWeight.w600,
            fontSize: 15,
            letterSpacing: 0,
          ),
          shape: const StadiumBorder(),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ShowcardTokens.text,
          backgroundColor: Colors.white.withValues(alpha: 0.04),
          side: const BorderSide(color: ShowcardTokens.lineStrong),
          minimumSize: const Size(0, 46),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          textStyle: const TextStyle(
            fontFamily: ShowcardType.bodyFamily,
            fontWeight: FontWeight.w500,
            fontSize: 14.5,
          ),
          shape: const StadiumBorder(),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: accent,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          textStyle: const TextStyle(
            fontFamily: ShowcardType.bodyFamily,
            fontWeight: FontWeight.w600,
            fontSize: 14,
            letterSpacing: 0.1,
          ),
          shape: const StadiumBorder(),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.white.withValues(alpha: 0.05),
        selectedColor: ShowcardTokens.text,
        disabledColor: ShowcardTokens.raised,
        side: const BorderSide(color: ShowcardTokens.line),
        labelStyle: const TextStyle(
          color: ShowcardTokens.textSoft,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        secondaryLabelStyle: const TextStyle(
          color: ShowcardTokens.accentInk,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        showCheckmark: false,
        pressElevation: 0,
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: accent,
        inactiveTrackColor: ShowcardTokens.lineStrong,
        thumbColor: accent,
        overlayColor: accent.withValues(alpha: 0.12),
        trackHeight: 3,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 18),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? onAccent
              : ShowcardTokens.muted,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? accent
              : ShowcardTokens.raised,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? accent
              : ShowcardTokens.lineStrong,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: ShowcardTokens.elevated,
        contentTextStyle: const TextStyle(
          color: ShowcardTokens.text,
          fontWeight: FontWeight.w500,
          fontSize: 14,
          fontFamily: ShowcardType.bodyFamily,
        ),
        behavior: SnackBarBehavior.floating,
        insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 92),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ShowcardTokens.radiusMedium),
          side: const BorderSide(color: ShowcardTokens.lineStrong),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: ShowcardTokens.panel,
        modalBackgroundColor: ShowcardTokens.panel,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: ShowcardTokens.lineStrong,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(ShowcardTokens.radiusXl),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: ShowcardTokens.panel,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: const TextStyle(
          color: ShowcardTokens.text,
          fontFamily: ShowcardType.displayFamily,
          fontSize: 20,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.2,
        ),
        contentTextStyle: const TextStyle(
          color: ShowcardTokens.textSoft,
          fontSize: 15.5,
          height: 1.5,
          fontFamily: ShowcardType.bodyFamily,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ShowcardTokens.radiusLarge),
          side: const BorderSide(color: ShowcardTokens.line),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: ShowcardTokens.elevated,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        textStyle: const TextStyle(
          color: ShowcardTokens.text,
          fontSize: 14,
          fontWeight: FontWeight.w500,
          fontFamily: ShowcardType.bodyFamily,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ShowcardTokens.radiusMedium),
          side: const BorderSide(color: ShowcardTokens.line),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: accent),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: ShowcardTokens.elevated,
          borderRadius: BorderRadius.circular(ShowcardTokens.radiusSmall),
          border: Border.all(color: ShowcardTokens.line),
        ),
        textStyle: const TextStyle(
          color: ShowcardTokens.text,
          fontSize: 12,
          fontFamily: ShowcardType.bodyFamily,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: ShowcardTokens.panel,
        indicatorColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 66,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontFamily: ShowcardType.bodyFamily,
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: states.contains(WidgetState.selected)
                ? ShowcardTokens.text
                : ShowcardTokens.muted,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 22,
            color: states.contains(WidgetState.selected)
                ? ShowcardTokens.text
                : ShowcardTokens.muted,
          ),
        ),
      ),
      navigationRailTheme: const NavigationRailThemeData(
        backgroundColor: Colors.transparent,
        indicatorColor: Colors.transparent,
        selectedIconTheme: IconThemeData(color: ShowcardTokens.text, size: 22),
        unselectedIconTheme: IconThemeData(
          color: ShowcardTokens.muted,
          size: 21,
        ),
        selectedLabelTextStyle: TextStyle(
          fontFamily: ShowcardType.bodyFamily,
          color: ShowcardTokens.text,
          fontWeight: FontWeight.w600,
          fontSize: 11.5,
        ),
        unselectedLabelTextStyle: TextStyle(
          fontFamily: ShowcardType.bodyFamily,
          color: ShowcardTokens.muted,
          fontWeight: FontWeight.w500,
          fontSize: 11.5,
        ),
      ),
    );
  }

  static Color _readableOn(Color background) {
    final luminance = background.computeLuminance();
    return luminance > 0.55 ? ShowcardTokens.canvas : ShowcardTokens.text;
  }
}
