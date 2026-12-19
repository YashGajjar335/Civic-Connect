import 'dart:convert';

import 'package:civic_connect/screens/auth/explore/widgets/explore_map_view.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:permission_handler/permission_handler.dart' as ph;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:civic_connect/res/res_text_styles.dart';
import 'package:civic_connect/screens/auth/explore/explore.dart';
import 'package:civic_connect/screens/auth/explore/models/explore_models.dart';
import 'package:civic_connect/screens/auth/explore/repo/explore_repo.dart';
import 'package:civic_connect/screens/auth/explore/widgets/explore_issue_card.dart';
import 'package:civic_connect/services/app_permission_service.dart';
import 'package:civic_connect/services/explore_location_service.dart';
import 'package:civic_connect/services/local_session_store.dart';
import 'package:civic_connect/utils/api/api_base_helper.dart';
import 'package:civic_connect/utils/constant.dart';
import 'package:civic_connect/widget/view/common_permission_dialog.dart';

class _StubLocationService implements LocationService {
  LocationLookupResult result;
  int getLocationCalls = 0;

  _StubLocationService(this.result);

  @override
  Future<LocationLookupResult> getCurrentLocation({
    bool requestPermission = true,
  }) async {
    getLocationCalls++;
    return result;
  }

  @override
  Future<bool> openAppSettings() async => true;

  @override
  Future<bool> openLocationSettings() async => true;
}

class _StubPermissionGateway implements PermissionGateway {
  AppPermissionStatus status = AppPermissionStatus.permanentlyDenied;
  int openSettingsCalls = 0;

  @override
  Future<AppPermissionStatus> checkStatus(ph.Permission permission) async =>
      status;

  @override
  Future<AppPermissionStatus> request(ph.Permission permission) async => status;

  @override
  Future<bool> openAppSettings() async {
    openSettingsCalls++;
    return true;
  }
}

Widget _buildExploreTestApp({
  required _StubLocationService locationService,
  required AppPermissionService permissionService,
  required ExploreRepo repo,
  String? userEmail,
}) {
  return ScreenUtilInit(
    key: UniqueKey(),
    designSize: AppConstants.designSize,
    minTextAdapt: true,
    fontSizeResolver: FontSizeResolvers.radius,
    builder: (_, _) => MaterialApp(
      theme: AppTheme.light,
      home: ExploreScreen(
        userInitials: 'OP',
        userEmail: userEmail,
        repo: repo,
        locationService: locationService,
        permissionService: permissionService,
        mapLayerBuilder: (_, style, showLabels) => ColoredBox(
          key: ValueKey('stub-map-${style.name}-$showLabels'),
          color: style == ExploreMapLayerStyle.night
              ? const Color(0xFF282F36)
              : const Color(0xFFEDF1F4),
        ),
      ),
    ),
  );
}

