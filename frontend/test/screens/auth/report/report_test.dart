import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:permission_handler/permission_handler.dart' as ph;

import 'package:civic_connect/res/res_text_styles.dart';
import 'package:civic_connect/screens/auth/explore/models/explore_models.dart';
import 'package:civic_connect/screens/auth/report/models/report_models.dart';
import 'package:civic_connect/screens/auth/report/report.dart';
import 'package:civic_connect/screens/auth/report/repo/report_camera_service.dart';
import 'package:civic_connect/screens/auth/report/repo/report_repo.dart';
import 'package:civic_connect/services/app_permission_service.dart';
import 'package:civic_connect/services/explore_location_service.dart';
import 'package:civic_connect/utils/api/api_base_helper.dart';
import 'package:civic_connect/utils/constant.dart';
import 'package:civic_connect/widget/view/common_permission_dialog.dart';

class _TestReportLocationService implements LocationService {
  LocationLookupResult result;
  _TestReportLocationService(this.result);

  @override
  Future<LocationLookupResult> getCurrentLocation({
    bool requestPermission = true,
  }) async => result;

  @override
  Future<bool> openAppSettings() async => true;

  @override
  Future<bool> openLocationSettings() async => true;
}

class _TestReportCameraService implements ReportCameraService {
  CapturedIssuePhoto? photo;
  int captureCount = 0;

  _TestReportCameraService(this.photo);

  @override
  Future<CapturedIssuePhoto?> capturePhoto() async {
    captureCount++;
    return photo;
  }
}

class _TestReportPermissionGateway implements PermissionGateway {
  AppPermissionStatus locationStatus = AppPermissionStatus.permanentlyDenied;
  AppPermissionStatus cameraStatus = AppPermissionStatus.permanentlyDenied;
  int openSettingsCalls = 0;

  AppPermissionStatus _forPermission(ph.Permission p) {
    if (p == ph.Permission.camera) return cameraStatus;
    return locationStatus;
  }

  @override
  Future<AppPermissionStatus> checkStatus(ph.Permission permission) async =>
      _forPermission(permission);

  @override
  Future<AppPermissionStatus> request(ph.Permission permission) async =>
      _forPermission(permission);

  @override
  Future<bool> openAppSettings() async {
    openSettingsCalls++;
    return true;
  }
}

class _StubReportRepo extends ReportRepo {
  _StubReportRepo() : super(ApiBaseHelper());
  List<ExploreIssue> matches = [];
  String? supported;
  bool offline = false;
  @override
  Future<List<ExploreIssue>> nearby(ReportLocationSelection pin) async {
    if (offline) throw Exception('offline');
    return matches;
  }

  @override
  Future<void> supportExisting(String id) async {
    supported = id;
  }

  @override
  Future<SubmittedIssueReport> submitIssue({
    required ReportIssueCategory category,
    required String title,
    required String description,
    required ReportLocationSelection location,
    required CapturedIssuePhoto photo,
    IssueSeverity? severity,
    bool dangerToLife = false,
  }) async {
    return SubmittedIssueReport(
      code: 'CC-2001',
      category: category,
      title: title.trim(),
      description: description.trim(),
      location: location,
      photo: photo,
    );
  }
}

