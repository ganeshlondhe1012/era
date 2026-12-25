enum AppThemeMode {
  system,
  light,
  dark,
  oled,
  midnight,
  dracula,
  nord,
  gruvbox,
  oneDark,
  custom,
}

class AppSettings {
  const AppSettings({required this.themeMode, this.accentColor = 0xFF2196F3});

  final AppThemeMode themeMode;

  /// Color of the Custom theme, stored as 0xAARRGGBB.
  final int accentColor;

  AppSettings copyWith({AppThemeMode? themeMode, int? accentColor}) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      accentColor: accentColor ?? this.accentColor,
    );
  }

  Map<String, dynamic> toJson() {
    return {'themeMode': themeMode.name, 'accentColor': accentColor};
  }

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final value = json['themeMode'];

    final mode = AppThemeMode.values.firstWhere(
      (e) => e.name == value,
      orElse: () => AppThemeMode.system,
    );

    return AppSettings(
      themeMode: mode,
      accentColor: json['accentColor'] as int? ?? defaults.accentColor,
    );
  }

  static const defaults = AppSettings(themeMode: AppThemeMode.system);
}