void main() {
  late ExploreRepo repo;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await LocalSessionStore.instance.resetForTesting();
    final now = DateTime(2026, 12, 18, 12, 0);
    final payload = {
      'issues': [
        {
          'id': 'ahm-101',
          'code': 'CC-3001',
          'title': 'Overflowing garbage bin near crossroads',
          'description':
              'Municipal bin beside Navrangpura bus stand has overflowed.',
          'address': 'CG Road, Navrangpura, Ahmedabad',
          'category': 'garbage',
          'status': 'in_progress',
          'latitude': 23.0348,
          'longitude': 72.5602,
          'reportedAt': now
              .subtract(const Duration(hours: 1))
              .toIso8601String(),
          'supporterCount': 14,
          'isSaved': true,
        },
        {
          'id': 'ahm-107',
          'code': 'CC-3007',
          'voting': {
            'activeUsers': 60,
            'percent': 50,
            'required': 30,
            'eligible': true,
            'reopens': 0,
            'reopenLimit': 3,
            'endsAt': DateTime.now()
                .add(const Duration(hours: 48))
                .toIso8601String(),
          },
          'title': 'Dumped construction rubble on footpath',
          'description': 'Debris bags blocking pedestrian walkway.',
          'address': 'Maninagar East, Ahmedabad',
          'category': 'garbage',
          'status': 'open',
          'latitude': 22.9968,
          'longitude': 72.6024,
          'reportedAt': now.subtract(const Duration(days: 2)).toIso8601String(),
          'supporterCount': 5,
        },
      ],
    };
    repo = ExploreRepo(
      ApiBaseHelper(
        baseUrl: 'https://api.example.com/v1',
        client: MockClient((request) async {
          if (request.url.path.endsWith('/community')) {
            return http.Response(
              jsonEncode({
                'data': {
                  'comments': [
                    {
                      'id': '1',
                      'name': 'Asha',
                      'at': now.toIso8601String(),
                      'text': 'Still here',
                      'likes': 5,
                      'liked': false,
                      'isMine': false,
                    },
                  ],
                  'total': 1,
                  'hasMore': false,
                  'impact': {
                    'responses': 10,
                    'mine': [],
                    'percentages': {
                      'life': 20,
                      'movement': 70,
                      'severity': 40,
                      'people': 60,
                    },
                  },
                },
              }),
              200,
            );
          }
          return http.Response(jsonEncode(payload), 200);
        }),
      ),
      enableOnlineGeocoding: false,
    );
  });

  testWidgets(
    'ExploreScreen syncs category chips, marker taps, horizontal card swipes, layers, filters, search, and detail view',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(393, 852));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final locationService = _StubLocationService(
        const LocationLookupResult(
          status: LocationAccessStatus.granted,
          latitude: 23.0365,
          longitude: 72.5611,
        ),
      );
      final permissionGateway = _StubPermissionGateway()
        ..status = AppPermissionStatus.granted;

      await tester.pumpWidget(
        _buildExploreTestApp(
          locationService: locationService,
          permissionService: AppPermissionService(gateway: permissionGateway),
          repo: repo,
          userEmail: 'om@example.com',
        ),
      );
      await tester.pumpAndSettle();

      // Top app bar & visible categories
      expect(find.text('Current location'), findsOneWidget);
      expect(find.text('Search issues or places'), findsOneWidget);
      expect(find.text('OP'), findsOneWidget);
      expect(find.text('All issues'), findsOneWidget);
      expect(find.text('Potholes'), findsOneWidget);
      expect(find.text('Garbage'), findsOneWidget);

      // Scroll horizontal category strip to inspect remaining categories
      for (final label in ['Water Leakage', 'Street Lights', 'Lighting']) {
        await tester.scrollUntilVisible(
          find.text(label),
          170,
          scrollable: find
              .descendant(
                of: find.byType(ListView).first,
                matching: find.byType(Scrollable),
              )
              .first,
        );
        expect(find.text(label), findsOneWidget);
      }
      await tester.drag(find.byType(ListView).first, const Offset(900, 0));
      await tester.pumpAndSettle();

      // Horizontal issue carousel card & OpenFreeMap attribution
      expect(find.textContaining('OpenFreeMap'), findsOneWidget);
      expect(find.byType(PageView), findsOneWidget);
      expect(find.byType(ExploreIssueCard), findsAtLeastNWidgets(1));

      // Filter by Garbage chip -> synchronizes markers & cards
      await tester.tap(find.text('Garbage'));
      await tester.pumpAndSettle();
      expect(
        find.text('Overflowing garbage bin near crossroads'),
        findsOneWidget,
      );

      // Tap marker for Maninagar garbage report -> synchronizes carousel card
      tester
          .widget<ExploreMapView>(find.byType(ExploreMapView))
          .mapController
          .move(const LatLng(22.9968, 72.6024), 15);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('issue-marker-ahm-107')));
      await tester.pumpAndSettle();
      expect(
        find.text('Dumped construction rubble on footpath'),
        findsOneWidget,
      );

      // Open issue detail sheet
      await tester.tap(
        find.text('Dumped construction rubble on footpath').first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Dumped construction rubble on footpath'), findsWidgets);
      expect(find.text('I can confirm'), findsOneWidget);
      expect(find.text('Incorrect report'), findsOneWidget);
      expect(find.text('Already resolved'), findsOneWidget);
      expect(find.text('Unable to verify'), findsOneWidget);
      expect(find.textContaining('30 required'), findsOneWidget);
      expect(find.text('Community Impact'), findsOneWidget);
      expect(find.text('Incident History'), findsOneWidget);
      expect(find.text('Comments (1)'), findsOneWidget);
      expect(find.text('Still here'), findsOneWidget);
      expect(find.text('70%'), findsOneWidget);
      expect(find.byTooltip('Send comment'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();

      // Open Map layers sheet -> switch to Night and toggle labels
      await tester.tap(find.byTooltip('Map layers'));
      await tester.pumpAndSettle();
      expect(find.text('Map layers'), findsOneWidget);
      await tester.tap(find.text('Night'));
      await tester.tap(find.byType(Switch).first);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('stub-map-night-false')),
        findsOneWidget,
      );

      // Open Filter & Sort sheet and reset back to All issues
      await tester.tap(find.byTooltip('Filter and sort'));
      await tester.pumpAndSettle();
      expect(find.text('Filter and sort'), findsOneWidget);
      await tester.tap(find.text('Reset'));
      await tester.tap(find.text('Show issues'));
      await tester.pumpAndSettle();

      // Search & switch location to Satellite, Ahmedabad -> persisted locally
      await tester.tap(find.text('Search issues or places'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Satellite, Ahmedabad'));
      await tester.tap(find.text('Satellite, Ahmedabad'));
      await tester.pumpAndSettle();
      expect(find.text('Satellite, Ahmedabad'), findsOneWidget);

      final saved = await LocalSessionStore.instance.getExploreLocation(
        userEmail: 'om@example.com',
      );
      expect(saved?.name, 'Satellite, Ahmedabad');
    },
  );

  testWidgets(
    'ExploreScreen requires user location over Ahmedabad map when GPS denied and resumes on Settings grant',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(393, 852));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final locationService = _StubLocationService(
        const LocationLookupResult(
          status: LocationAccessStatus.deniedForever,
          message: 'Location permission is disabled.',
        ),
      );
      final permissionGateway = _StubPermissionGateway()
        ..status = AppPermissionStatus.permanentlyDenied;

      await tester.pumpWidget(
        _buildExploreTestApp(
          locationService: locationService,
          permissionService: AppPermissionService(gateway: permissionGateway),
          repo: repo,
          userEmail: 'om@example.com',
        ),
      );
      await tester.pumpAndSettle();

      // No pre-selected default location; user sees Set your location prompt
      expect(find.text('Set your location'), findsOneWidget);
      expect(
        find.text('Choose your location to view nearby issues'),
        findsOneWidget,
      );
      expect(find.text('Settings'), findsOneWidget);

      // Tapping Settings opens universal CommonPermissionDialog
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(find.byType(CommonPermissionDialog), findsOneWidget);
      expect(find.text('Location Permission Required'), findsOneWidget);

      await tester.tap(find.text('Open Settings'));
      await tester.pump();
      expect(permissionGateway.openSettingsCalls, 1);

      // Simulate returning from Settings with location now granted
      permissionGateway.status = AppPermissionStatus.granted;
      locationService.result = const LocationLookupResult(
        status: LocationAccessStatus.granted,
        latitude: 23.0387,
        longitude: 72.5293,
      );
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(find.byType(CommonPermissionDialog), findsNothing);
      expect(find.text('Current location'), findsOneWidget);
      expect(find.byType(ExploreIssueCard), findsAtLeastNWidgets(1));
    },
  );

  testWidgets(
    'ExploreScreen shows empty reported notice when API returns zero issues',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(393, 852));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final emptyRepo = ExploreRepo(
        ApiBaseHelper(
          baseUrl: 'https://api.example.com/v1',
          client: MockClient(
            (_) async => http.Response(jsonEncode({'issues': []}), 200),
          ),
        ),
        enableOnlineGeocoding: false,
      );

      await tester.pumpWidget(
        _buildExploreTestApp(
          locationService: _StubLocationService(
            const LocationLookupResult(
              status: LocationAccessStatus.granted,
              latitude: 23.0365,
              longitude: 72.5611,
            ),
          ),
          permissionService: AppPermissionService(
            gateway: _StubPermissionGateway()
              ..status = AppPermissionStatus.granted,
          ),
          repo: emptyRepo,
          userEmail: 'om@example.com',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Nothing reported nearby yet.'), findsOneWidget);
      expect(find.text('Refresh'), findsOneWidget);
    },
  );
}
