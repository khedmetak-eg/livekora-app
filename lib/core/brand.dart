import 'package:flutter/material.dart';

/// نفس شكل الموقع: أخضر غامق، خلفية فاتحة، أحمر للحظات المباشرة.
class Brand {
  Brand._();

  static const Color green = Color(0xFF0F7A3D);
  static const Color greenDark = Color(0xFF0A5A2C);
  static const Color greenSoft = Color(0xFFE9F4EC);
  static const Color ink = Color(0xFF11150F);
  static const Color ink2 = Color(0xFF3C443A);
  static const Color muted = Color(0xFF6B7568);
  static const Color bg = Color(0xFFF5F6F2);
  static const Color line = Color(0xFFE2E6DD);
  static const Color line2 = Color(0xFFEEF1EA);
  static const Color live = Color(0xFFC62828);
  static const Color amber = Color(0xFFA35A00);

  static const Color darkBg = Color(0xFF0E1310);
  static const Color darkSurface = Color(0xFF161D18);
  static const Color darkSurface2 = Color(0xFF1E2721);
  static const Color darkInk = Color(0xFFE8EEE7);
  static const Color darkMuted = Color(0xFF9AA79A);
  static const Color darkLine = Color(0xFF2A342C);

  static const String fontFamily = 'Cairo';

  static TextStyle t(
    double size, {
    FontWeight weight = FontWeight.w500,
    Color? color,
    double height = 1.45,
  }) {
    return TextStyle(
      fontFamily: fontFamily,
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
    );
  }

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final scheme = ColorScheme(
      brightness: brightness,
      primary: isDark ? const Color(0xFF2BA673) : green,
      onPrimary: Colors.white,
      primaryContainer: isDark ? const Color(0xFF10352A) : greenSoft,
      onPrimaryContainer: isDark ? darkInk : greenDark,
      secondary: isDark ? const Color(0xFF2BA673) : greenDark,
      onSecondary: Colors.white,
      secondaryContainer: isDark ? const Color(0xFF153F30) : greenSoft,
      onSecondaryContainer: isDark ? darkInk : greenDark,
      tertiary: amber,
      error: isDark ? const Color(0xFFFF8A80) : const Color(0xFFB3261E),
      onError: isDark ? const Color(0xFF3B0907) : Colors.white,
      surface: isDark ? darkSurface : Colors.white,
      onSurface: isDark ? darkInk : ink,
      surfaceContainerHighest: isDark ? darkSurface2 : const Color(0xFFF0F3EE),
      outline: isDark ? darkLine : line,
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: isDark ? darkBg : bg,
      fontFamily: fontFamily,
    );

    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: isDark ? darkLine : line),
    );

    return base.copyWith(
      textTheme: base.textTheme
          .apply(fontFamily: fontFamily, bodyColor: scheme.onSurface, displayColor: scheme.onSurface)
          .copyWith(
            bodyLarge: t(15, color: scheme.onSurface),
            bodyMedium: t(14, color: scheme.onSurface),
            titleMedium: t(16, weight: FontWeight.w700, color: scheme.onSurface),
            titleLarge: t(19, weight: FontWeight.w800, color: scheme.onSurface),
          ),
      appBarTheme: AppBarTheme(
        backgroundColor: isDark ? darkSurface : Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
        foregroundColor: scheme.onSurface,
        titleTextStyle: t(19, weight: FontWeight.w800, color: scheme.onSurface),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? darkSurface2 : const Color(0xFFF3F6F0),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(
          borderSide: BorderSide(color: isDark ? const Color(0xFF2BA673) : green, width: 1.6),
        ),
        errorBorder: border.copyWith(borderSide: BorderSide(color: scheme.error)),
        hintStyle: t(14, color: isDark ? darkMuted : muted),
        labelStyle: t(14, color: isDark ? darkMuted : muted),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: isDark ? const Color(0xFF2BA673) : green,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: t(16, weight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: isDark ? const Color(0xFF2BA673) : green,
          minimumSize: const Size.fromHeight(48),
          side: BorderSide(color: isDark ? darkLine : line),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: t(15, weight: FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: isDark ? const Color(0xFF2BA673) : green,
          textStyle: t(14, weight: FontWeight.w700),
        ),
      ),
      dividerTheme: DividerThemeData(color: isDark ? darkLine : line, thickness: 1, space: 1),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: isDark ? darkSurface2 : ink,
        contentTextStyle: t(14, color: Colors.white),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      cardTheme: CardTheme(
        color: isDark ? darkSurface : Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: isDark ? darkLine : line),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: isDark ? darkSurface : Colors.white,
        indicatorColor: isDark ? const Color(0xFF153F30) : greenSoft,
        labelTextStyle: WidgetStatePropertyAll(t(12, weight: FontWeight.w600)),
        height: 66,
      ),
    );
  }
}
