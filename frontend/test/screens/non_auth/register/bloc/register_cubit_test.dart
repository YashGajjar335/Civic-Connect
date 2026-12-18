import 'package:bloc_test/bloc_test.dart';
import 'package:civic_connect/screens/non_auth/login/repo/login_repo.dart';
import 'package:civic_connect/screens/non_auth/register/bloc/register_cubit.dart';
import 'package:civic_connect/screens/non_auth/register/bloc/register_state.dart';
import 'package:civic_connect/screens/non_auth/register/repo/register_repo.dart';
import 'package:civic_connect/utils/api/api_base_helper.dart';
import 'package:civic_connect/utils/api/api_exceptions.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeRegisterRepo extends RegisterRepo {
  bool shouldFail = false;

  _FakeRegisterRepo() : super(ApiBaseHelper());

  @override
  Future<LoginSession> register({
    required String fullName,
    required String email,
    required String password,
    required String aadhaarNumber,
  }) async {
    if (shouldFail) {
      throw const ValidationException(
        message: 'Email already registered. Try signing in.',
      );
    }
    return LoginSession(email: email, name: fullName, token: 'tok');
  }
}

void main() {
  group('RegisterCubit', () {
    late _FakeRegisterRepo repo;

    setUp(() {
      repo = _FakeRegisterRepo();
    });

    blocTest<RegisterCubit, RegisterState>(
      'emits [RegisterLoading, RegisterSuccess] when submit succeeds',
      build: () => RegisterCubit(repo),
      act: (cubit) => cubit.submit(
        fullName: 'Asha Patel',
        email: 'asha@example.com',
        password: 'Password@1',
        aadhaarNumber: '234567890123',
      ),
      expect: () => [
        const RegisterLoading(),
        const RegisterSuccess(
          LoginSession(
            email: 'asha@example.com',
            name: 'Asha Patel',
            token: 'tok',
          ),
        ),
      ],
    );

    blocTest<RegisterCubit, RegisterState>(
      'emits [RegisterLoading, RegisterFailure] when submit throws ApiException',
      build: () {
        repo.shouldFail = true;
        return RegisterCubit(repo);
      },
      act: (cubit) => cubit.submit(
        fullName: 'Asha Patel',
        email: 'asha@example.com',
        password: 'Password@1',
        aadhaarNumber: '234567890123',
      ),
      expect: () => [
        const RegisterLoading(),
        const RegisterFailure('Email already registered. Try signing in.'),
      ],
    );
  });
}
