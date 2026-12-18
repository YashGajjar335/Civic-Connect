import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:pinput/pinput.dart';

import 'package:civic_connect/res/res_colors.dart';
import 'package:civic_connect/res/res_fonts.dart';
import 'package:civic_connect/res/res_text_styles.dart';
import 'package:civic_connect/screens/non_auth/login/repo/login_repo.dart';
import 'package:civic_connect/screens/non_auth/otp_verification/bloc/otp_verification_cubit.dart';
import 'package:civic_connect/screens/non_auth/otp_verification/bloc/otp_verification_state.dart';
import 'package:civic_connect/screens/non_auth/otp_verification/repo/otp_verification_repo.dart';
import 'package:civic_connect/services/app_telemetry.dart';
import 'package:civic_connect/services/otp_timer_store.dart';
import 'package:civic_connect/utils/api/api_base_helper.dart';
import 'package:civic_connect/utils/constant.dart';
import 'package:civic_connect/utils/validators/validator.dart';
import 'package:civic_connect/widget/view/common_button.dart';

/// Result returned when [OtpVerificationSheet] completes verification.
class OtpVerificationResult {
  /// Authenticated session returned for [OtpPurpose.signUp].
  final LoginSession? session;

  /// Verified OTP code entered by the user.
  final String otp;

  /// Creates an [OtpVerificationResult].
  const OtpVerificationResult({this.session, required this.otp});
}

/// Opens the reusable OTP verification bottom sheet for Sign Up or Forgot
/// Password flows and returns [OtpVerificationResult] upon success.
Future<OtpVerificationResult?> showOtpVerificationSheet({
  required BuildContext context,
  required String email,
  required OtpPurpose purpose,
  LoginSession? pendingSession,
  ApiBaseHelper? apiHelper,
  OtpTimerStore? timerStore,
  ClockNow? clock,
}) {
  return showModalBottomSheet<OtpVerificationResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: ResColors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(ResFonts.radiusDialog.r),
      ),
    ),
    builder: (_) => BlocProvider(
      create: (_) => OtpVerificationCubit(
        OtpVerificationRepo(apiHelper ?? ApiBaseHelper()),
        email: email,
        purpose: purpose,
        pendingSession: pendingSession,
        timerStore: timerStore,
        clock: clock,
      ),
      child: OtpVerificationSheet(email: email, purpose: purpose),
    ),
  );
}

/// Reusable bottom sheet for OTP entry, countdown lifecycle tracking, and
/// validation using `pinput`.
class OtpVerificationSheet extends StatefulWidget {
  /// Email address receiving the OTP.
  final String email;

  /// Whether verification completes Sign Up or Forgot Password.
  final OtpPurpose purpose;

  /// Creates an [OtpVerificationSheet].
  const OtpVerificationSheet({
    super.key,
    required this.email,
    required this.purpose,
  });

  @override
  State<OtpVerificationSheet> createState() => _OtpVerificationSheetState();
}

