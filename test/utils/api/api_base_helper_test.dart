import 'dart:convert';
import 'dart:io';

import 'package:civic_connect/utils/api/api_base_helper.dart';
import 'package:civic_connect/utils/api/api_exceptions.dart';
import 'package:civic_connect/utils/api/api_response.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('ApiException.fromStatusCode', () {
    test('maps all required HTTP status codes to typed exceptions', () {
      expect(ApiException.fromStatusCode(400), isA<BadRequestException>());
      expect(ApiException.fromStatusCode(401), isA<UnauthorizedException>());
      expect(ApiException.fromStatusCode(402), isA<PaymentRequiredException>());
      expect(ApiException.fromStatusCode(403), isA<ForbiddenException>());
      expect(ApiException.fromStatusCode(404), isA<NotFoundException>());
      expect(ApiException.fromStatusCode(422), isA<ValidationException>());
      expect(ApiException.fromStatusCode(429), isA<TooManyRequestsException>());
      expect(ApiException.fromStatusCode(500), isA<InternalServerException>());
      expect(ApiException.fromStatusCode(502), isA<BadGatewayException>());
      expect(
        ApiException.fromStatusCode(503),
        isA<ServiceUnavailableException>(),
      );
      expect(ApiException.fromStatusCode(504), isA<GatewayTimeoutException>());
      expect(ApiException.fromStatusCode(418), isA<UnknownApiException>());
    });
  });

  group('ApiResponse', () {
    test('reports success for 2xx status codes and maps data', () {
      const response = ApiResponse<Map<String, dynamic>>(
        statusCode: 201,
        data: {'id': 7},
      );
      expect(response.isSuccess, isTrue);
      final mapped = response.mapData((data) => data?['id'] as int);
      expect(mapped.data, 7);
    });
  });

  group('ApiBaseHelper', () {
    late HttpServer server;
    late ApiBaseHelper helper;
    var unauthorizedCalled = false;

    setUp(() async {
      unauthorizedCalled = false;
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      helper = ApiBaseHelper(
        baseUrl: 'http://${server.address.address}:${server.port}',
        tokenProvider: () => 'test-token',
        onUnauthorized: () => unauthorizedCalled = true,
      );

      server.listen((HttpRequest request) async {
        final path = request.uri.path;
        if (path == '/echo') {
          final body = await utf8.decoder.bind(request).join();
          request.response
            ..statusCode = HttpStatus.ok
            ..headers.contentType = ContentType.json
            ..write(
              jsonEncode({
                'method': request.method,
                'auth': request.headers.value(HttpHeaders.authorizationHeader),
                'query': request.uri.queryParameters,
                'body': body.isEmpty ? null : jsonDecode(body),
              }),
            );
        } else if (path.startsWith('/status/')) {
          final code = int.parse(path.split('/').last);
          request.response
            ..statusCode = code
            ..headers.contentType = ContentType.json
            ..write(jsonEncode({'message': 'Status $code error'}));
        } else {
          request.response.statusCode = HttpStatus.notFound;
        }
        await request.response.close();
      });
    });

    tearDown(() async {
      await server.close(force: true);
    });

    test(
      'executes GET, POST, PUT, PATCH, and DELETE with auth and query params',
      () async {
        final getRes = await helper.get('/echo', queryParameters: {'page': 2});
        expect(getRes.isSuccess, isTrue);
        expect(getRes.data['method'], 'GET');
        expect(getRes.data['auth'], 'Bearer test-token');
        expect(getRes.data['query'], {'page': '2'});

        final postRes = await helper.post('/echo', body: {'name': 'AGY'});
        expect(postRes.data['method'], 'POST');
        expect(postRes.data['body'], {'name': 'AGY'});

        final putRes = await helper.put('/echo', body: {'id': 1});
        expect(putRes.data['method'], 'PUT');

        final patchRes = await helper.patch('/echo', body: {'active': true});
        expect(patchRes.data['method'], 'PATCH');

        final deleteRes = await helper.delete('/echo', requiresAuth: false);
        expect(deleteRes.data['method'], 'DELETE');
        expect(deleteRes.data['auth'], isNull);
      },
    );

    test(
      'throws typed ApiException and triggers onUnauthorized on 401',
      () async {
        await expectLater(
          helper.get('/status/401'),
          throwsA(isA<UnauthorizedException>()),
        );
        expect(unauthorizedCalled, isTrue);

        await expectLater(
          helper.get('/status/422'),
          throwsA(isA<ValidationException>()),
        );
        await expectLater(
          helper.get('/status/503'),
          throwsA(isA<ServiceUnavailableException>()),
        );
      },
    );

    test(
      'maps ClientException and TimeoutException via injected http.Client',
      () async {
        final networkHelper = ApiBaseHelper(
          baseUrl: 'https://api.example.com',
          client: MockClient((_) async {
            throw http.ClientException('Connection reset');
          }),
        );
        await expectLater(
          networkHelper.get('/test'),
          throwsA(isA<NetworkException>()),
        );

        final timeoutHelper = ApiBaseHelper(
          baseUrl: 'https://api.example.com',
          timeout: const Duration(milliseconds: 20),
          client: MockClient((_) async {
            await Future<void>.delayed(const Duration(milliseconds: 100));
            return http.Response('{}', 200);
          }),
        );
        await expectLater(
          timeoutHelper.get('/test'),
          throwsA(isA<RequestTimeoutException>()),
        );
      },
    );
  });
}
