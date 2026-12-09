import 'package:material_ui/material_ui.dart';

/// Material 3 light and dark theme definitions for YolGöz.
final class AppTheme {
  const AppTheme._();

  static const Color _seedColor = Color(0xFFE65100);

  /// Light color theme.
  static ThemeData get light => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _seedColor,
          brightness: Brightness.light,
        ),
      );

  /// Dark color theme.
  static ThemeData get dark => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _seedColor,
          brightness: Brightness.dark,
        ),
      );
}
