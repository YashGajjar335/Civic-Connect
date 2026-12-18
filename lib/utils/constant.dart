/// Application-wide constants for Civic Connect (`civic_connect`).
abstract final class AppConstants {
  /// Human-readable brand name.
  static const String appName = 'Civic Connect';

  /// Default city label.
  static const String defaultCity = 'Surat';

  /// Responsive breakpoint separating mobile and desktop/rail layouts.
  static const double desktopBreakpoint = 760;

  /// Maximum width of the side rail / auth panel on wide screens.
  static const double railMaxWidth = 430;

  /// Minimum password length enforced on authentication forms.
  static const int passwordMinLength = 8;

  /// Required digit count for resident Aadhaar verification.
  static const int aadhaarLength = 12;
}
