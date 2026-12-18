import 'package:civic_connect/screens/non_auth/otp_verification/repo/otp_verification_repo.dart';
import 'package:civic_connect/services/mock_auth_store.dart';
import 'package:civic_connect/utils/api/api_base_helper.dart';
import 'package:civic_connect/utils/api/api_exceptions.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() {
    MockAuthStore.instance.reset();
  });

  group('OtpVerificationRepo (mock prototype mode)', () {
    test(
      'verifies static OTP 123456 for sign-up and returns session',
      () async {
        MockAuthStore.instance.registerPending(
          fullName: 'Asha Patel',
          email: 'asha@example.com',
          password: 'Password@1',
        );

        final repo = OtpVerificationRepo(ApiBaseHelper());
        final session = await repo.verifyOtp(
          email: 'asha@example.com',
          otp: '123456',
          purpose: OtpPurpose.signUp,
        );

        expect(session, isNotNull);
        expect(session!.email, 'asha@example.com');
        expect(session.name, 'Asha Patel');
      },
    );

    test('verifies static OTP 123456 for forgot-password', () async {
      final repo = OtpVerificationRepo(ApiBaseHelper());
      final session = await repo.verifyOtp(
        email: 'asha@example.com',
        otp: '123456',
        purpose: OtpPurpose.forgotPassword,
      );

      expect(session, isNull);
    });

    test('throws ValidationException for incorrect OTP', () async {
      final repo = OtpVerificationRepo(ApiBaseHelper());
      await expectLater(
        repo.verifyOtp(
          email: 'asha@example.com',
          otp: '000000',
          purpose: OtpPurpose.signUp,
        ),
        throwsA(isA<ValidationException>()),
      );
    });
  });
}
