/// Application-wide constants for Civic Connect (`civic_connect`).
abstract final class AppConstants {
  /// Human-readable brand name.
  static const String appName = 'Civic Connect';

  /// Default prototype city label.
  static const String defaultCity = 'Surat';

  /// Responsive breakpoint separating mobile and desktop/rail layouts.
  static const double desktopBreakpoint = 760;

  /// Maximum width of the side rail / auth panel on wide screens.
  static const double railMaxWidth = 430;

  /// Minimum password length matching the prototype auth validation.
  static const int loginPasswordMinLength = 6;

  /// Demo account email matching the prototype "Explore demo" mode.
  static const String demoEmail = 'demo@civicconnect.local';
  static const String demoName = 'Demo resident';
}
