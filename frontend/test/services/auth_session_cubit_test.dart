import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:civic_connect/models/auth_user_model.dart';
import 'package:civic_connect/screens/non_auth/login/repo/login_repo.dart';
import 'package:civic_connect/services/auth_session_cubit.dart';
import 'package:civic_connect/services/local_session_store.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await LocalSessionStore.instance.resetForTesting();
  });

  group('AuthSessionCubit', () {
    test('tracks logged-in user model in global state and local storage', () async {
      final cubit = AuthSessionCubit();
      addTearDown(cubit.close);

      expect(cubit.state.isLoggedIn, isFalse);
      expect(cubit.state.user, isNull);
      expect(cubit.state.token, isEmpty);

      final session = LoginSession(
        token: 'jwt-123',
        name: 'ABC',
        email: 'abc@gmail.com',
        user: AuthUserModel(
          id: '6b26339b9d4ac01f185033e3',
          name: 'ABC',
          email: 'abc@gmail.com',
          role: 'citizen',
          assuranceTier: 'demo',
          status: 'active',
          createdAt: DateTime.utc(2026, 12, 19, 7, 34, 51, 354),
        ),
      );

      await cubit.setAuthenticatedSession(session);
      expect(cubit.state.isLoggedIn, isTrue);
      expect(cubit.state.token, 'jwt-123');
      expect(cubit.state.user?.id, '6b26339b9d4ac01f185033e3');
      expect(cubit.state.user?.role, 'citizen');
      expect(LocalSessionStore.instance.isLoggedIn, isTrue);

      await cubit.clearSession();
      expect(cubit.state.isLoggedIn, isFalse);
      expect(cubit.state.session, isNull);
      expect(LocalSessionStore.instance.isLoggedIn, isFalse);
    });
  });
}
