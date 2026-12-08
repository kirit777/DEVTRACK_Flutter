class AppConstants {
  AppConstants._();

  static const String appName = 'DevTrack';
  static const String appTagline = 'Your Development. Organized.';
  static const String appVersion = '1.0.0';
  static const int databaseSchemaVersion = 1;
  static const String databaseFileName = 'devtrack_workspace.sqlite';

  // Spacing Grid (8pt system)
  static const double spaceXxs = 4.0;
  static const double spaceXs = 8.0;
  static const double spaceSm = 12.0;
  static const double spaceMd = 16.0;
  static const double spaceLg = 20.0;
  static const double spaceXl = 24.0;
  static const double space2xl = 32.0;

  // Radii
  static const double radiusSm = 6.0;
  static const double radiusMd = 10.0;
  static const double radiusLg = 14.0;
  static const double radiusXl = 18.0;

  // Layout Breakpoints
  static const double tabletBreakpoint = 768.0;
  static const double desktopBreakpoint = 1140.0;
  static const double maxContentWidth = 1280.0;

  // SharedPreferences Keys
  static const String prefThemeMode = 'devtrack_theme_mode';
  static const String prefAccentColor = 'devtrack_accent_color';
  static const String prefDateFormat = 'devtrack_date_format';
  static const String prefUse24HourTime = 'devtrack_use_24h_time';
  static const String prefNotificationsEnabled = 'devtrack_notifications_enabled';
  static const String prefDefaultProjectSort = 'devtrack_default_project_sort';
}
