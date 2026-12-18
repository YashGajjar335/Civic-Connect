import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:civic_connect/screens/non_auth/login/repo/login_repo.dart';
import 'package:civic_connect/screens/non_auth/register/repo/register_repo.dart';
import 'package:civic_connect/screens/non_auth/otp_verification/repo/otp_verification_repo.dart';
import 'package:civic_connect/screens/non_auth/change_password/repo/change_password_repo.dart';
import 'package:civic_connect/services/auth_session.dart';
import 'package:civic_connect/services/local_session_store.dart';
import 'package:civic_connect/utils/api/api_exceptions.dart';

void main() {
  test('Flutter repositories against Express and MongoDB', () async {
    const email = 'asha@example.org';
    const password = 'Live@1234';
    const next = 'Next@1234';
    final api = AuthSession.client();
    final otp = OtpVerificationRepo(api);
    final login = LoginRepo(api);
    String code() =>
        File(Platform.environment['TEST_MAILBOX']!).readAsStringSync();
    final pending = await RegisterRepo(
      api,
    ).register(fullName: 'Asha Patel', email: email, password: password);
    expect(pending.token, isEmpty);
    await otp.resendOtp(email: email, purpose: OtpPurpose.signUp);
    final verified = await otp.verifyOtp(
      email: email,
      otp: code(),
      purpose: OtpPurpose.signUp,
    );
    expect(verified!.name, 'Asha Patel');
    await LocalSessionStore.instance.saveSession(verified);
    expect((await AuthSession.restore())?.email, email);
    await AuthSession.signOut();
    expect(await AuthSession.restore(), isNull);
    final active = await login.login(email: email, password: password);
    await LocalSessionStore.instance.saveSession(active);
    await login.requestPasswordResetOtp(email: email);
    await otp.verifyOtp(
      email: email,
      otp: code(),
      purpose: OtpPurpose.forgotPassword,
    );
    await ChangePasswordRepo(
      api,
    ).resetPassword(email: email, otp: code(), newPassword: next);
    expect(await AuthSession.restore(), isNull);
    await expectLater(
      login.login(email: email, password: password),
      throwsA(isA<UnauthorizedException>()),
    );
    expect((await login.login(email: email, password: next)).email, email);
  });
}
