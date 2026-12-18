import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:civic_connect/utils/api/api_exceptions.dart';
import 'package:civic_connect/screens/non_auth/login/repo/login_repo.dart';
import 'package:civic_connect/screens/non_auth/login/bloc/login_state.dart';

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
    } on ApiException catch (e) {
      if (!isClosed) {
        emit(LoginFailure(e.message));
      }
    } catch (_) {
      if (!isClosed) {
        emit(
          const LoginFailure('Unable to sign in right now. Please try again.'),
        );
      }
    }
  }

  /// Enters the app in local demo mode via [LoginRepo.loginDemo].
  Future<void> continueAsDemo() async {
    emit(const LoginLoading());
    try {
      final session = await _repo.loginDemo();
      if (!isClosed) {
        emit(LoginSuccess(session));
      }
    } catch (_) {
      if (!isClosed) {
        emit(
          const LoginFailure('Unable to start demo mode. Please try again.'),
        );
      }
    }
  }
}
