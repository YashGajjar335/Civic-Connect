import 'package:bloc_test/bloc_test.dart';
import 'package:civic_connect/screens/non_auth/change_password/bloc/change_password_cubit.dart';
import 'package:civic_connect/screens/non_auth/change_password/bloc/change_password_state.dart';
import 'package:civic_connect/screens/non_auth/change_password/repo/change_password_repo.dart';
import 'package:civic_connect/utils/api/api_base_helper.dart';
import 'package:civic_connect/utils/api/api_exceptions.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeChangePasswordRepo extends ChangePasswordRepo {
  bool shouldFail = false;

  _FakeChangePasswordRepo() : super(ApiBaseHelper(), useMockAuth: true);

  @override
  Future<void> resetPassword({
    required String email,
    required String otp,
    required String newPassword,
  }) async {
    if (shouldFail) {
      throw const ValidationException(message: 'Expired reset session.');
    }
  }
}

void main() {
  group('ChangePasswordCubit', () {
    late _FakeChangePasswordRepo repo;

    setUp(() {
      repo = _FakeChangePasswordRepo();
    });

    blocTest<ChangePasswordCubit, ChangePasswordState>(
      'emits [ChangePasswordLoading, ChangePasswordSuccess] when submit succeeds',
      build: () => ChangePasswordCubit(repo),
      act: (cubit) => cubit.submit(
        email: 'asha@example.com',
        otp: '123456',
        newPassword: 'NewPassword@1',
      ),
      expect: () => [
        const ChangePasswordLoading(),
        const ChangePasswordSuccess(),
      ],
    );

    blocTest<ChangePasswordCubit, ChangePasswordState>(
      'emits [ChangePasswordLoading, ChangePasswordFailure] when submit fails',
      build: () {
        repo.shouldFail = true;
        return ChangePasswordCubit(repo);
      },
      act: (cubit) => cubit.submit(
        email: 'asha@example.com',
        otp: '123456',
        newPassword: 'NewPassword@1',
      ),
      expect: () => [
        const ChangePasswordLoading(),
        const ChangePasswordFailure('Expired reset session.'),
      ],
    );
  });
}
