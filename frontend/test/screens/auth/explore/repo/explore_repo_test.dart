import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:civic_connect/screens/auth/explore/models/explore_models.dart';
import 'package:civic_connect/screens/auth/explore/repo/explore_repo.dart';
import 'package:civic_connect/utils/api/api_base_helper.dart';
import 'package:civic_connect/utils/api/api_exceptions.dart';

void main() {
  group('ExploreRepo', () {
    test(
      'returns empty list when API has no reported issues and toggles follow/support via API',
      () async {
        final emptyRepo = ExploreRepo(
          ApiBaseHelper(
            baseUrl: 'https://api.example.com/v1',
            client: MockClient(
              (_) async => http.Response(jsonEncode({'issues': []}), 200),
            ),
          ),
          enableOnlineGeocoding: false,
        );

        final empty = await emptyRepo.fetchIssues(
          latitude: ExploreRepo.ahmedabadCenter.latitude,
          longitude: ExploreRepo.ahmedabadCenter.longitude,
        );
        expect(empty, isEmpty);

        var isSaved = false;
        var isSupported = false;
        var supportCount = 3;
        final toggleClient = MockClient((request) async {
          if (request.url.path.endsWith('/follow')) {
            isSaved = request.method == 'POST';
          } else if (request.url.path.endsWith('/support')) {
            isSupported = request.method == 'POST';
            supportCount = isSupported ? 4 : 3;
          }
          return http.Response(
            jsonEncode({
              'issue': {
                'id': 'api-1',
                'code': 'CC-9001',
                'title': 'Broken pipe on ring road',
                'description': 'Active leakage near signal',
                'address': 'Ring Road, Surat',
                'category': 'water_leakage',
                'status': 'in_progress',
                'latitude': 21.1990,
                'longitude': 72.7910,
                'reportedAt': '2026-12-18T08:00:00Z',
                'supporterCount': supportCount,
                'isSaved': isSaved,
                'isSupported': isSupported,
              },
            }),
            200,
          );
        });

        final repo = ExploreRepo(
          ApiBaseHelper(
            baseUrl: 'https://api.example.com/v1',
            client: toggleClient,
          ),
          enableOnlineGeocoding: false,
        );

        const sample = ExploreIssue(
          id: 'api-1',
          code: 'CC-9001',
          title: 'Broken pipe on ring road',
          description: 'Active leakage near signal',
          address: 'Ring Road, Surat',
          category: IssueCategory.waterLeakage,
          status: IssueStatus.inProgress,
          latitude: 21.1990,
          longitude: 72.7910,
          reportedAt: DateTime.utc(2026, 12, 18, 8),
          supporterCount: 3,
        );

        final saved = await repo.toggleBookmark(sample);
        expect(saved.isSaved, isTrue);

        final supported = await repo.toggleSupport(saved);
        expect(supported.isSupported, isTrue);
        expect(supported.supporterCount, 4);
      },
    );

    test(
      'parses REST issues payload and throws ApiException on 500 error',
      () async {
        final client = MockClient((request) async {
          expect(request.url.path, contains('/issues'));
          return http.Response(
            jsonEncode({
              'issues': [
                {
                  'id': 'api-1',
                  'code': 'CC-9001',
                  'title': 'Broken pipe on ring road',
                  'description': 'Active leakage near signal',
                  'address': 'Ring Road, Surat',
                  'category': 'water_leakage',
                  'status': 'in_progress',
                  'latitude': 21.1990,
                  'longitude': 72.7910,
                  'reportedAt': '2026-12-18T08:00:00Z',
                  'supporterCount': 14,
                },
              ],
            }),
            200,
          );
        });

        final repo = ExploreRepo(
          ApiBaseHelper(baseUrl: 'https://api.example.com/v1', client: client),
        );

        final parsed = await repo.fetchIssues(
          latitude: 21.1986,
          longitude: 72.7906,
        );
        expect(parsed, hasLength(1));
        expect(parsed.first.category, IssueCategory.waterLeakage);
        expect(parsed.first.status, IssueStatus.inProgress);

        final failingClient = MockClient(
          (_) async => http.Response('{"message":"Server error"}', 500),
        );
        final failingRepo = ExploreRepo(
          ApiBaseHelper(
            baseUrl: 'https://api.example.com/v1',
            client: failingClient,
          ),
        );
        expect(
          () => failingRepo.fetchIssues(latitude: 21.1986, longitude: 72.7906),
          throwsA(isA<InternalServerException>()),
        );
      },
    );

    test(
      'searches curated places and Nominatim OSM autocomplete results',
      () async {
        final nominatimClient = MockClient((request) async {
          expect(request.url.path, '/search');
          return http.Response(
            jsonEncode([
              {
                'place_id': 42,
                'lat': '21.1950',
                'lon': '72.8190',
                'display_name':
                    'Surat Railway Station, Station Road, Surat, Gujarat',
              },
            ]),
            200,
          );
        });

        final repo = ExploreRepo(
          ApiBaseHelper(),
          geocodingHelper: ApiBaseHelper(
            baseUrl: 'https://nominatim.openstreetmap.org',
            client: nominatimClient,
          ),
        );

        final results = await repo.searchLocations('Ahmedabad');
        expect(
          results.any(
            (loc) => loc.name == 'Surat Railway Station, Station Road',
          ),
          isTrue,
        );
        expect(
          results.any((loc) => loc.name == 'Navrangpura, Ahmedabad'),
          isTrue,
        );
      },
    );
  });
}
