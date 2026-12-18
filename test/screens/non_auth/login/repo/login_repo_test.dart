import 'dart:convert';

import 'package:civic_connect/screens/non_auth/login/repo/login_repo.dart';
import 'package:civic_connect/utils/api/api_base_helper.dart';
import 'package:civic_connect/utils/api/api_exceptions.dart';
import 'package:civic_connect/utils/constant.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('LoginRepo', () {
    test('parses LoginSession on 200 response', () async {
      final helper = ApiBaseHelper(
        baseUrl: 'https://api.example.com/v1',
        client: MockClient((request) async {
          expect(request.url.path, '/v1/auth/login');
          expect(request.method, 'POST');
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['email'], 'resident@example.com');
          return http.Response(
            jsonEncode({
              'token': 'jwt-123',
              'user': {'email': 'resident@example.com', 'name': 'Asha Patel'},
            }),
            200,
          );
        }),
      );

      final repo = LoginRepo(helper);
      final session = await repo.login(
        email: ' Resident@Example.com ',
        password: 'secret123',
      );

      expect(session.email, 'resident@example.com');
      expect(session.name, 'Asha Patel');
      expect(session.token, 'jwt-123');
      expect(session.isDemo, isFalse);
    });

    test('propagates UnauthorizedException on 401 response', () async {
      final helper = ApiBaseHelper(
        baseUrl: 'https://api.example.com/v1',
        client: MockClient((_) async {
          return http.Response(
            jsonEncode({'message': 'Email or password does not match.'}),
            401,
          );
        }),
      );

      final repo = LoginRepo(helper);
      await expectLater(
        repo.login(email: 'resident@example.com', password: 'wrong'),
        throwsA(isA<UnauthorizedException>()),
      );
    });

    test(
      'throws FormatApiException when response payload is not a JSON map',
      () async {
        final helper = ApiBaseHelper(
          baseUrl: 'https://api.example.com/v1',
          client: MockClient((_) async => http.Response('["unexpected"]', 200)),
        );

        final repo = LoginRepo(helper);
        await expectLater(
          repo.login(email: 'resident@example.com', password: 'secret'),
          throwsA(isA<FormatApiException>()),
        );
      },
    );

    test('loginDemo returns demo session', () async {
      final repo = LoginRepo(ApiBaseHelper());
      final session = await repo.loginDemo();
      expect(session.isDemo, isTrue);
      expect(session.email, AppConstants.demoEmail);
    });
  });
}
