import 'package:equatable/equatable.dart';

import 'package:civic_connect/screens/auth/explore/models/explore_models.dart';
import 'package:civic_connect/screens/auth/explore/repo/explore_repo.dart';
import 'package:civic_connect/screens/auth/report/models/report_models.dart';
import 'package:civic_connect/services/explore_location_service.dart';

/// Active wizard step inside [ReportScreen].
enum ReportStep { pickLocation, fillDetails }

/// Submission lifecycle states inside [ReportState].
enum ReportSubmitStatus { idle, submitting, success, failure }

const _absent = Object();

/// Immutable state emitted by [ReportCubit].
class ReportState extends Equatable {
  /// Current flow step (`pickLocation` or `fillDetails`).
  final ReportStep step;

  /// Selected or adjusted map location pinned for the issue.
  final ReportLocationSelection selectedLocation;

  /// Last resolved location permission status.
  final LocationAccessStatus? locationStatus;

  /// Selected issue category in Step 2.
  final ReportIssueCategory? selectedCategory;

  /// Severity chosen by the reporter. `null` lets the category decide.
  final IssueSeverity? selectedSeverity;

  /// "Is anyone in danger right now?" Raises severity to at least high.
  final bool dangerToLife;

  /// Captured camera photo attached in Step 2.
  final CapturedIssuePhoto? photo;

  /// Inline category validation error shown when missing at submit time.
  final String? categoryError;

  /// Inline photo validation error shown when missing at submit time.
  final String? photoError;

  /// Submission progress/result state.
  final ReportSubmitStatus submitStatus;

  /// Submitted report returned when [submitStatus] is [ReportSubmitStatus.success].
  final SubmittedIssueReport? submittedReport;

  /// Error message surfaced on submission failure.
  final String? errorMessage;

  /// Monotonic counter requesting smooth map camera movement to [selectedLocation].
  final int cameraMoveTick;

  /// Creates a [ReportState].
  ReportState({
    this.step = ReportStep.pickLocation,
    ReportLocationSelection? selectedLocation,
    this.locationStatus,
    this.selectedCategory,
    this.selectedSeverity,
    this.dangerToLife = false,
    this.photo,
    this.categoryError,
    this.photoError,
    this.submitStatus = ReportSubmitStatus.idle,
    this.submittedReport,
    this.errorMessage,
    this.cameraMoveTick = 0,
  }) : selectedLocation =
           selectedLocation ??
           ReportLocationSelection(
             latitude: ExploreRepo.ahmedabadCenter.latitude,
             longitude: ExploreRepo.ahmedabadCenter.longitude,
             label: 'Ahmedabad · Tap map to pin spot',
           );

  /// Returns an updated copy of [ReportState].
  ReportState copyWith({
    ReportStep? step,
    ReportLocationSelection? selectedLocation,
    Object? locationStatus = _absent,
    Object? selectedCategory = _absent,
    Object? selectedSeverity = _absent,
    bool? dangerToLife,
    Object? photo = _absent,
    Object? categoryError = _absent,
    Object? photoError = _absent,
    ReportSubmitStatus? submitStatus,
    Object? submittedReport = _absent,
    Object? errorMessage = _absent,
    int? cameraMoveTick,
  }) {
    return ReportState(
      step: step ?? this.step,
      selectedLocation: selectedLocation ?? this.selectedLocation,
      locationStatus: identical(locationStatus, _absent)
          ? this.locationStatus
          : locationStatus as LocationAccessStatus?,
      selectedCategory: identical(selectedCategory, _absent)
          ? this.selectedCategory
          : selectedCategory as ReportIssueCategory?,
      selectedSeverity: identical(selectedSeverity, _absent)
          ? this.selectedSeverity
          : selectedSeverity as IssueSeverity?,
      dangerToLife: dangerToLife ?? this.dangerToLife,
      photo: identical(photo, _absent)
          ? this.photo
          : photo as CapturedIssuePhoto?,
      categoryError: identical(categoryError, _absent)
          ? this.categoryError
          : categoryError as String?,
      photoError: identical(photoError, _absent)
          ? this.photoError
          : photoError as String?,
      submitStatus: submitStatus ?? this.submitStatus,
      submittedReport: identical(submittedReport, _absent)
          ? this.submittedReport
          : submittedReport as SubmittedIssueReport?,
      errorMessage: identical(errorMessage, _absent)
          ? this.errorMessage
          : errorMessage as String?,
      cameraMoveTick: cameraMoveTick ?? this.cameraMoveTick,
    );
  }

  @override
  List<Object?> get props => [
    step,
    selectedLocation,
    locationStatus,
    selectedCategory,
    selectedSeverity,
    dangerToLife,
    photo,
    categoryError,
    photoError,
    submitStatus,
    submittedReport,
    errorMessage,
    cameraMoveTick,
  ];
}
