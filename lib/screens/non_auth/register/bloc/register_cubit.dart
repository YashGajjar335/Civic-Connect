import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:civic_connect/screens/non_auth/register/bloc/register_state.dart';
import 'package:civic_connect/screens/non_auth/register/repo/register_repo.dart';
import 'package:civic_connect/services/app_telemetry.dart';
import 'package:civic_connect/utils/api/api_exceptions.dart';

/// Screen-level [Cubit] managing [RegisterScreen] state.
class RegisterCubit extends Cubit<RegisterState> {
  final RegisterRepo _repo;

  /// Creates a [RegisterCubit] backed by [_repo].
  RegisterCubit(this._repo) : super(const RegisterInitial());

  /// Submits registration details to [RegisterRepo.register].
  Future<void> submit({
    required String fullName,
    required String email,
    required String password,
    required String aadhaarNumber,
  }) async {
    emit(const RegisterLoading());
    try {
      final session = await _repo.register(
        fullName: fullName,
        email: email,
        password: password,
        aadhaarNumber: aadhaarNumber,
      );
      if (!isClosed) {
        emit(RegisterSuccess(session));
      }
    } on ApiException catch (e, stackTrace) {
      unawaited(
        AppTelemetry.recordError(
          e,
          stackTrace,
          reason: 'Register API exception (${e.statusCode ?? 'unknown'})',
        ),
      );
      if (!isClosed) {
        emit(RegisterFailure(e.message));
      }
    } catch (error, stackTrace) {
      unawaited(
        AppTelemetry.recordError(
          error,
          stackTrace,
          reason: 'Unexpected sign-up error',
        ),
      );
      if (!isClosed) {
        emit(
          const RegisterFailure(
            'Unable to create account right now. Please try again.',
          ),
        );
      }
    }
  }
}
