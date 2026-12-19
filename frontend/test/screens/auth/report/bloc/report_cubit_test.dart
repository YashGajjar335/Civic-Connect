import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

import 'package:civic_connect/screens/auth/report/bloc/report_cubit.dart';
import 'package:civic_connect/screens/auth/report/bloc/report_state.dart';
import 'package:civic_connect/screens/auth/explore/models/explore_models.dart';
import 'package:civic_connect/screens/auth/report/models/report_models.dart';
import 'package:civic_connect/screens/auth/report/repo/report_camera_service.dart';
import 'package:civic_connect/screens/auth/report/repo/report_repo.dart';
import 'package:civic_connect/services/explore_location_service.dart';
import 'package:civic_connect/utils/api/api_base_helper.dart';
import 'package:civic_connect/utils/api/api_exceptions.dart';

class _FakeLocationService implements LocationService {
  LocationLookupResult result;
  _FakeLocationService(this.result);

  @override
  Future<LocationLookupResult> getCurrentLocation({
    bool requestPermission = true,
  }) async => result;

  @override
  Future<bool> openAppSettings() async => true;

  @override
  Future<bool> openLocationSettings() async => true;
}

class _FakeCameraService implements ReportCameraService {
  CapturedIssuePhoto? nextPhoto;
  _FakeCameraService(this.nextPhoto);

  @override
  Future<CapturedIssuePhoto?> capturePhoto() async => nextPhoto;
}

class _StubReportRepo extends ReportRepo {
  _StubReportRepo() : super(ApiBaseHelper());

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

class _FailingReportRepo extends ReportRepo {
  _FailingReportRepo() : super(ApiBaseHelper());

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
    throw const InternalServerException(message: 'Failed to save report.');
  }
}

void main() {
  group('ReportCubit', () {
    test('handles map location picking, step changes, photo capture/remove, and submit', () async {
      final repo = _StubReportRepo();
      final cubit = ReportCubit(
        repo,
        locationService: _FakeLocationService(
          const LocationLookupResult(status: LocationAccessStatus.denied),
        ),
        cameraService: _FakeCameraService(
          const CapturedIssuePhoto(path: '/tmp/cam.jpg', name: 'cam.jpg'),
        ),
      );

      await cubit.initialize();
      expect(cubit.state.step, ReportStep.pickLocation);

      cubit.pickMapPoint(const LatLng(21.201, 72.795));
      expect(cubit.state.selectedLocation.latitude, 21.201);

      cubit.confirmLocation();
      expect(cubit.state.step, ReportStep.fillDetails);

      // Submit without category or photo sets inline errors
      await cubit.submit(title: 'Fallen branch', description: 'Blocking lane');
      expect(cubit.state.categoryError, 'Please select an issue category.');
      expect(cubit.state.photoError, 'Please add a photo of the issue.');

      cubit.selectCategory(ReportIssueCategory.plantTreeIssues);
      expect(cubit.state.categoryError, isNull);

      await cubit.capturePhotoFromCamera();
      expect(cubit.state.photo?.name, 'cam.jpg');
      cubit.removePhoto();
      expect(cubit.state.photo, isNull);

      await cubit.capturePhotoFromCamera();
      await cubit.submit(title: 'Fallen branch', description: 'Blocking lane');
      expect(cubit.state.submitStatus, ReportSubmitStatus.success);
      expect(cubit.state.submittedReport?.category, ReportIssueCategory.plantTreeIssues);
      await cubit.close();
    });

    test('emits failure when ReportRepo throws ApiException', () async {
      final cubit = ReportCubit(
        _FailingReportRepo(),
        locationService: _FakeLocationService(
          const LocationLookupResult(status: LocationAccessStatus.denied),
        ),
        cameraService: _FakeCameraService(
          const CapturedIssuePhoto(path: '/tmp/cam.jpg', name: 'cam.jpg'),
        ),
      );

      cubit.confirmLocation();
      cubit.selectCategory(ReportIssueCategory.pothole);
      await cubit.capturePhotoFromCamera();
      await cubit.submit(title: 'Broken road', description: 'Large crater');

      expect(cubit.state.submitStatus, ReportSubmitStatus.failure);
      expect(cubit.state.errorMessage, 'Failed to save report.');
      await cubit.close();
    });
  });
}
