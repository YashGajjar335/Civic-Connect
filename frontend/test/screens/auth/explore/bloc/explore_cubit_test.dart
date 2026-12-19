import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:civic_connect/screens/auth/explore/bloc/explore_cubit.dart';
import 'package:civic_connect/screens/auth/explore/bloc/explore_state.dart';
import 'package:civic_connect/screens/auth/explore/models/explore_models.dart';
import 'package:civic_connect/screens/auth/explore/repo/explore_repo.dart';
import 'package:civic_connect/services/explore_location_service.dart';
import 'package:civic_connect/services/local_session_store.dart';
import 'package:civic_connect/utils/api/api_base_helper.dart';

class _FakeLocationService implements LocationService {
  LocationLookupResult nextResult;

  _FakeLocationService(this.nextResult);

  @override
  Future<LocationLookupResult> getCurrentLocation({
    bool requestPermission = true,
  }) async => nextResult;

  @override
  Future<bool> openAppSettings() async => true;

  @override
  Future<bool> openLocationSettings() async => true;
}

void main() {
  group('ExploreCubit', () {
    late DateTime fixedNow;
    late ExploreRepo repo;

    setUp(() async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      await LocalSessionStore.instance.resetForTesting();
      fixedNow = DateTime(2026, 12, 18, 12, 0);
      final payload = {
        'issues': [
          {
            'id': 'ahm-101',
            'code': 'CC-3001',
            'title': 'Overflowing garbage bin near crossroads',
            'description': 'Municipal bin overflowed.',
            'address': 'CG Road, Navrangpura, Ahmedabad',
            'category': 'garbage',
            'status': 'in_progress',
            'latitude': 23.0348,
            'longitude': 72.5602,
            'reportedAt': fixedNow
                .subtract(const Duration(hours: 1))
                .toIso8601String(),
            'supporterCount': 14,
            'isSaved': true,
          },
          {
            'id': 'ahm-103',
            'code': 'CC-3003',
            'title': 'Streetlight out near Vastrapur Lake',
            'description': 'Two poles unlit after dusk.',
            'address': 'Vastrapur Lake Promenade, Ahmedabad',
            'category': 'street_lights',
            'status': 'repair_submitted',
            'latitude': 23.0384,
            'longitude': 72.5299,
            'reportedAt': fixedNow
                .subtract(const Duration(hours: 3))
                .toIso8601String(),
            'supporterCount': 8,
          },
        ],
      };
      repo = ExploreRepo(
        ApiBaseHelper(
          baseUrl: 'https://api.example.com/v1',
          client: MockClient(
            (_) async => http.Response(jsonEncode(payload), 200),
          ),
        ),
        enableOnlineGeocoding: false,
      );
    });

    test('initializes around GPS position when granted and saves location for logged-in user', () async {
      final cubit = ExploreCubit(
        repo,
        userEmail: 'asha@example.com',
        locationService: _FakeLocationService(
          const LocationLookupResult(
            status: LocationAccessStatus.granted,
            latitude: 23.0365,
            longitude: 72.5611,
          ),
        ),
        clock: () => fixedNow,
      );

      await cubit.initialize();

      expect(cubit.state.status, ExploreLoadStatus.ready);
      expect(cubit.state.locationStatus, LocationAccessStatus.granted);
      expect(cubit.state.currentPosition, const LatLng(23.0365, 72.5611));
      expect(cubit.state.selectedLocation?.isCurrentLocation, isTrue);
      expect(cubit.state.visibleIssues, isNotEmpty);

      final saved = await LocalSessionStore.instance.getExploreLocation(
        userEmail: 'asha@example.com',
      );
      expect(saved?.latitude, 23.0365);
      expect(saved?.longitude, 72.5611);
      await cubit.close();
    });

    test('keeps no default selected location and centers on Ahmedabad when GPS is denied', () async {
      final cubit = ExploreCubit(
        repo,
        locationService: _FakeLocationService(
          const LocationLookupResult(
            status: LocationAccessStatus.denied,
            message: 'Location permission denied.',
          ),
        ),
        clock: () => fixedNow,
      );

      await cubit.initialize();

      expect(cubit.state.status, ExploreLoadStatus.ready);
      expect(cubit.state.hasSelectedLocation, isFalse);
      expect(cubit.state.selectedLocation, isNull);
      expect(cubit.state.mapCenter, ExploreRepo.ahmedabadCenter);
      expect(cubit.state.visibleIssues, isEmpty);
      expect(cubit.state.locationMessage, 'Location permission denied.');
      await cubit.close();
    });

    test('restores saved location from LocalSessionStore when user is logged in', () async {
      final vastrapur = ExploreRepo.curatedLocations.firstWhere(
        (loc) => loc.id == 'ahmedabad-vastrapur',
      );
      await LocalSessionStore.instance.saveExploreLocation(
        userEmail: 'asha@example.com',
        location: vastrapur,
      );

      final cubit = ExploreCubit(
        repo,
        userEmail: 'asha@example.com',
        locationService: _FakeLocationService(
          const LocationLookupResult(status: LocationAccessStatus.denied),
        ),
        clock: () => fixedNow,
      );

      await cubit.initialize();

      expect(cubit.state.hasSelectedLocation, isTrue);
      expect(cubit.state.selectedLocation, vastrapur);
      expect(cubit.state.visibleIssues.first.id, 'ahm-103');
      await cubit.close();
    });

    test('filters by category, distance, status, reported date, and sort mode', () async {
      final cubit = ExploreCubit(
        repo,
        locationService: _FakeLocationService(
          const LocationLookupResult(
            status: LocationAccessStatus.granted,
            latitude: 23.0365,
            longitude: 72.5611,
          ),
        ),
        clock: () => fixedNow,
      );

      await cubit.initialize();

      cubit.selectCategory(IssueCategory.garbage);
      expect(
        cubit.state.visibleIssues.every(
          (i) => i.category == IssueCategory.garbage,
        ),
        isTrue,
      );

      cubit.applyFilters(
        category: IssueCategory.all,
        status: IssueStatus.inProgress,
        maxDistanceMeters: 5000,
        reportedDateFilter: ReportedDateFilter.last24Hours,
        sortBy: IssueSortOption.newest,
      );
      expect(
        cubit.state.visibleIssues.every(
          (i) =>
              i.status == IssueStatus.inProgress &&
              i.distanceMeters <= 5000 &&
              fixedNow.difference(i.reportedAt) <= const Duration(hours: 24),
        ),
        isTrue,
      );

      cubit.resetFilters();
      expect(cubit.state.selectedCategory, IssueCategory.all);
      expect(cubit.state.activeFilterCount, 0);
      await cubit.close();
    });

    test('remains empty with ready status when API returns zero issues', () async {
      final emptyRepo = ExploreRepo(
        ApiBaseHelper(
          baseUrl: 'https://api.example.com/v1',
          client: MockClient(
            (_) async => http.Response(jsonEncode({'issues': []}), 200),
          ),
        ),
        enableOnlineGeocoding: false,
      );
      final cubit = ExploreCubit(
        emptyRepo,
        locationService: _FakeLocationService(
          const LocationLookupResult(
            status: LocationAccessStatus.granted,
            latitude: 23.0365,
            longitude: 72.5611,
          ),
        ),
        clock: () => fixedNow,
      );

      await cubit.initialize();

      expect(cubit.state.status, ExploreLoadStatus.ready);
      expect(cubit.state.allIssues, isEmpty);
      expect(cubit.state.visibleIssues, isEmpty);
      await cubit.close();
    });
  });
}
