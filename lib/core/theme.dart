import 'package:flutter/material.dart';

import 'palette.dart';

abstract final class AppTheme {
  static const String display = 'Cinzel';
  static const String body = 'Manrope';

  static ThemeData build() {
    final ColorScheme scheme =
        ColorScheme.fromSeed(
          seedColor: Palette.storm,
          brightness: Brightness.light,
        ).copyWith(
          primary: Palette.storm,
          secondary: Palette.gold,
          surface: Palette.marble,
          onSurface: Palette.ink,
        );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: Palette.skyHaze,
      fontFamily: body,
      splashFactory: InkSparkle.splashFactory,
      textTheme: _textTheme(),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: Palette.deep),
        titleTextStyle: TextStyle(
          fontFamily: display,
          fontSize: 19,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.1,
          color: Palette.deep,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: Palette.deep,
        contentTextStyle: const TextStyle(
          fontFamily: body,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Palette.marble,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.75),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        hintStyle: const TextStyle(color: Palette.inkSoft),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.9)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Palette.gold, width: 1.6),
        ),
      ),
    );
  }

  static TextTheme _textTheme() {
    return const TextTheme(
      displaySmall: TextStyle(
        fontFamily: display,
        fontWeight: FontWeight.w900,
        color: Palette.deep,
        letterSpacing: 1.2,
      ),
      headlineMedium: TextStyle(
        fontFamily: display,
        fontWeight: FontWeight.w700,
        color: Palette.deep,
        letterSpacing: 1.1,
      ),
      headlineSmall: TextStyle(
        fontFamily: display,
        fontWeight: FontWeight.w700,
        color: Palette.deep,
        letterSpacing: 0.9,
      ),
      titleLarge: TextStyle(
        fontFamily: display,
        fontWeight: FontWeight.w700,
        color: Palette.deep,
        letterSpacing: 0.6,
      ),
      titleMedium: TextStyle(
        fontFamily: body,
        fontWeight: FontWeight.w700,
        color: Palette.ink,
      ),
      bodyLarge: TextStyle(fontFamily: body, color: Palette.ink),
      bodyMedium: TextStyle(fontFamily: body, color: Palette.ink),
      bodySmall: TextStyle(fontFamily: body, color: Palette.inkSoft),
      labelLarge: TextStyle(
        fontFamily: body,
        fontWeight: FontWeight.w700,
        color: Palette.ink,
      ),
    );
  }
}
