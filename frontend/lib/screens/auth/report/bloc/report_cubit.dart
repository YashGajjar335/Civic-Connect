import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:latlong2/latlong.dart';

import 'package:civic_connect/screens/auth/explore/models/explore_models.dart';
import 'package:civic_connect/screens/auth/report/bloc/report_state.dart';
import 'package:civic_connect/screens/auth/report/models/report_models.dart';
import 'package:civic_connect/screens/auth/report/repo/report_camera_service.dart';
import 'package:civic_connect/screens/auth/report/repo/report_repo.dart';
import 'package:civic_connect/services/app_telemetry.dart';
import 'package:civic_connect/services/explore_location_service.dart';
import 'package:civic_connect/utils/api/api_exceptions.dart';

/// Screen-level [Cubit] orchestrating location selection, category/details/photo
/// capture, validation, and report submission for `ReportScreen`.
class ReportCubit extends Cubit<ReportState> {
  final ReportRepo _repo;
  final LocationService _locationService;
  final ReportCameraService _cameraService;

  /// Creates a [ReportCubit].
  ReportCubit(
    this._repo, {
    LocationService? locationService,
    ReportCameraService? cameraService,
  }) : _locationService = locationService ?? const GeolocatorLocationService(),
       _cameraService = cameraService ?? ImagePickerReportCameraService(),
       super(ReportState());

  /// Resolves initial location silently when already permitted (without
  /// blocking manual pin placement).
  Future<void> initialize() async {
    final result = await _locationService.getCurrentLocation(
      requestPermission: false,
    );
    if (isClosed) return;
    if (result.hasCoordinates) {
      emit(
        state.copyWith(
          locationStatus: result.status,
          selectedLocation: ReportLocationSelection(
            latitude: result.latitude!,
            longitude: result.longitude!,
            label:
                'GPS · ${result.latitude!.toStringAsFixed(4)}, ${result.longitude!.toStringAsFixed(4)}',
          ),
          cameraMoveTick: state.cameraMoveTick + 1,
        ),
      );
    } else {
      emit(state.copyWith(locationStatus: result.status));
    }
  }

  /// Recenters the pin to the device's current GPS position.
  Future<void> recenterToCurrentLocation({
    bool requestPermission = true,
  }) async {
    final result = await _locationService.getCurrentLocation(
      requestPermission: requestPermission,
    );
    if (isClosed) return;

    if (!result.hasCoordinates) {
      emit(state.copyWith(locationStatus: result.status));
      return;
    }

    emit(
      state.copyWith(
        locationStatus: LocationAccessStatus.granted,
        selectedLocation: ReportLocationSelection(
          latitude: result.latitude!,
          longitude: result.longitude!,
          label:
              'Current GPS · ${result.latitude!.toStringAsFixed(4)}, ${result.longitude!.toStringAsFixed(4)}',
        ),
        cameraMoveTick: state.cameraMoveTick + 1,
      ),
    );
  }

  /// Updates the pin coordinates when the user taps or adjusts the map.
  void pickMapPoint(LatLng point, {String? customLabel}) {
    emit(
      state.copyWith(
        selectedLocation: ReportLocationSelection(
          latitude: point.latitude,
          longitude: point.longitude,
          label:
              customLabel ??
              'Pinned spot · ${point.latitude.toStringAsFixed(4)}, ${point.longitude.toStringAsFixed(4)}',
        ),
      ),
    );
  }

  Future<List<ExploreIssue>> nearby(ReportLocationSelection pin) =>
      _repo.nearby(pin).timeout(const Duration(seconds: 10));

  Future<void> supportExisting(String id) => _repo.supportExisting(id);

  /// Confirms the selected map pin and transitions to the details form step.
  void confirmLocation() {
    emit(state.copyWith(step: ReportStep.fillDetails));
  }

  /// Returns to the location-picking step while preserving form inputs.
  void editLocation() {
    emit(state.copyWith(step: ReportStep.pickLocation));
  }

  /// Selects an issue category in Step 2 and clears any missing-category error.
  void selectCategory(ReportIssueCategory category) {
    emit(state.copyWith(selectedCategory: category, categoryError: null));
  }

  /// Selects a severity in Step 2. Tapping the selected one again clears it,
  /// so the category default is used.
  void selectSeverity(IssueSeverity severity) {
    emit(
      state.copyWith(
        selectedSeverity: state.selectedSeverity == severity ? null : severity,
      ),
    );
  }

  /// Sets the "Is anyone in danger right now?" answer.
  void setDangerToLife(bool value) {
    emit(state.copyWith(dangerToLife: value));
  }

  /// Captures a photo from the device camera using [_cameraService].
  Future<CapturedIssuePhoto?> capturePhotoFromCamera() async {
    final captured = await _cameraService.capturePhoto();
    if (isClosed || captured == null) return null;
    emit(state.copyWith(photo: captured, photoError: null));
    return captured;
  }

  /// Removes the currently attached issue photo.
  void removePhoto() {
    emit(state.copyWith(photo: null));
  }

  /// Validates category & required photo fields before calling [_repo].
  Future<void> submit({
    required String title,
    required String description,
  }) async {
    final category = state.selectedCategory;
    final photo = state.photo;

    if (category == null || photo == null) {
      emit(
        state.copyWith(
          categoryError: category == null
              ? 'Please select an issue category.'
              : null,
          photoError: photo == null ? 'Please add a photo of the issue.' : null,
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        submitStatus: ReportSubmitStatus.submitting,
        errorMessage: null,
        categoryError: null,
        photoError: null,
      ),
    );

    try {
      final created = await _repo.submitIssue(
        category: category,
        title: title,
        description: description,
        location: state.selectedLocation,
        photo: photo,
        severity: state.selectedSeverity,
        dangerToLife: state.dangerToLife,
      );
      if (!isClosed) {
        emit(
          state.copyWith(
            submitStatus: ReportSubmitStatus.success,
            submittedReport: created,
          ),
        );
      }
    } on ApiException catch (e) {
      if (!isClosed) {
        emit(
          state.copyWith(
            submitStatus: ReportSubmitStatus.failure,
            errorMessage: e.message,
          ),
        );
      }
    } catch (error, stackTrace) {
      unawaited(
        AppTelemetry.recordError(
          error,
          stackTrace,
          reason: 'Unexpected report submit error',
        ),
      );
      if (!isClosed) {
        emit(
          state.copyWith(
            submitStatus: ReportSubmitStatus.failure,
            errorMessage: 'Unable to submit issue right now. Please try again.',
          ),
        );
      }
    }
  }
}
