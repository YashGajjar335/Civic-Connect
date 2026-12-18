import 'dart:convert';

import 'package:civic_connect/screens/non_auth/register/repo/register_repo.dart';
import 'package:civic_connect/utils/api/api_base_helper.dart';
import 'package:civic_connect/utils/api/api_exceptions.dart';
import 'package:civic_connect/utils/constant.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('RegisterRepo', () {
    test('parses LoginSession on 201/200 register response', () async {
      final helper = ApiBaseHelper(
        baseUrl: 'https://api.example.com/v1',
        client: MockClient((request) async {
          expect(request.url.path, '/v1/auth/register');
          expect(request.method, 'POST');
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['name'], 'Asha Patel');
          expect(body['email'], 'asha@example.com');
          expect(body.containsKey('aadhaar'), isFalse);
          return http.Response(
            jsonEncode({
              'token': 'reg-tok',
              'user': {'email': 'asha@example.com', 'name': 'Asha Patel'},
            }),
            201,
          );
        }),
      );

      final repo = RegisterRepo(helper);
      final session = await repo.register(
        fullName: ' Asha Patel ',
        email: ' Asha@Example.com ',
        password: 'secret123',
      );

      expect(session.email, 'asha@example.com');
      expect(session.name, 'Asha Patel');
      expect(session.token, 'reg-tok');
      expect(session.isDemo, isFalse);
    });

    test('propagates ValidationException on 422 response', () async {
      final helper = ApiBaseHelper(
        baseUrl: 'https://api.example.com/v1',
        client: MockClient((_) async {
          return http.Response(
            jsonEncode({'message': 'Email already registered.'}),
            422,
          );
        }),
      );

      final repo = RegisterRepo(helper);
      await expectLater(
        repo.register(
          fullName: 'Asha Patel',
          email: 'asha@example.com',
          password: 'secret123',
        ),
        throwsA(isA<ValidationException>()),
      );
    });

    test('loginDemo returns demo session', () async {
      final repo = RegisterRepo(ApiBaseHelper());
      final session = await repo.loginDemo();
      expect(session.isDemo, isTrue);
      expect(session.email, AppConstants.demoEmail);
    });
  });
}
