import 'package:civic_connect/screens/non_auth/change_password/repo/change_password_repo.dart';
import 'package:civic_connect/screens/non_auth/login/repo/login_repo.dart';
import 'package:civic_connect/services/mock_auth_store.dart';
import 'package:civic_connect/utils/api/api_base_helper.dart';
import 'package:civic_connect/utils/api/api_exceptions.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() {
    MockAuthStore.instance.reset();
  });

  group('ChangePasswordRepo (mock prototype mode)', () {
    test('updates stored password so new password signs in cleanly', () async {
      MockAuthStore.instance.registerPending(
        fullName: 'Asha Patel',
        email: 'asha@example.com',
        password: 'OldPassword@1',
      );

      final changeRepo = ChangePasswordRepo(ApiBaseHelper());
      await changeRepo.resetPassword(
        email: 'asha@example.com',
        otp: '123456',
        newPassword: 'NewPassword@1',
      );

      final loginRepo = LoginRepo(ApiBaseHelper());
      await expectLater(
        loginRepo.login(email: 'asha@example.com', password: 'OldPassword@1'),
        throwsA(isA<UnauthorizedException>()),
      );

      final session = await loginRepo.login(
        email: 'asha@example.com',
        password: 'NewPassword@1',
      );
      expect(session.email, 'asha@example.com');
    });
  });
}
