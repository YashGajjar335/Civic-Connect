import 'dart:io';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:civic_connect/screens/auth/report/models/report_models.dart';
import 'package:civic_connect/screens/auth/report/repo/report_repo.dart';
import 'package:civic_connect/utils/api/api_base_helper.dart';
import 'package:civic_connect/utils/api/api_exceptions.dart';

void main() {
  const sampleLocation = ReportLocationSelection(
    latitude: 21.1986,
    longitude: 72.7906,
    label: 'Adajan, Surat',
  );
  const samplePhoto = CapturedIssuePhoto(
    path: '/tmp/pothole.jpg',
    name: 'pothole.jpg',
  );

  group('ReportRepo', () {
    test(
      'submits prototype report locally when mock mode is enabled',
      () async {
        final repo = ReportRepo(ApiBaseHelper(), useMockData: true);

        final result = await repo.submitIssue(
          category: ReportIssueCategory.pothole,
          title: 'Deep road depression',
          description: 'Hazard near school lane',
          location: sampleLocation,
          photo: samplePhoto,
        );

        expect(result.code, startsWith('CC-'));
        expect(result.category, ReportIssueCategory.pothole);
        expect(result.photo, samplePhoto);
      },
    );

    test('posts JSON report to API and maps validation error', () async {
      final dir = await Directory.systemTemp.createTemp();
      addTearDown(() => dir.delete(recursive: true));
      final file = await File('${dir.path}/image.jpg').writeAsBytes([1, 2, 3]);
      final samplePhoto = CapturedIssuePhoto(
        path: file.path,
        name: 'image.jpg',
      );
      final client = MockClient((request) async {
        if (request.url.path.endsWith('/uploads')) {
          expect(
            request.headers['content-type'],
            contains('multipart/form-data'),
          );
          return http.Response(
            '{"data":{"imageUrl":"/uploads/test.jpg"}}',
            201,
          );
        }
        expect(request.url.path, contains('/issues'));
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['imageUrl'], '/uploads/test.jpg');
        expect(body['category'], 'waterLeakage');
        return http.Response(jsonEncode({'code': 'CC-5501'}), 201);
      });

      final repo = ReportRepo(
        ApiBaseHelper(baseUrl: 'https://api.example.com/v1', client: client),
        useMockData: false,
      );

      final created = await repo.submitIssue(
        category: ReportIssueCategory.waterLeakage,
        title: 'Broken water pipe',
        description: 'Continuous flow on sidewalk',
        location: sampleLocation,
        photo: samplePhoto,
      );
      expect(created.code, 'CC-5501');

      final failingRepo = ReportRepo(
        ApiBaseHelper(
          baseUrl: 'https://api.example.com/v1',
          client: MockClient(
            (_) async =>
                http.Response('{"message":"Invalid report payload"}', 422),
          ),
        ),
        useMockData: false,
      );
      expect(
        () => failingRepo.submitIssue(
          category: ReportIssueCategory.other,
          title: 'Test',
          description: 'Desc',
          location: sampleLocation,
          photo: samplePhoto,
        ),
        throwsA(isA<ValidationException>()),
      );
    });
  });
}
