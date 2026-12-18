import 'dart:ui';

/// Application-wide constants for Civic Connect (`civic_connect`).
abstract final class AppConstants {
  /// Human-readable brand name.
  static const String appName = 'Civic Connect';

  /// Default map city label.
  static const String defaultCity = 'Ahmedabad';

  /// Base design dimensions (iPhone 16 logical resolution) for `flutter_screenutil`.
  static const Size designSize = Size(393, 852);

  /// Responsive breakpoint separating mobile and desktop/rail layouts.
  static const double desktopBreakpoint = 760;

  /// Maximum width of the side rail / auth panel on wide screens.
  static const double railMaxWidth = 430;

  /// Minimum password length enforced on authentication forms.
  static const int passwordMinLength = 8;

  /// Required digit count for resident Aadhaar verification.
  static const int aadhaarLength = 12;

  /// Static prototype OTP used for Sign Up and Forgot Password verification.
  static const String staticOtp = '123456';

  /// Required OTP digit length.
  static const int otpLength = 6;

  /// Resend OTP countdown duration in seconds.
  static const int otpResendSeconds = 30;

  /// Microsoft Clarity project identifier.
  static const String clarityProjectId = 'zuxwndxqvz';
}
