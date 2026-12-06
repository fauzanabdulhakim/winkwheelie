import 'package:material_ui/material_ui.dart';

/// Definisi palet warna dan gaya visual konsisten untuk Blink Runner AR.
abstract final class AppTheme {
  static const Color primary = Color(0xFF0EA5E9);
  static const Color secondary = Color(0xFFF97316);
  static const Color surfaceDark = Color(0xFF0F172A);
  static const Color cardDark = Color(0xE61E293B);

  /// Warna dan ketebalan border seragam untuk seluruh card UI permainan.
  static const Color cardBorder = Color(0x59CBD5E1);
  static const double cardBorderWidth = 1.4;

  static const Color accentGreen = Color(0xFF22C55E);
  static const Color danger = Color(0xFFEF4444);
  static const Color warning = Color(0xFFFACC15);

  static ThemeData buildTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        brightness: Brightness.dark,
        primary: primary,
        secondary: secondary,
        surface: surfaceDark,
        error: danger,
      ),
      scaffoldBackgroundColor: surfaceDark,
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: secondary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.4,
          ),
        ),
      ),
    );
  }
}