class _OtpVerificationSheetState extends State<OtpVerificationSheet>
    with WidgetsBindingObserver {
  final _formKey = GlobalKey<FormState>();
  final _otpController = TextEditingController();
  final _otpFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(
      AppTelemetry.logScreenView(
        screenName: 'otp_verification_sheet',
        screenClass: 'OtpVerificationSheet',
      ),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      context.read<OtpVerificationCubit>().syncRemainingTime();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _otpController.dispose();
    _otpFocus.dispose();
    super.dispose();
  }

  void _onVerifyPressed() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    unawaited(
      AppTelemetry.logEvent(
        'otp_verify_attempt',
        parameters: {'purpose': widget.purpose.name},
      ),
    );
    context.read<OtpVerificationCubit>().verifyOtp(_otpController.text);
  }

  void _onResendPressed() {
    unawaited(
      AppTelemetry.logEvent(
        'otp_resend',
        parameters: {'purpose': widget.purpose.name},
      ),
    );
    context.read<OtpVerificationCubit>().resendOtp();
  }

  @override
  Widget build(BuildContext context) {
    final viewInsetsBottom = MediaQuery.viewInsetsOf(context).bottom;
    final isWide =
        MediaQuery.sizeOf(context).width >= AppConstants.desktopBreakpoint;
    final horizontalPadding = isWide ? ResFonts.spaceXl.r : ResFonts.spaceXl.w;
    final pinWidth = isWide ? 46.r : 46.w;
    final pinHeight = 52.h;

    final defaultPinTheme = PinTheme(
      width: pinWidth,
      height: pinHeight,
      textStyle: ResTextStyles.h2.copyWith(
        fontSize: 18.sp,
        color: ResColors.ink,
      ),
      decoration: BoxDecoration(
        color: ResColors.white,
        borderRadius: BorderRadius.circular(ResFonts.radiusInput.r),
        border: Border.all(color: ResColors.inputBorder),
      ),
    );

    final focusedPinTheme = defaultPinTheme.copyWith(
      decoration: defaultPinTheme.decoration?.copyWith(
        border: Border.all(color: ResColors.primary, width: 1.5),
      ),
    );

    final submittedPinTheme = defaultPinTheme.copyWith(
      decoration: defaultPinTheme.decoration?.copyWith(
        color: ResColors.fieldBg,
        border: Border.all(color: ResColors.primary),
      ),
    );

    final errorPinTheme = defaultPinTheme.copyWith(
      decoration: defaultPinTheme.decoration?.copyWith(
        border: Border.all(color: ResColors.statusReportedAccent),
      ),
    );

    return BlocConsumer<OtpVerificationCubit, OtpVerificationState>(
      listenWhen: (previous, next) => previous.status != next.status,
      listener: (context, state) {
        if (state.status == OtpVerificationStatus.failure &&
            state.errorMessage != null) {
          unawaited(
            AppTelemetry.logEvent(
              'otp_verify_failure',
              parameters: {'reason': state.errorMessage!},
            ),
          );
        } else if (state.status == OtpVerificationStatus.verified) {
          unawaited(
            AppTelemetry.logEvent(
              'otp_verify_success',
              parameters: {'purpose': widget.purpose.name},
            ),
          );
          Navigator.of(context).pop(
            OtpVerificationResult(
              session: state.session,
              otp: state.verifiedOtp ?? _otpController.text.trim(),
            ),
          );
        }
      },
      builder: (context, state) {
        return Material(
          type: MaterialType.transparency,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.only(bottom: viewInsetsBottom),
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    16.h,
                    horizontalPadding,
                    24.h,
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Container(
                            width: 40.w,
                            height: 4.h,
                            decoration: BoxDecoration(
                              color: ResColors.line,
                              borderRadius: BorderRadius.circular(2.r),
                            ),
                          ),
                        ),
                        SizedBox(height: 18.h),
                        Text(
                          'Verify your email',
                          style: ResTextStyles.h1.copyWith(fontSize: 22.sp),
                        ),
                        SizedBox(height: 6.h),
                        Text(
                          'Enter the 6-digit verification code sent to ${widget.email}.',
                          style: ResTextStyles.subtitle.copyWith(
                            fontSize: 13.sp,
                          ),
                        ),
                        SizedBox(height: 14.h),
                        Text(
                          'OTP code',
                          style: ResTextStyles.fieldLabel.copyWith(
                            fontSize: 12.5.sp,
                          ),
                        ),
                        SizedBox(height: 10.h),
                        Pinput(
                          length: AppConstants.otpLength,
                          controller: _otpController,
                          focusNode: _otpFocus,
                          enabled: !state.isBusy,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          defaultPinTheme: defaultPinTheme,
                          focusedPinTheme: focusedPinTheme,
                          submittedPinTheme: submittedPinTheme,
                          errorPinTheme: errorPinTheme,
                          pinputAutovalidateMode:
                              PinputAutovalidateMode.onSubmit,
                          validator: (value) => Validator.isOtp(
                            value,
                            length: AppConstants.otpLength,
                          ),
                          errorTextStyle: ResTextStyles.caption.copyWith(
                            fontSize: 11.5.sp,
                            color: ResColors.statusReportedText,
                          ),
                          onCompleted: (_) => _onVerifyPressed(),
                        ),
                        SizedBox(height: 14.h),
                        Center(
                          child: state.secondsRemaining > 0
                              ? Text(
                                  'Resend OTP in ${state.secondsRemaining}s',
                                  style: ResTextStyles.caption.copyWith(
                                    fontSize: 12.5.sp,
                                    color: ResColors.slate,
                                  ),
                                )
                              : CommonButton(
                                  label: 'Resend OTP',
                                  variant: CommonButtonVariant.link,
                                  fullWidth: false,
                                  minHeight: 32,
                                  isLoading:
                                      state.status ==
                                      OtpVerificationStatus.resending,
                                  onPressed: state.isBusy
                                      ? null
                                      : _onResendPressed,
                                ),
                        ),
                        if (state.status == OtpVerificationStatus.resent) ...[
                          SizedBox(height: 8.h),
                          Text(
                            'A new verification code has been sent to ${widget.email}.',
                            style: ResTextStyles.caption.copyWith(
                              fontSize: 12.sp,
                              color: ResColors.statusResolvedText,
                            ),
                          ),
                        ],
                        if (state.status == OtpVerificationStatus.failure &&
                            state.errorMessage != null) ...[
                          SizedBox(height: 8.h),
                          Text(
                            state.errorMessage!,
                            style: ResTextStyles.caption.copyWith(
                              fontSize: 12.sp,
                              color: ResColors.statusReportedText,
                            ),
                          ),
                        ],
                        SizedBox(height: 20.h),
                        CommonButton(
                          label: 'Verify OTP',
                          isLoading:
                              state.status == OtpVerificationStatus.verifying,
                          onPressed: state.isBusy ? null : _onVerifyPressed,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
