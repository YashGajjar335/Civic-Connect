import 'package:civic_connect/screens/non_auth/login/repo/login_repo.dart';
import 'package:civic_connect/services/mock_auth_store.dart';
import 'package:civic_connect/utils/api/api_base_helper.dart';
import 'package:civic_connect/utils/api/api_const.dart';
import 'package:civic_connect/utils/api/api_exceptions.dart';

/// Repository owning sign-up operations for [RegisterScreen].
class RegisterRepo {
  final ApiBaseHelper _apiHelper;
  final bool? _useMockOverride;

  /// Creates a [RegisterRepo] backed by [_apiHelper].
  RegisterRepo(this._apiHelper, {bool? useMockAuth})
    : _useMockOverride = useMockAuth;

  bool get _useMockAuth =>
      _useMockOverride ??
      (_apiHelper.client == null &&
          _apiHelper.baseUrl == ApiConst.placeholderBaseUrl);

  /// Creates a resident account via prototype mock store or [ApiConst.register].
  Future<LoginSession> register({
    required String fullName,
    required String email,
    required String password,
    required String aadhaarNumber,
  }) async {
    final normalizedName = fullName.trim();
    final normalizedEmail = email.trim().toLowerCase();
    final normalizedAadhaar = aadhaarNumber.replaceAll(RegExp(r'\s+'), '');

    if (_useMockAuth) {
      return MockAuthStore.instance.registerPending(
        fullName: normalizedName,
        email: normalizedEmail,
        password: password,
      );
    }

    final response = await _apiHelper.post(
      ApiConst.register,
      requiresAuth: false,
      body: {
        'name': normalizedName,
        'email': normalizedEmail,
        'password': password,
        'aadhaarNumber': normalizedAadhaar,
      },
    );

    final data = response.data;
    if (data is! Map<String, dynamic>) {
      throw const FormatApiException(
        message: 'Unexpected sign-up response format.',
      );
    }

    final parsed = LoginSession.fromJson(data, fallbackEmail: normalizedEmail);
    return LoginSession(
      email: parsed.email,
      name: parsed.name == 'Resident' && normalizedName.isNotEmpty
          ? normalizedName
          : parsed.name,
      token: parsed.token,
    );
  }
}
