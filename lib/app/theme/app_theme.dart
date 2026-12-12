import 'package:material_ui/material_ui.dart';

/// Material 3 light and night-driving dark theme definitions for YolGöz.
final class AppTheme {
  const AppTheme._();

  /// Traffic orange seed color for both light and dark themes.
  static const Color seedColor = Color(0xFFE65100);

  /// Night-driving dark scaffold background.
  static const Color darkScaffoldBackground = Color(0xFF121417);

  /// Night-driving elevated card and dialog surface.
  static const Color darkCardSurface = Color(0xFF1C2026);

  /// High-contrast traffic red for hazard/error accents in dark mode.
  static const Color darkTrafficRed = Color(0xFFEF5350);

  /// High-contrast traffic amber for warning/secondary accents in dark mode.
  static const Color darkTrafficAmber = Color(0xFFFFB300);

  /// Crisp light Material 3 theme for daytime driving.
  static ThemeData get light {
    final ColorScheme colorScheme = ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        scrolledUnderElevation: 1,
        surfaceTintColor: Colors.transparent,
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
      ),
      cardTheme: CardThemeData(
        elevation: 1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    );
  }

  /// Night-driving-friendly dark Material 3 theme with reduced glare and
  /// high-contrast traffic red/amber tones.
  static ThemeData get dark {
    final ColorScheme baseScheme = ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: Brightness.dark,
    );
    final ColorScheme colorScheme = baseScheme.copyWith(
      surface: darkScaffoldBackground,
      surfaceContainerLow: const Color(0xFF171A1F),
      surfaceContainer: darkCardSurface,
      surfaceContainerHigh: const Color(0xFF232830),
      secondary: darkTrafficAmber,
      onSecondary: const Color(0xFF1F1600),
      error: darkTrafficRed,
      onError: const Color(0xFF1F0505),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: darkScaffoldBackground,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        scrolledUnderElevation: 1,
        surfaceTintColor: Colors.transparent,
        backgroundColor: darkScaffoldBackground,
        foregroundColor: colorScheme.onSurface,
      ),
      cardTheme: CardThemeData(
        color: darkCardSurface,
        elevation: 1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: darkCardSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      drawerTheme: const DrawerThemeData(backgroundColor: Color(0xFF16191E)),
    );
  }
}
