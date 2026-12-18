import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:civic_connect/screens/non_auth/login/repo/login_repo.dart';
import 'package:civic_connect/screens/non_auth/otp_verification/bloc/otp_verification_state.dart';
import 'package:civic_connect/screens/non_auth/otp_verification/repo/otp_verification_repo.dart';
import 'package:civic_connect/services/app_telemetry.dart';
import 'package:civic_connect/services/otp_timer_store.dart';
import 'package:civic_connect/utils/api/api_exceptions.dart';
import 'package:civic_connect/utils/constant.dart';

/// Clock callback signature allowing deterministic timestamp testing.
typedef ClockNow = DateTime Function();

/// Screen/sheet-level [Cubit] managing persistent OTP countdown and verification.
class OtpVerificationCubit extends Cubit<OtpVerificationState> {
  final OtpVerificationRepo _repo;
  final OtpTimerStore _timerStore;
  final ClockNow _clock;

  /// Target email address for OTP verification.
  final String email;

  /// Flow purpose (`signUp` or `forgotPassword`).
  final OtpPurpose purpose;

  /// Optional pending session carried over from Sign Up.
  final LoginSession? pendingSession;

  DateTime? _expiresAt;
  Timer? _countdownTimer;

  /// Creates an [OtpVerificationCubit] and restores or starts the 30s timer.
  OtpVerificationCubit(
    this._repo, {
    required this.email,
    required this.purpose,
    this.pendingSession,
    OtpTimerStore? timerStore,
    ClockNow? clock,
    bool autoStartTimer = true,
  }) : _timerStore = timerStore ?? OtpTimerStore(),
       _clock = clock ?? DateTime.now,
       super(const OtpVerificationState()) {
    if (autoStartTimer) {
      unawaited(restoreOrStartCountdown());
    }
  }

  /// Restores a persisted expiry timestamp if present, or starts a fresh 30s
  /// countdown when none exists yet.
  Future<void> restoreOrStartCountdown() async {
    final stored = await _timerStore.getExpiry(email: email, purpose: purpose);
    if (isClosed) return;

    if (stored != null) {
      _expiresAt = stored;
      syncRemainingTime();
      return;
    }

    await startFreshCountdown();
  }

  /// Starts a new 30-second countdown from the current clock and persists it.
  Future<void> startFreshCountdown() async {
    final expiresAt = _clock().toUtc().add(
      const Duration(seconds: AppConstants.otpResendSeconds),
    );
    _expiresAt = expiresAt;
    await _timerStore.saveExpiry(
      email: email,
      purpose: purpose,
      expiresAt: expiresAt,
    );
    if (isClosed) return;

    syncRemainingTime();
  }

  /// Recalculates remaining seconds from the stored [_expiresAt] timestamp.
  ///
  /// Safe to invoke whenever the app resumes from background or lifecycle state
  /// changes; never pauses or resets the timer.
  void syncRemainingTime() {
    if (isClosed) return;
    final expiresAt = _expiresAt;
    if (expiresAt == null) return;

    final remaining = _calculateRemainingSeconds(expiresAt, _clock().toUtc());
    if (remaining <= 0) {
      _countdownTimer?.cancel();
      _countdownTimer = null;
      if (state.secondsRemaining != 0) {
        emit(state.copyWith(secondsRemaining: 0));
      }
      return;
    }

    if (state.secondsRemaining != remaining) {
      emit(state.copyWith(secondsRemaining: remaining));
    }

    _ensureTickerRunning();
  }

  void _ensureTickerRunning() {
    if (_countdownTimer?.isActive ?? false) return;
    _countdownTimer = Timer.periodic(const Duration(milliseconds: 500), (
      timer,
    ) {
      if (isClosed) {
        timer.cancel();
        return;
      }
      syncRemainingTime();
    });
  }

  int _calculateRemainingSeconds(DateTime expiresAt, DateTime now) {
    final diffMillis = expiresAt.toUtc().difference(now.toUtc()).inMilliseconds;
    if (diffMillis <= 0) return 0;
    final seconds = (diffMillis / 1000).ceil();
    return seconds.clamp(0, AppConstants.otpResendSeconds);
  }

  /// Verifies [otp] via [OtpVerificationRepo.verifyOtp].
  Future<void> verifyOtp(String otp) async {
    if (state.isBusy || state.status == OtpVerificationStatus.verified) return;
    final normalizedOtp = otp.trim();
    emit(
      state.copyWith(status: OtpVerificationStatus.verifying, clearError: true),
    );
    try {
      final session = await _repo.verifyOtp(
        email: email,
        otp: normalizedOtp,
        purpose: purpose,
        pendingSession: pendingSession,
      );
      unawaited(_timerStore.clearExpiry(email: email, purpose: purpose));
      if (!isClosed) {
        emit(
          state.copyWith(
            status: OtpVerificationStatus.verified,
            session: session,
            verifiedOtp: normalizedOtp,
            clearError: true,
          ),
        );
      }
    } on ApiException catch (e, stackTrace) {
      unawaited(
        AppTelemetry.recordError(
          e,
          stackTrace,
          reason:
              'OTP verification API exception (${e.statusCode ?? 'unknown'})',
        ),
      );
      if (!isClosed) {
        emit(
          state.copyWith(
            status: OtpVerificationStatus.failure,
            errorMessage: e.message,
          ),
        );
      }
    } catch (error, stackTrace) {
      unawaited(
        AppTelemetry.recordError(
          error,
          stackTrace,
          reason: 'Unexpected OTP verification error',
        ),
      );
      if (!isClosed) {
        emit(
          state.copyWith(
            status: OtpVerificationStatus.failure,
            errorMessage: 'Unable to verify OTP right now. Please try again.',
          ),
        );
      }
    }
  }

  /// Resends the OTP and restarts the 30-second countdown timer.
  Future<void> resendOtp() async {
    if (!state.canResend) return;
    emit(
      state.copyWith(status: OtpVerificationStatus.resending, clearError: true),
    );
    try {
      await _repo.resendOtp(email: email, purpose: purpose);
      if (!isClosed) {
        emit(
          state.copyWith(
            status: OtpVerificationStatus.resent,
            clearError: true,
          ),
        );
        await startFreshCountdown();
      }
    } on ApiException catch (e, stackTrace) {
      unawaited(
        AppTelemetry.recordError(
          e,
          stackTrace,
          reason: 'Resend OTP API exception (${e.statusCode ?? 'unknown'})',
        ),
      );
      if (!isClosed) {
        emit(
          state.copyWith(
            status: OtpVerificationStatus.failure,
            errorMessage: e.message,
          ),
        );
      }
    } catch (error, stackTrace) {
      unawaited(
        AppTelemetry.recordError(
          error,
          stackTrace,
          reason: 'Unexpected resend OTP error',
        ),
      );
      if (!isClosed) {
        emit(
          state.copyWith(
            status: OtpVerificationStatus.failure,
            errorMessage: 'Unable to resend OTP right now. Please try again.',
          ),
        );
      }
    }
  }

  @override
  Future<void> close() {
    _countdownTimer?.cancel();
    return super.close();
  }
}
