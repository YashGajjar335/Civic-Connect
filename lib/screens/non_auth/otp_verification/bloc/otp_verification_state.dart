import 'package:equatable/equatable.dart';

import 'package:civic_connect/screens/non_auth/login/repo/login_repo.dart';
import 'package:civic_connect/utils/constant.dart';

/// Lifecycle status for [OtpVerificationCubit].
enum OtpVerificationStatus {
  /// Idle / countdown running.
  initial,

  /// Submitting OTP verification request.
  verifying,

  /// Resending OTP request.
  resending,

  /// OTP verified successfully.
  verified,

  /// OTP resend succeeded.
  resent,

  /// Verification or resend failed.
  failure,
}

/// Immutable state emitted by [OtpVerificationCubit].
final class OtpVerificationState extends Equatable {
  /// Current status of the OTP flow.
  final OtpVerificationStatus status;

  /// Remaining seconds before Resend OTP becomes available.
  final int secondsRemaining;

  /// Authenticated session returned for sign-up OTP verification.
  final LoginSession? session;

  /// Verified OTP code retained for downstream password reset.
  final String? verifiedOtp;

  /// User-facing error message when [status] is [OtpVerificationStatus.failure].
  final String? errorMessage;

  /// Creates an [OtpVerificationState].
  const OtpVerificationState({
    this.status = OtpVerificationStatus.initial,
    this.secondsRemaining = AppConstants.otpResendSeconds,
    this.session,
    this.verifiedOtp,
    this.errorMessage,
  });

  /// Whether a verification or resend network call is currently active.
  bool get isBusy =>
      status == OtpVerificationStatus.verifying ||
      status == OtpVerificationStatus.resending;

  /// Whether the user can tap Resend OTP.
  bool get canResend => secondsRemaining == 0 && !isBusy;

  /// Returns a copy with updated fields.
  OtpVerificationState copyWith({
    OtpVerificationStatus? status,
    int? secondsRemaining,
    LoginSession? session,
    String? verifiedOtp,
    String? errorMessage,
    bool clearError = false,
  }) {
    return OtpVerificationState(
      status: status ?? this.status,
      secondsRemaining: secondsRemaining ?? this.secondsRemaining,
      session: session ?? this.session,
      verifiedOtp: verifiedOtp ?? this.verifiedOtp,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
    status,
    secondsRemaining,
    session,
    verifiedOtp,
    errorMessage,
  ];
}
