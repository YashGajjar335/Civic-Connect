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
      'loads mock issues with calculated distances and toggles bookmark/support',
      () async {
        final repo = ExploreRepo(
          ApiBaseHelper(),
          useMockData: true,
          enableOnlineGeocoding: false,
        );

        final issues = await repo.fetchIssues(
          latitude: ExploreRepo.ahmedabadCenter.latitude,
          longitude: ExploreRepo.ahmedabadCenter.longitude,
        );

        expect(issues, isNotEmpty);
        expect(issues.every((i) => i.distanceMeters >= 0), isTrue);

        final first = issues.first;
        final toggledSave = await repo.toggleBookmark(first);
        expect(toggledSave.isSaved, !first.isSaved);

        final toggledSupport = await repo.toggleSupport(toggledSave);
        expect(toggledSupport.isSupported, !first.isSupported);

        final refetched = await repo.fetchIssues(
          latitude: ExploreRepo.ahmedabadCenter.latitude,
          longitude: ExploreRepo.ahmedabadCenter.longitude,
        );
        final persisted = refetched.firstWhere((i) => i.id == first.id);
        expect(persisted.isSaved, toggledSave.isSaved);
        expect(persisted.supporterCount, toggledSupport.supporterCount);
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
          useMockData: false,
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
          useMockData: false,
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
