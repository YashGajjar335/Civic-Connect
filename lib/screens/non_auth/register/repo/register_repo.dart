import 'package:civic_connect/screens/non_auth/login/repo/login_repo.dart';
import 'package:civic_connect/utils/api/api_base_helper.dart';
import 'package:civic_connect/utils/api/api_const.dart';
import 'package:civic_connect/utils/api/api_exceptions.dart';
import 'package:civic_connect/utils/constant.dart';

/// Repository owning sign-up and demo-entry operations for [RegisterScreen].
class RegisterRepo {
  final ApiBaseHelper _apiHelper;

  /// Creates a [RegisterRepo] backed by [_apiHelper].
  RegisterRepo(this._apiHelper);

  /// Creates an account via [ApiConst.register].
  ///
  /// Matching the prototype demo behavior, dummy Aadhaar input is validated on
  /// the form only and is never transmitted or stored.
  Future<LoginSession> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final normalizedName = fullName.trim();
    final normalizedEmail = email.trim().toLowerCase();

    final response = await _apiHelper.post(
      ApiConst.register,
      requiresAuth: false,
      body: {
        'name': normalizedName,
        'email': normalizedEmail,
        'password': password,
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

  /// Starts a local demo session matching the prototype's "Explore demo" flow.
  Future<LoginSession> loginDemo() async {
    return const LoginSession(
      email: AppConstants.demoEmail,
      name: AppConstants.demoName,
      isDemo: true,
    );
  }
}
