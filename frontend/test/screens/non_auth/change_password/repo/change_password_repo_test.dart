import 'dart:convert';
import 'package:civic_connect/screens/non_auth/change_password/repo/change_password_repo.dart';
import 'package:civic_connect/utils/api/api_base_helper.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test(
    'password change uses the active session and current password',
    () async {
      final api = ApiBaseHelper(
        tokenProvider: () => 'session',
        client: MockClient((request) async {
          expect(request.headers['Authorization'], 'Bearer session');
          expect(jsonDecode(request.body), {
            'currentPassword': 'Old@1234',
            'newPassword': 'Next@1234',
          });
          return http.Response('{}', 200);
        }),
      );
      await ChangePasswordRepo(
        api,
      ).changePassword(currentPassword: 'Old@1234', newPassword: 'Next@1234');
    },
  );
}
