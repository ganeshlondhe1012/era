import 'package:flutter/material.dart';

import '../../features/settings/models/app_settings.dart';

class AppTheme {
  const AppTheme._();

  /// Colors the user can pick for the Custom theme.
  static const accentColors = <Color>[
    Color(0xFF2196F3), // blue
    Color(0xFF009688), // teal
    Color(0xFF4CAF50), // green
    Color(0xFFFF9800), // orange
    Color(0xFFE91E63), // pink
    Color(0xFF9C27B0), // purple
  ];

  static ThemeData light() {
    return _build(
      brightness: Brightness.light,
      seedColor: Colors.blue,
      scaffold: const Color(0xFFF5F5F5),
      card: Colors.white,
    );
  }

  static ThemeData dark() => _dark(Colors.blue, 0xFF121212, 0xFF1E1E1E);

  /// Theme for the mode picked in the settings.
  /// "System" is not handled here because Flutter switches it by itself.
  static ThemeData fromSettings(AppSettings settings) {
    return switch (settings.themeMode) {
      AppThemeMode.light => light(),
      AppThemeMode.system || AppThemeMode.dark => dark(),
      AppThemeMode.oled => _dark(Colors.blue, 0xFF000000, 0xFF090909),
      AppThemeMode.midnight => _dark(Colors.indigo, 0xFF0B1026, 0xFF151C3B),
      AppThemeMode.dracula => _dark(
        const Color(0xFFBD93F9),
        0xFF282A36,
        0xFF343746,
      ),
      AppThemeMode.nord => _dark(
        const Color(0xFF88C0D0),
        0xFF2E3440,
        0xFF3B4252,
      ),
      AppThemeMode.gruvbox => _dark(
        const Color(0xFFFABD2F),
        0xFF282828,
        0xFF3C3836,
      ),
      AppThemeMode.oneDark => _dark(
        const Color(0xFF61AFEF),
        0xFF282C34,
        0xFF31353F,
      ),
      AppThemeMode.custom => _dark(
        Color(settings.accentColor),
        0xFF121212,
        0xFF1E1E1E,
      ),
    };
  }

  static ThemeData _dark(Color accent, int background, int card) {
    return _build(
      brightness: Brightness.dark,
      seedColor: accent,
      scaffold: Color(background),
      card: Color(card),
    );
  }

  static ThemeData _build({
    required Brightness brightness,
    required Color seedColor,
    required Color scaffold,
    required Color card,
  }) {
    final scheme = ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: brightness,
      // The screens are painted with these two colors.
      surface: scaffold,
      surfaceContainerHighest: card,
    );

    return ThemeData(
      useMaterial3: true,

      brightness: brightness,

      colorScheme: scheme,

      scaffoldBackgroundColor: scaffold,

      cardColor: card,

      appBarTheme: AppBarTheme(
        elevation: 0,
        centerTitle: false,
        backgroundColor: scaffold,
        foregroundColor: scheme.onSurface,
      ),

      dividerColor: scheme.outlineVariant,

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),

      cardTheme: CardThemeData(
        elevation: 0,
        color: card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),

      listTileTheme: const ListTileThemeData(dense: false),
    );
  }
}
