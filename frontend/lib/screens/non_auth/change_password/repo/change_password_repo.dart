import 'package:civic_connect/services/mock_auth_store.dart';
import 'package:civic_connect/utils/api/api_base_helper.dart';
import 'package:civic_connect/utils/api/api_const.dart';

/// Repository handling password reset operations for [ChangePasswordSheet].
class ChangePasswordRepo {
  final ApiBaseHelper _apiHelper;
  final bool? _useMockOverride;

  /// Creates a [ChangePasswordRepo] backed by [_apiHelper].
  ChangePasswordRepo(this._apiHelper, {bool? useMockAuth})
    : _useMockOverride = useMockAuth;

  bool get _useMockAuth =>
      _useMockOverride ??
      (_apiHelper.client == null &&
          _apiHelper.baseUrl == ApiConst.placeholderBaseUrl);

  /// Updates the password for [email] after OTP verification.
  Future<void> resetPassword({
    required String email,
    required String otp,
    required String newPassword,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (_useMockAuth) {
      MockAuthStore.instance.resetPassword(
        email: normalizedEmail,
        otp: otp,
        newPassword: newPassword,
      );
      return;
    }

    await _apiHelper.post(
      ApiConst.resetPassword,
      requiresAuth: false,
      body: {
        'email': normalizedEmail,
        'otp': otp.trim(),
        'newPassword': newPassword,
      },
    );
  }
}
