import 'package:equatable/equatable.dart';

import 'package:civic_connect/utils/api/api_base_helper.dart';
import 'package:civic_connect/utils/api/api_const.dart';
import 'package:civic_connect/utils/api/api_exceptions.dart';

/// Authenticated session details returned by [LoginRepo].
class LoginSession extends Equatable {
  /// User email address.
  final String email;

  /// Display name of the signed-in resident.
  final String name;

  /// Access token returned by the backend.
  final String token;

  /// Creates a [LoginSession].
  const LoginSession({
    required this.email,
    required this.name,
    this.token = '',
  });

  /// Creates a [LoginSession] from a backend JSON payload.
  factory LoginSession.fromJson(
    Map<String, dynamic> json, {
    required String fallbackEmail,
  }) {
    final user = json['user'];
    final userMap = user is Map<String, dynamic> ? user : json;

    final rawEmail = userMap['email'];
    final rawName =
        userMap['name'] ?? userMap['fullName'] ?? userMap['full_name'];
    final rawToken =
        json['token'] ?? json['accessToken'] ?? json['access_token'];

    return LoginSession(
      email: rawEmail is String && rawEmail.trim().isNotEmpty
          ? rawEmail.trim()
          : fallbackEmail,
      name: rawName is String && rawName.trim().isNotEmpty
          ? rawName.trim()
          : 'Resident',
      token: rawToken is String ? rawToken : '',
    );
  }

  @override
  List<Object?> get props => [email, name, token];
}

/// Repository owning login operations for [LoginScreen].
class LoginRepo {
  final ApiBaseHelper _apiHelper;

  LoginRepo(this._apiHelper);

  Future<LoginSession> login({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final response = await _apiHelper.post(
      ApiConst.login,
      requiresAuth: false,
      body: {'email': normalizedEmail, 'password': password},
    );

    final data = ApiConst.authData(response.data);
    if (data.isEmpty) {
      throw const FormatApiException(
        message: 'Unexpected sign-in response format.',
      );
    }

    final session = LoginSession.fromJson(data, fallbackEmail: normalizedEmail);
    if (session.token.trim().isEmpty) {
      throw const FormatApiException(message: 'Missing session token.');
    }
    return session;
  }
}
