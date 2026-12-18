import 'package:civic_connect/res/res_text_styles.dart';
import 'package:civic_connect/screens/non_auth/otp_verification/otp_verification_sheet.dart';
import 'package:civic_connect/screens/non_auth/otp_verification/repo/otp_verification_repo.dart';
import 'package:civic_connect/services/mock_auth_store.dart';
import 'package:civic_connect/services/otp_timer_store.dart';
import 'package:civic_connect/utils/api/api_base_helper.dart';
import 'package:civic_connect/utils/constant.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pinput/pinput.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _buildSheetHost({
  required OtpPurpose purpose,
  required ValueChanged<OtpVerificationResult?> onResult,
  OtpTimerStore? timerStore,
  DateTime Function()? clock,
}) {
  return ScreenUtilInit(
    key: UniqueKey(),
    designSize: AppConstants.designSize,
    minTextAdapt: true,
    fontSizeResolver: FontSizeResolvers.radius,
    builder: (_, _) => MaterialApp(
      theme: AppTheme.light,
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () async {
                final res = await showOtpVerificationSheet(
                  context: context,
                  email: 'asha@example.com',
                  purpose: purpose,
                  apiHelper: ApiBaseHelper(),
                  timerStore: timerStore,
                  clock: clock,
                );
                onResult(res);
              },
              child: const Text('Open OTP Sheet'),
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    MockAuthStore.instance.reset();
  });

  testWidgets(
    'OtpVerificationSheet places Resend OTP between Pinput and Verify OTP, hides prototype note, and updates on resume',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(393, 852));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      var now = DateTime.utc(2026, 12, 18, 12, 0, 0);
      final timerStore = OtpTimerStore();

      await tester.pumpWidget(
        _buildSheetHost(
          purpose: OtpPurpose.signUp,
          onResult: (_) {},
          timerStore: timerStore,
          clock: () => now,
        ),
      );

      await tester.tap(find.text('Open OTP Sheet'));
      await tester.pumpAndSettle();

      expect(find.byType(Pinput), findsOneWidget);
      expect(find.textContaining('Use prototype OTP'), findsNothing);
      expect(find.text('Resend OTP in 30s'), findsOneWidget);
      expect(find.text('Resend OTP'), findsNothing);

      // Verify Resend OTP countdown is positioned below Pinput and above Verify OTP
      final pinputBottom = tester.getBottomLeft(find.byType(Pinput)).dy;
      final resendTop = tester.getTopLeft(find.text('Resend OTP in 30s')).dy;
      final verifyTop = tester.getTopLeft(find.text('Verify OTP')).dy;
      expect(resendTop, greaterThan(pinputBottom));
      expect(resendTop, lessThan(verifyTop));

      // Simulate backgrounding for 18 seconds, then app lifecycle resume
      now = now.add(const Duration(seconds: 18));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      await tester.pump();
      expect(find.text('Resend OTP in 12s'), findsOneWidget);

      // Simulate returning after countdown expired -> Resend OTP button appears
      now = now.add(const Duration(seconds: 15));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('Resend OTP'), findsOneWidget);

      // Clicking Resend OTP restarts 30s countdown
      await tester.tap(find.text('Resend OTP'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Resend OTP in 30s'), findsOneWidget);
      expect(find.text('Resend OTP'), findsNothing);
    },
  );

  testWidgets(
    'OtpVerificationSheet validates Pinput and returns verified OTP 123456',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(393, 852));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      OtpVerificationResult? captured;
      await tester.pumpWidget(
        _buildSheetHost(
          purpose: OtpPurpose.forgotPassword,
          onResult: (res) => captured = res,
        ),
      );

      await tester.tap(find.text('Open OTP Sheet'));
      await tester.pumpAndSettle();

      // Empty submit shows validator message
      await tester.tap(find.text('Verify OTP'));
      await tester.pump();
      expect(find.text('OTP is required.'), findsOneWidget);

      // Wrong 6-digit OTP shows error from repository
      await tester.enterText(find.byType(Pinput), '999999');
      await tester.pumpAndSettle();
      expect(find.text('Invalid OTP. Please enter 123456.'), findsOneWidget);
      expect(captured, isNull);

      // Correct OTP 123456 completes and pops sheet with result
      await tester.enterText(find.byType(Pinput), '123456');
      await tester.pumpAndSettle();
      expect(captured, isNotNull);
      expect(captured!.otp, '123456');
    },
  );
}
