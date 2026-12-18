import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:civic_connect/screens/non_auth/login/bloc/login_state.dart';
import 'package:civic_connect/screens/non_auth/login/repo/login_repo.dart';
import 'package:civic_connect/services/app_telemetry.dart';
import 'package:civic_connect/utils/api/api_exceptions.dart';

/// Screen-level [Cubit] managing [LoginScreen] authentication state.
class LoginCubit extends Cubit<LoginState> {
  final LoginRepo _repo;

  /// Creates a [LoginCubit] using [_repo].
  LoginCubit(this._repo) : super(const LoginInitial());

  /// Submits user credentials to [LoginRepo.login].
  Future<void> signIn({required String email, required String password}) async {
    emit(const LoginLoading());
    try {
      final session = await _repo.login(email: email, password: password);
      if (!isClosed) {
        emit(LoginSuccess(session));
      }
    } on ApiException catch (e, stackTrace) {
      unawaited(
        AppTelemetry.recordError(
          e,
          stackTrace,
          reason: 'Login API exception (${e.statusCode ?? 'unknown'})',
        ),
      );
      if (!isClosed) {
        emit(LoginFailure(e.message));
      }
    } catch (error, stackTrace) {
      unawaited(
        AppTelemetry.recordError(
          error,
          stackTrace,
          reason: 'Unexpected sign-in error',
        ),
      );
      if (!isClosed) {
        emit(
          const LoginFailure('Unable to sign in right now. Please try again.'),
        );
      }
    }
  }
}
