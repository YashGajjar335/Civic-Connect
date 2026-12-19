import 'package:civic_connect/screens/non_auth/login/repo/login_repo.dart';
import 'package:civic_connect/utils/api/api_base_helper.dart';
import 'package:civic_connect/utils/api/api_const.dart';
import 'package:civic_connect/utils/api/api_exceptions.dart';

/// Repository owning sign-up operations for [RegisterScreen].
class RegisterRepo {
  final ApiBaseHelper _apiHelper;

  RegisterRepo(this._apiHelper);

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

    final data = ApiConst.authData(response.data);
    if (data.isEmpty) {
      throw const FormatApiException(
        message: 'Unexpected sign-up response format.',
      );
    }

    final parsed = LoginSession.fromJson(data, fallbackEmail: normalizedEmail);
    if (parsed.token.trim().isEmpty) {
      throw const FormatApiException(message: 'Missing session token.');
    }
    final effectiveName = parsed.name == 'Resident' && normalizedName.isNotEmpty
        ? normalizedName
        : parsed.name;
    return LoginSession(
      email: parsed.email,
      name: effectiveName,
      token: parsed.token,
      user: parsed.user?.copyWith(name: effectiveName),
    );
  }
}
