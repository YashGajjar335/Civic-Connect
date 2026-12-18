import 'package:civic_connect/screens/non_auth/register/bloc/register_state.dart';
import 'package:civic_connect/screens/non_auth/register/repo/register_repo.dart';
import 'package:civic_connect/utils/api/api_exceptions.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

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
  }) async {
    emit(const RegisterLoading());
    try {
      final session = await _repo.register(
        fullName: fullName,
        email: email,
        password: password,
      );
      if (!isClosed) {
        emit(RegisterSuccess(session));
      }
    } on ApiException catch (e) {
      if (!isClosed) {
        emit(RegisterFailure(e.message));
      }
    } catch (_) {
      if (!isClosed) {
        emit(
          const RegisterFailure(
            'Unable to create account right now. Please try again.',
          ),
        );
      }
    }
  }

  /// Enters the app in local demo mode via [RegisterRepo.loginDemo].
  Future<void> continueAsDemo() async {
    emit(const RegisterLoading());
    try {
      final session = await _repo.loginDemo();
      if (!isClosed) {
        emit(RegisterSuccess(session));
      }
    } catch (_) {
      if (!isClosed) {
        emit(
          const RegisterFailure('Unable to start demo mode. Please try again.'),
        );
      }
    }
  }
}
