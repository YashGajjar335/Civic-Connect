import 'package:bloc_test/bloc_test.dart';
import 'package:civic_connect/screens/non_auth/login/bloc/login_cubit.dart';
import 'package:civic_connect/screens/non_auth/login/bloc/login_state.dart';
import 'package:civic_connect/screens/non_auth/login/repo/login_repo.dart';
import 'package:civic_connect/utils/api/api_base_helper.dart';
import 'package:civic_connect/utils/api/api_exceptions.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeLoginRepo extends LoginRepo {
  bool shouldFail = false;

  _FakeLoginRepo() : super(ApiBaseHelper());

  @override
  Future<LoginSession> login({
    required String email,
    required String password,
  }) async {
    if (shouldFail) {
      throw const UnauthorizedException(
        message: 'Email or password does not match.',
      );
    }
    return LoginSession(email: email, name: 'Resident', token: 'tok');
  }

  @override
  Future<void> requestPasswordResetOtp({required String email}) async {
    if (shouldFail) {
      throw const ValidationException(message: 'Email not found.');
    }
  }
}

void main() {
  group('LoginCubit', () {
    late _FakeLoginRepo repo;

    setUp(() {
      repo = _FakeLoginRepo();
    });

    blocTest<LoginCubit, LoginState>(
      'emits [LoginLoading, LoginSuccess] when signIn succeeds',
      build: () => LoginCubit(repo),
      act: (cubit) =>
          cubit.signIn(email: 'user@example.com', password: 'password123'),
      expect: () => [
        const LoginLoading(),
        const LoginSuccess(
          LoginSession(
            email: 'user@example.com',
            name: 'Resident',
            token: 'tok',
          ),
        ),
      ],
    );

    blocTest<LoginCubit, LoginState>(
      'emits [LoginLoading, LoginFailure] when signIn throws ApiException',
      build: () {
        repo.shouldFail = true;
        return LoginCubit(repo);
      },
      act: (cubit) =>
          cubit.signIn(email: 'user@example.com', password: 'wrong'),
      expect: () => [
        const LoginLoading(),
        const LoginFailure('Email or password does not match.'),
      ],
    );

    blocTest<LoginCubit, LoginState>(
      'emits [ForgotPasswordLoading, ForgotPasswordOtpSent] when requestPasswordReset succeeds',
      build: () => LoginCubit(repo),
      act: (cubit) => cubit.requestPasswordReset(email: ' User@Example.com '),
      expect: () => [
        const ForgotPasswordLoading(),
        const ForgotPasswordOtpSent('user@example.com'),
      ],
    );

    blocTest<LoginCubit, LoginState>(
      'emits [ForgotPasswordLoading, ForgotPasswordFailure] when requestPasswordReset fails',
      build: () {
        repo.shouldFail = true;
        return LoginCubit(repo);
      },
      act: (cubit) => cubit.requestPasswordReset(email: 'user@example.com'),
      expect: () => [
        const ForgotPasswordLoading(),
        const ForgotPasswordFailure('Email not found.'),
      ],
    );
  });
}
