import 'package:flutter/material.dart';

abstract final class AppTheme {
  static const violet = Color(0xFF8B5CF6);
  static const blue = Color(0xFF3B82F6);

  static ThemeData get light => _build(
    Brightness.light,
    const Color(0xFFF7F8FC),
    Colors.white,
    const Color(0xFF111827),
    const Color(0xFF7650DF),
  );
  static ThemeData get dark => _build(
    Brightness.dark,
    const Color(0xFF0B1020),
    const Color(0xFF151C30),
    const Color(0xFFF8FAFC),
    violet,
  );

  static ThemeData _build(
    Brightness b,
    Color bg,
    Color surface,
    Color text,
    Color primary,
  ) {
    final scheme = ColorScheme.fromSeed(seedColor: violet, brightness: b)
        .copyWith(
          primary: primary,
          onPrimary: Colors.white,
          surface: surface,
          onSurface: text,
        );
    return ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: bg,
      appBarTheme: AppBarTheme(backgroundColor: bg, foregroundColor: text),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }
}
