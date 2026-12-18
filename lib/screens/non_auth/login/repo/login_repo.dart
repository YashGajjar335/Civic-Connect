import 'package:equatable/equatable.dart';

import 'package:civic_connect/utils/api/api_base_helper.dart';
import 'package:civic_connect/utils/api/api_const.dart';
import 'package:civic_connect/utils/api/api_exceptions.dart';
import 'package:civic_connect/utils/constant.dart';

/// Authenticated session details returned by [LoginRepo].
class LoginSession extends Equatable {
  /// User email address.
  final String email;

  /// Display name of the signed-in resident.
  final String name;

  /// Access token returned by the backend (empty in local demo mode).
  final String token;

  /// Whether the session was started in local prototype demo mode.
  final bool isDemo;

  /// Creates a [LoginSession].
  const LoginSession({
    required this.email,
    required this.name,
    this.token = '',
    this.isDemo = false,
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
  List<Object?> get props => [email, name, token, isDemo];
}

/// Repository owning login and demo-entry data operations for [LoginScreen].
class LoginRepo {
  final ApiBaseHelper _apiHelper;

  /// Creates a [LoginRepo] backed by [apiHelper].
  LoginRepo(this._apiHelper);

  /// Signs in with [email] and [password] via [ApiConst.login].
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

    final data = response.data;
    if (data is! Map<String, dynamic>) {
      throw const FormatApiException(
        message: 'Unexpected sign-in response format.',
      );
    }

    return LoginSession.fromJson(data, fallbackEmail: normalizedEmail);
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
