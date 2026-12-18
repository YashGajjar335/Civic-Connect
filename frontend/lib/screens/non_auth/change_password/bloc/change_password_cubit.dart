import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:civic_connect/screens/non_auth/change_password/bloc/change_password_state.dart';
import 'package:civic_connect/screens/non_auth/change_password/repo/change_password_repo.dart';
import 'package:civic_connect/services/app_telemetry.dart';
import 'package:civic_connect/utils/api/api_exceptions.dart';

/// State manager ([Cubit]) for [ChangePasswordSheet].
class ChangePasswordCubit extends Cubit<ChangePasswordState> {
  final ChangePasswordRepo _repo;

  /// Creates a [ChangePasswordCubit] backed by [_repo].
  ChangePasswordCubit(this._repo) : super(const ChangePasswordInitial());

  /// Submits the new password to [ChangePasswordRepo.resetPassword].
  Future<void> submit({
    required String email,
    required String otp,
    required String newPassword,
  }) async {
    emit(const ChangePasswordLoading());
    try {
      await _repo.resetPassword(
        email: email,
        otp: otp,
        newPassword: newPassword,
      );
      if (!isClosed) {
        emit(const ChangePasswordSuccess());
      }
    } on ApiException catch (e, stackTrace) {
      unawaited(
        AppTelemetry.recordError(
          e,
          stackTrace,
          reason:
              'Change password API exception (${e.statusCode ?? 'unknown'})',
        ),
      );
      if (!isClosed) {
        emit(ChangePasswordFailure(e.message));
      }
    } catch (error, stackTrace) {
      unawaited(
        AppTelemetry.recordError(
          error,
          stackTrace,
          reason: 'Unexpected change-password error',
        ),
      );
      if (!isClosed) {
        emit(
          const ChangePasswordFailure(
            'Unable to update password right now. Please try again.',
          ),
        );
      }
    }
  }
}
