/// Centralized API configuration, endpoint paths, and header constants.
///
/// Configure [baseUrl] at build time using `--dart-define=BASE_URL=...` or
/// update the default environment value once the backend URL is finalized.
abstract final class ApiConst {
  /// Default placeholder base URL used when `BASE_URL` is not configured.
  static const String placeholderBaseUrl = 'https://api.example.com/v1';

  /// Base URL for backend API requests.
  static const String baseUrl = String.fromEnvironment(
    'BASE_URL',
    defaultValue: placeholderBaseUrl,
  );

  /// Whether the app should use local/mock repository responses instead of
  /// calling an unconfigured placeholder backend.
  static bool get isMockEnvironment => baseUrl == placeholderBaseUrl;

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

  /// Authentication & profile endpoint paths.
  static const String login = '/auth/login';
  static const String register = '/auth/register';
  static const String changePassword = '/auth/change-password';
  static const String profile = '/auth/me';
  static const String logout = '/auth/logout';

  static Map<String, dynamic> authData(dynamic response) {
    if (response is! Map<String, dynamic>) return {};
    final data = response['data'];
    return data is Map<String, dynamic> ? data : response;
  }

  static const String issues = '/issues';

  /// Issue sub-resources. [id] is the issue id or public code (`CC-1001`).
  static String issueSupport(String id) => '/issues/${Uri.encodeComponent(id)}/support';
  static String issueFollow(String id) => '/issues/${Uri.encodeComponent(id)}/follow';

  /// Photo upload (`multipart/form-data`, field `photo`).
  static const String uploads = '/uploads';

  /// Signed-in resident's own data.
  static const String myIssues = '/users/me/issues';
  static const String followedIssues = '/users/me/followed-issues';

  /// Saved alert places and the alert inbox.
  static const String alertPlaces = '/alert-places';
  static String alertPlace(String id) => '/alert-places/${Uri.encodeComponent(id)}';
  static const String alerts = '/alerts';
  static const String alertsReadAll = '/alerts/read-all';
  static String alertRead(String id) => '/alerts/${Uri.encodeComponent(id)}/read';
}