Widget _buildReportTestHost({
  required LocationService locationService,
  required ReportCameraService cameraService,
  required AppPermissionService permissionService,
  required ReportRepo repo,
  ValueChanged<SubmittedIssueReport?>? onResult,
}) {
  return ScreenUtilInit(
    key: UniqueKey(),
    designSize: AppConstants.designSize,
    minTextAdapt: true,
    fontSizeResolver: FontSizeResolvers.radius,
    builder: (_, _) => MaterialApp(
      theme: AppTheme.light,
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () async {
                final created = await Navigator.of(context)
                    .push<SubmittedIssueReport>(
                      MaterialPageRoute(
                        builder: (_) => ReportScreen(
                          repo: repo,
                          locationService: locationService,
                          cameraService: cameraService,
                          permissionService: permissionService,
                          mapLayerBuilder: (_, _, _) => const ColoredBox(
                            key: ValueKey('report-stub-map'),
                            color: Color(0xFFEDF1F4),
                          ),
                        ),
                      ),
                    );
                onResult?.call(created);
              },
              child: const Text('Start Report'),
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  for (final choice in ['support', 'create', 'offline']) {
    testWidgets('Nearby incident check: $choice', (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 740));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final repo = _StubReportRepo()
        ..offline = choice == 'offline'
        ..matches = [
          ExploreIssue.fromJson({
            'id': 'test',
            'title': 'Blocked road',
            'distanceMeters': 32,
            'category': 'pothole',
            'status': 'open',
          }),
        ];
      await tester.pumpWidget(
        _buildReportTestHost(
          locationService: _TestReportLocationService(
            const LocationLookupResult(
              status: LocationAccessStatus.deniedForever,
            ),
          ),
          cameraService: _TestReportCameraService(
            const CapturedIssuePhoto(path: 'test.jpg', name: 'test.jpg'),
          ),
          permissionService: AppPermissionService(
            gateway: _TestReportPermissionGateway(),
          ),
          repo: repo,
        ),
      );
      for (final label in ['Start Report', 'Confirm Location']) {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }
      expect(
        find.text(
          choice == 'offline'
              ? 'Could not check nearby reports'
              : 'Blocked road',
        ),
        findsOneWidget,
      );
      await tester.tap(
        find.text(
          choice == 'support' ? 'Support instead (0)' : 'Create new incident',
        ),
      );
      await tester.pumpAndSettle();
      expect(repo.supported, choice == 'support' ? 'test' : null);
      expect(
        find.text(choice == 'support' ? 'Start Report' : 'Pothole'),
        findsOneWidget,
      );
    });
  }

  testWidgets(
    'ReportScreen Step 1 location permission resume + Confirm Location -> Step 2 categories, camera permission resume, validation, and submit',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(393, 852));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final locationService = _TestReportLocationService(
        const LocationLookupResult(status: LocationAccessStatus.deniedForever),
      );
      final cameraService = _TestReportCameraService(
        const CapturedIssuePhoto(
          path: '/tmp/road_issue.jpg',
          name: 'road_issue.jpg',
        ),
      );
      final gateway = _TestReportPermissionGateway();
      SubmittedIssueReport? submitted;

      await tester.pumpWidget(
        _buildReportTestHost(
          locationService: locationService,
          cameraService: cameraService,
          permissionService: AppPermissionService(gateway: gateway),
          repo: _StubReportRepo(),
          onResult: (value) => submitted = value,
        ),
      );

      await tester.tap(find.text('Start Report'));
      await tester.pumpAndSettle();

      // Step 1 map UI rendered on Ahmedabad until GPS/pin is picked
      expect(find.text('Report'), findsOneWidget);
      expect(find.text('Ahmedabad · Tap map to pin spot'), findsOneWidget);
      expect(find.text('Confirm Location'), findsOneWidget);

      // Recenter with permanently denied location opens universal permission dialog
      await tester.tap(find.byTooltip('Use current location'));
      await tester.pumpAndSettle();
      expect(find.byType(CommonPermissionDialog), findsOneWidget);
      expect(find.text('Location Permission Required'), findsOneWidget);

      await tester.tap(find.text('Open Settings'));
      await tester.pump();
      expect(gateway.openSettingsCalls, 1);

      // Grant location in Settings & return -> closes dialog and updates pin
      gateway.locationStatus = AppPermissionStatus.granted;
      locationService.result = const LocationLookupResult(
        status: LocationAccessStatus.granted,
        latitude: 21.1852,
        longitude: 72.8115,
      );
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(find.byType(CommonPermissionDialog), findsNothing);
      expect(find.textContaining('Current GPS'), findsOneWidget);

      // Advance to Step 2
      await tester.tap(find.text('Confirm Location'));
      await tester.pumpAndSettle();

      expect(find.text('Pothole'), findsOneWidget);
      expect(find.text('Garbage'), findsOneWidget);
      expect(find.text('Water Leakage'), findsOneWidget);
      expect(find.text('Street Drainage'), findsOneWidget);
      expect(find.text('Plant/Tree Issues'), findsOneWidget);
      expect(find.text('Other'), findsOneWidget);

      // Submit empty -> validation errors for all required parts
      await tester.ensureVisible(find.text('Submit issue'));
      await tester.tap(find.text('Submit issue'));
      await tester.pumpAndSettle();
      expect(find.text('Please select an issue category.'), findsOneWidget);
      expect(find.text('Issue title is required.'), findsOneWidget);
      expect(find.text('Description is required.'), findsOneWidget);
      expect(find.text('Please add a photo of the issue.'), findsOneWidget);

      // Select category and fill details
      await tester.ensureVisible(find.text('Street Drainage'));
      await tester.tap(find.text('Street Drainage'));
      await tester.enterText(
        find.widgetWithText(
          TextFormField,
          'e.g. Deep pothole near school gate',
        ),
        'Blocked corner drain',
      );
      await tester.enterText(
        find.widgetWithText(
          TextFormField,
          'Explain what happened and any helpful landmarks...',
        ),
        'Rainwater pooling across main crossing near park gate.',
      );

      // Tap Add Photo with camera permanently denied -> opens reusable Camera dialog
      await tester.ensureVisible(find.text('Add Photo'));
      await tester.tap(find.text('Add Photo'));
      await tester.pumpAndSettle();
      expect(find.byType(CommonPermissionDialog), findsOneWidget);
      expect(find.text('Camera Permission Required'), findsOneWidget);

      await tester.tap(find.text('Open Settings'));
      await tester.pump();
      expect(gateway.openSettingsCalls, 2);

      // Enable Camera in Settings & resume -> automatically captures photo
      gateway.cameraStatus = AppPermissionStatus.granted;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(cameraService.captureCount, 1);
      expect(find.text('road_issue.jpg'), findsOneWidget);
      expect(find.text('Replace'), findsOneWidget);
      expect(find.text('Remove'), findsOneWidget);

      // Remove and re-capture photo works cleanly
      await tester.ensureVisible(find.text('Remove'));
      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();
      expect(find.text('Add Photo'), findsOneWidget);

      await tester.tap(find.text('Add Photo'));
      await tester.pumpAndSettle();
      expect(cameraService.captureCount, 2);

      // Final valid submission returns SubmittedIssueReport and pops back
      await tester.ensureVisible(find.text('Submit issue'));
      await tester.tap(find.text('Submit issue'));
      await tester.pumpAndSettle();

      expect(submitted, isNotNull);
      expect(submitted!.category, ReportIssueCategory.streetDrainage);
      expect(submitted!.title, 'Blocked corner drain');
      expect(submitted!.photo.name, 'road_issue.jpg');
    },
  );
}
