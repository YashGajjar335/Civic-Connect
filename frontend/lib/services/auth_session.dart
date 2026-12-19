import 'package:shared_preferences/shared_preferences.dart';
import 'package:civic_connect/screens/non_auth/login/repo/login_repo.dart';
import 'package:civic_connect/services/local_session_store.dart';
import 'package:civic_connect/utils/api/api_base_helper.dart';
import 'package:civic_connect/utils/api/api_const.dart';
import 'package:civic_connect/utils/api/api_exceptions.dart';

abstract final class AuthSession {
  static final _store = LocalSessionStore.instance;

  static String get baseUrl {
    const configured = String.fromEnvironment('BASE_URL');
    if (configured.isNotEmpty) {
      return configured;
    }
    return ApiConst.baseUrl;
  }

  static ApiBaseHelper client({String? token}) => ApiBaseHelper(
    baseUrl: baseUrl,
    tokenProvider: () async => token ?? (await _store.getSession())?.token,
  );

  static Future<LoginSession?> restore({ApiBaseHelper? api}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('civic_connect.active_session');
    } catch (_) {
      // Old prototype sessions are never trusted.
    }
    final saved = await _store.getSession();
    if (saved == null) return null;
    try {
      final response = await (api ?? client(token: saved.token)).get(
        ApiConst.profile,
      );
      final user = ApiConst.authData(response.data);
      if (user['email'] != saved.email) {
        await _store.clearSession();
        return null;
      }
      final session = LoginSession.fromJson({
        'token': saved.token,
        'user': {
          ...?saved.user?.toJson(),
          ...user,
        },
      }, fallbackEmail: saved.email);
      await _store.saveSession(session);
      return session;
    } on UnauthorizedException {
      await _store.clearSession();
      return null;
    } on ApiException {
      // Keep the verified local session available across transient network
      // timeouts or offline launches; /auth/me 401 still signs out cleanly.
      await _store.saveSession(saved);
      return saved;
    }
  }

  static Future<void> signOut({ApiBaseHelper? api}) async {
    final session = await _store.getSession();
    await _store.clearSession();
    if (session == null || session.token.isEmpty) return;
    try {
      await (api ?? client(token: session.token)).post(ApiConst.logout);
    } on ApiException {
      // Local sign-out still works offline.
    }
  }
}
