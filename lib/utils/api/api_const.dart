/// Centralized API configuration, endpoint paths, and header constants.
///
/// Configure [baseUrl] at build time using `--dart-define=BASE_URL=...` or
/// update the default environment value once the backend URL is finalized.
abstract final class ApiConst {
  /// Base URL for backend API requests.
  static const String baseUrl = String.fromEnvironment(
    'BASE_URL',
    defaultValue: 'https://api.example.com/v1',
  );

  /// Default timeout for establishing connections and awaiting responses.
  static const Duration connectTimeout = Duration(seconds: 30);

  /// Default timeout for reading the response payload.
  static const Duration receiveTimeout = Duration(seconds: 30);

  /// Common HTTP header keys and values.
  static const String headerContentType = 'Content-Type';
  static const String headerAccept = 'Accept';
  static const String headerAuthorization = 'Authorization';
  static const String mimeJson = 'application/json; charset=utf-8';
  static const String bearerPrefix = 'Bearer ';

  /// Returns default JSON headers, optionally including a bearer [token].
  static Map<String, String> defaultHeaders({String? token}) {
    final headers = <String, String>{
      headerContentType: mimeJson,
      headerAccept: 'application/json',
    };
    if (token != null && token.isNotEmpty) {
      headers[headerAuthorization] = '$bearerPrefix$token';
    }
    return headers;
  }

  /// Placeholder endpoint paths to be populated as features are implemented.
  static const String login = '/auth/login';
  static const String register = '/auth/register';
  static const String refreshToken = '/auth/refresh';
  static const String profile = '/user/profile';
}
