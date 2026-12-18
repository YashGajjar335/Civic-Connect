import 'package:civic_connect/screens/non_auth/login/repo/login_repo.dart';
import 'package:civic_connect/services/mock_auth_store.dart';
import 'package:civic_connect/utils/api/api_base_helper.dart';
import 'package:civic_connect/utils/api/api_const.dart';
import 'package:civic_connect/utils/api/api_exceptions.dart';

/// Flow purpose for [OtpVerificationScreen].
enum OtpPurpose {
  /// Verifying a newly created resident account before opening the dashboard.
  signUp,

  /// Verifying a password-reset request before opening Change Password.
  forgotPassword,
}

/// Repository handling OTP verification and resend operations.
class OtpVerificationRepo {
  final ApiBaseHelper _apiHelper;
  final bool? _useMockOverride;

  /// Creates an [OtpVerificationRepo] backed by [_apiHelper].
  OtpVerificationRepo(this._apiHelper, {bool? useMockAuth})
    : _useMockOverride = useMockAuth;

  bool get _useMockAuth =>
      _useMockOverride ??
      (_apiHelper.client == null &&
          _apiHelper.baseUrl == ApiConst.placeholderBaseUrl);

  /// Verifies [otp] for [email] and [purpose].
  ///
  /// For [OtpPurpose.signUp], returns the authenticated [LoginSession].
  Future<LoginSession?> verifyOtp({
    required String email,
    required String otp,
    required OtpPurpose purpose,
    LoginSession? pendingSession,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final normalizedOtp = otp.trim();

    if (_useMockAuth) {
      final session = MockAuthStore.instance.verifyOtp(
        email: normalizedEmail,
        otp: normalizedOtp,
        isSignUp: purpose == OtpPurpose.signUp,
      );
      if (purpose == OtpPurpose.signUp) {
        return session ?? pendingSession;
      }
      return null;
    }

    final response = await _apiHelper.post(
      ApiConst.verifyOtp,
      requiresAuth: false,
      body: {
        'email': normalizedEmail,
        'otp': normalizedOtp,
        'purpose': purpose.name,
      },
    );

    if (purpose == OtpPurpose.forgotPassword) {
      return null;
    }

    final data = ApiConst.authData(response.data);
    if (data.isNotEmpty) {
      final session = LoginSession.fromJson(
        data,
        fallbackEmail: normalizedEmail,
      );
      if (session.token.trim().isEmpty) {
        throw const FormatApiException(message: 'Missing session token.');
      }
      return session;
    }
    throw const FormatApiException(
      message: 'Unexpected OTP verification response format.',
    );
  }

  /// Requests a fresh OTP for [email] and [purpose].
  Future<void> resendOtp({
    required String email,
    required OtpPurpose purpose,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (_useMockAuth) {
      MockAuthStore.instance.resendOtp(email: normalizedEmail);
      return;
    }

    await _apiHelper.post(
      ApiConst.resendOtp,
      requiresAuth: false,
      body: {'email': normalizedEmail, 'purpose': purpose.name},
    );
  }
}
