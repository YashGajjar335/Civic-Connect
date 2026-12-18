import 'package:bloc_test/bloc_test.dart';
import 'package:civic_connect/screens/non_auth/login/repo/login_repo.dart';
import 'package:civic_connect/screens/non_auth/otp_verification/bloc/otp_verification_cubit.dart';
import 'package:civic_connect/screens/non_auth/otp_verification/bloc/otp_verification_state.dart';
import 'package:civic_connect/screens/non_auth/otp_verification/repo/otp_verification_repo.dart';
import 'package:civic_connect/services/otp_timer_store.dart';
import 'package:civic_connect/utils/api/api_base_helper.dart';
import 'package:civic_connect/utils/api/api_exceptions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeOtpRepo extends OtpVerificationRepo {
  bool shouldFail = false;

  _FakeOtpRepo() : super(ApiBaseHelper(), useMockAuth: true);

  @override
  Future<LoginSession?> verifyOtp({
    required String email,
    required String otp,
    required OtpPurpose purpose,
    LoginSession? pendingSession,
  }) async {
    if (shouldFail) {
      throw const ValidationException(
        message: 'Invalid OTP. Please enter 123456.',
      );
    }
    return LoginSession(email: email, name: 'Asha Patel', token: 'tok');
  }

  @override
  Future<void> resendOtp({
    required String email,
    required OtpPurpose purpose,
  }) async {}
}

void main() {
  group('OtpVerificationCubit', () {
    late _FakeOtpRepo repo;
    late OtpTimerStore timerStore;

    setUp(() {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      repo = _FakeOtpRepo();
      timerStore = OtpTimerStore();
    });

    blocTest<OtpVerificationCubit, OtpVerificationState>(
      'emits verifying then verified on valid OTP',
      build: () => OtpVerificationCubit(
        repo,
        email: 'asha@example.com',
        purpose: OtpPurpose.signUp,
        timerStore: timerStore,
        autoStartTimer: false,
      ),
      act: (cubit) => cubit.verifyOtp('123456'),
      expect: () => [
        const OtpVerificationState(status: OtpVerificationStatus.verifying),
        const OtpVerificationState(
          status: OtpVerificationStatus.verified,
          verifiedOtp: '123456',
          session: LoginSession(
            email: 'asha@example.com',
            name: 'Asha Patel',
            token: 'tok',
          ),
        ),
      ],
    );

    blocTest<OtpVerificationCubit, OtpVerificationState>(
      'emits failure when verifyOtp throws ApiException',
      build: () {
        repo.shouldFail = true;
        return OtpVerificationCubit(
          repo,
          email: 'asha@example.com',
          purpose: OtpPurpose.forgotPassword,
          timerStore: timerStore,
          autoStartTimer: false,
        );
      },
      act: (cubit) => cubit.verifyOtp('000000'),
      expect: () => [
        const OtpVerificationState(status: OtpVerificationStatus.verifying),
        const OtpVerificationState(
          status: OtpVerificationStatus.failure,
          errorMessage: 'Invalid OTP. Please enter 123456.',
        ),
      ],
    );

    test(
      'persists expiry timestamp and computes elapsed time across resume and restart',
      () async {
        var now = DateTime.utc(2026, 12, 18, 12, 0, 0);

        final cubit1 = OtpVerificationCubit(
          repo,
          email: 'asha@example.com',
          purpose: OtpPurpose.forgotPassword,
          timerStore: timerStore,
          clock: () => now,
          autoStartTimer: false,
        );

        await cubit1.restoreOrStartCountdown();
        expect(cubit1.state.secondsRemaining, 30);

        // Simulate app backgrounded for 18 seconds, then resumed
        now = now.add(const Duration(seconds: 18));
        cubit1.syncRemainingTime();
        expect(cubit1.state.secondsRemaining, 12);
        await cubit1.close();

        // Simulate app closed & reopened 7 seconds later (25s total elapsed)
        now = now.add(const Duration(seconds: 7));
        final cubit2 = OtpVerificationCubit(
          repo,
          email: 'asha@example.com',
          purpose: OtpPurpose.forgotPassword,
          timerStore: timerStore,
          clock: () => now,
          autoStartTimer: false,
        );

        await cubit2.restoreOrStartCountdown();
        expect(cubit2.state.secondsRemaining, 5);

        // Simulate returning 5 minutes later -> timer is expired (0s, Resend available)
        now = now.add(const Duration(minutes: 5));
        cubit2.syncRemainingTime();
        expect(cubit2.state.secondsRemaining, 0);
        expect(cubit2.state.canResend, isTrue);
        await cubit2.close();
      },
    );
  });
}
