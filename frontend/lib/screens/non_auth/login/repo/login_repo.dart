import 'package:equatable/equatable.dart';

import 'package:civic_connect/models/auth_user_model.dart';
import 'package:civic_connect/utils/api/api_base_helper.dart';
import 'package:civic_connect/utils/api/api_const.dart';
import 'package:civic_connect/utils/api/api_exceptions.dart';

/// Authenticated session details returned by [LoginRepo] and [RegisterRepo].
class LoginSession extends Equatable {
  /// User email address.
  final String email;

  /// Display name of the signed-in resident.
  final String name;

  /// Access token returned by the backend.
  final String token;

  /// Full user profile returned by the backend.
  final AuthUserModel? user;

  /// Creates a [LoginSession].
  const LoginSession({
    required this.email,
    required this.name,
    this.token = '',
    this.user,
  });

  /// Whether this session carries valid authenticated credentials.
  bool get isLoggedIn => token.trim().isNotEmpty && email.trim().isNotEmpty;

  /// User profile guaranteed non-null for UI and persistence.
  AuthUserModel get resolvedUser =>
      user ?? AuthUserModel(name: name, email: email.trim().toLowerCase());

  /// Backend user ID (`user.id`).
  String get id => user?.id ?? '';

  /// Backend user role (`user.role`).
  String get role => user?.role ?? '';

  /// Backend assurance tier (`user.assuranceTier`).
  String get assuranceTier => user?.assuranceTier ?? '';

  /// Backend account status (`user.status`).
  String get status => user?.status ?? '';

  /// Account creation timestamp (`user.createdAt`).
  DateTime? get createdAt => user?.createdAt;

  /// Creates a [LoginSession] from a backend JSON payload.
  factory LoginSession.fromJson(
    Map<String, dynamic> json, {
    required String fallbackEmail,
  }) {
    final rawUser = json['user'];
    final userMap = rawUser is Map<String, dynamic> ? rawUser : json;
    final parsedUser = AuthUserModel.fromJson(
      userMap,
      fallbackEmail: fallbackEmail,
    );
    final rawToken =
        json['token'] ?? json['accessToken'] ?? json['access_token'];

    return LoginSession(
      email: parsedUser.email,
      name: parsedUser.name,
      token: rawToken is String ? rawToken : '',
      user: parsedUser,
    );
  }

  /// Serializes the full session (`token` + complete `user` model) into JSON.
  Map<String, dynamic> toJson() {
    return <String, dynamic>{'token': token, 'user': resolvedUser.toJson()};
  }

  @override
  List<Object?> get props => [email, name, token, user];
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
