import 'package:equatable/equatable.dart';
import 'package:latlong2/latlong.dart';

import 'package:civic_connect/screens/auth/explore/models/explore_models.dart';
import 'package:civic_connect/screens/auth/explore/repo/explore_repo.dart';
import 'package:civic_connect/services/explore_location_service.dart';

/// Overall data lifecycle state for `ExploreScreen`.
enum ExploreLoadStatus { initial, loading, ready, failure }

/// Sentinel wrapper allowing `copyWith` to explicitly clear nullable fields.
class _Absent {
  const _Absent();
}

const _absent = _Absent();

/// Immutable state managed by [ExploreCubit].
class ExploreState extends Equatable {
  /// Loading/ready/failure status for issue fetching.
  final ExploreLoadStatus status;

  /// Error message surfaced when loading fails.
  final String? errorMessage;

  /// Last resolved geolocation permission/service state.
  final LocationAccessStatus? locationStatus;

  /// Optional permission-denied or GPS-disabled banner copy.
  final String? locationMessage;

  /// Whether the user dismissed the location banner for this session.
  final bool locationBannerDismissed;

  /// Live GPS coordinates when permission is granted.
  final LatLng? currentPosition;

  /// Selected area used for map focus, issue fetching, and distances.
  ///
  /// Starts `null` until restored from local storage (for signed-in users),
  /// granted via GPS, searched in autocomplete, or pinned on the map.
  final LocationOption? selectedLocation;

  /// Unfiltered civic issues fetched around [selectedLocation].
  final List<ExploreIssue> allIssues;

  /// Filtered and sorted issues rendered as markers and horizontal cards.
  final List<ExploreIssue> visibleIssues;

  /// Currently selected issue ID highlighted on the map and carousel.
  final String? selectedIssueId;

  /// Active category chip selection.
  final IssueCategory selectedCategory;

  /// Optional workflow status filter (`null` includes all statuses).
  final IssueStatus? selectedStatus;

  /// Optional max distance radius filter in meters (`null` means any).
  final double? maxDistanceMeters;

  /// Lowest severity shown (`null` means every severity).
  final IssueSeverity? minSeverity;

  /// Reported date window filter.
  final ReportedDateFilter reportedDateFilter;

  /// Sort order for [visibleIssues].
  final IssueSortOption sortBy;

  /// Live text filter applied to issue title, address, and reference code.
  final String searchQuery;

  /// Place autocomplete suggestions inside the search modal.
  final List<LocationOption> locationSuggestions;

  /// Whether place autocomplete search is currently loading.
  final bool isSearchingLocations;

  /// Active OpenFreeMap style (`Standard`, `Simple`, `Night`).
  final ExploreMapLayerStyle mapLayerStyle;

  /// Whether vector map street/landmark labels are rendered.
  final bool showMapLabels;

  /// Whether the 500 m alert radius ring is rendered around [selectedLocation].
  final bool showAlertRadius;

  /// Whether the user switched to the full Nearby Issues vertical list.
  final bool isListView;

  /// Whether map-tap location picking mode is currently active.
  final bool isPickingLocationOnMap;

  /// Monotonic counter triggering smooth map camera recentering on location change.
  final int cameraMoveTick;

  /// Monotonic counter triggering smooth map pan onto [selectedIssueId].
  final int markerFocusTick;

  /// Creates an [ExploreState].
  const ExploreState({
    this.status = ExploreLoadStatus.initial,
    this.errorMessage,
    this.locationStatus,
    this.locationMessage,
    this.locationBannerDismissed = false,
    this.currentPosition,
    this.selectedLocation,
    this.allIssues = const [],
    this.visibleIssues = const [],
    this.selectedIssueId,
    this.selectedCategory = IssueCategory.all,
    this.selectedStatus,
    this.maxDistanceMeters,
    this.minSeverity,
    this.reportedDateFilter = ReportedDateFilter.any,
    this.sortBy = IssueSortOption.nearest,
    this.searchQuery = '',
    this.locationSuggestions = ExploreRepo.curatedLocations,
    this.isSearchingLocations = false,
    this.mapLayerStyle = ExploreMapLayerStyle.standard,
    this.showMapLabels = true,
    this.showAlertRadius = false,
    this.isListView = false,
    this.isPickingLocationOnMap = false,
    this.cameraMoveTick = 0,
    this.markerFocusTick = 0,
  });

  /// Whether the user has set an exploration location or allowed GPS.
  bool get hasSelectedLocation => selectedLocation != null;

  /// Map center coordinate: selected location or Ahmedabad city center.
  LatLng get mapCenter =>
      selectedLocation?.latLng ?? ExploreRepo.ahmedabadCenter;

  /// Returns the currently selected issue if present in [visibleIssues].
  ExploreIssue? get selectedIssue {
    if (visibleIssues.isEmpty) return null;
    final id = selectedIssueId;
    if (id != null) {
      for (final issue in visibleIssues) {
        if (issue.id == id) return issue;
      }
    }
    return visibleIssues.first;
  }

  /// Zero-based index of [selectedIssue] in [visibleIssues], or `0`.
  int get selectedIssueIndex {
    if (visibleIssues.isEmpty) return 0;
    final id = selectedIssueId;
    if (id == null) return 0;
    final index = visibleIssues.indexWhere((issue) => issue.id == id);
    return index >= 0 ? index : 0;
  }

  /// Number of non-default filters currently active in the filter sheet.
  int get activeFilterCount {
    var count = 0;
    if (selectedCategory != IssueCategory.all) count++;
    if (selectedStatus != null) count++;
    if (maxDistanceMeters != null) count++;
    if (minSeverity != null) count++;
    if (reportedDateFilter != ReportedDateFilter.any) count++;
    if (sortBy != IssueSortOption.nearest) count++;
    return count;
  }

  /// Returns an updated copy of [ExploreState].
  ExploreState copyWith({
    ExploreLoadStatus? status,
    Object? errorMessage = _absent,
    Object? locationStatus = _absent,
    Object? locationMessage = _absent,
    bool? locationBannerDismissed,
    Object? currentPosition = _absent,
    Object? selectedLocation = _absent,
    List<ExploreIssue>? allIssues,
    List<ExploreIssue>? visibleIssues,
    Object? selectedIssueId = _absent,
    IssueCategory? selectedCategory,
    Object? selectedStatus = _absent,
    Object? maxDistanceMeters = _absent,
    Object? minSeverity = _absent,
    ReportedDateFilter? reportedDateFilter,
    IssueSortOption? sortBy,
    String? searchQuery,
    List<LocationOption>? locationSuggestions,
    bool? isSearchingLocations,
    ExploreMapLayerStyle? mapLayerStyle,
    bool? showMapLabels,
    bool? showAlertRadius,
    bool? isListView,
    bool? isPickingLocationOnMap,
    int? cameraMoveTick,
    int? markerFocusTick,
  }) {
    return ExploreState(
      status: status ?? this.status,
      errorMessage: identical(errorMessage, _absent)
          ? this.errorMessage
          : errorMessage as String?,
      locationStatus: identical(locationStatus, _absent)
          ? this.locationStatus
          : locationStatus as LocationAccessStatus?,
      locationMessage: identical(locationMessage, _absent)
          ? this.locationMessage
          : locationMessage as String?,
      locationBannerDismissed:
          locationBannerDismissed ?? this.locationBannerDismissed,
      currentPosition: identical(currentPosition, _absent)
          ? this.currentPosition
          : currentPosition as LatLng?,
      selectedLocation: identical(selectedLocation, _absent)
          ? this.selectedLocation
          : selectedLocation as LocationOption?,
      allIssues: allIssues ?? this.allIssues,
      visibleIssues: visibleIssues ?? this.visibleIssues,
      selectedIssueId: identical(selectedIssueId, _absent)
          ? this.selectedIssueId
          : selectedIssueId as String?,
      selectedCategory: selectedCategory ?? this.selectedCategory,
      selectedStatus: identical(selectedStatus, _absent)
          ? this.selectedStatus
          : selectedStatus as IssueStatus?,
      maxDistanceMeters: identical(maxDistanceMeters, _absent)
          ? this.maxDistanceMeters
          : maxDistanceMeters as double?,
      minSeverity: identical(minSeverity, _absent)
          ? this.minSeverity
          : minSeverity as IssueSeverity?,
      reportedDateFilter: reportedDateFilter ?? this.reportedDateFilter,
      sortBy: sortBy ?? this.sortBy,
      searchQuery: searchQuery ?? this.searchQuery,
      locationSuggestions: locationSuggestions ?? this.locationSuggestions,
      isSearchingLocations: isSearchingLocations ?? this.isSearchingLocations,
      mapLayerStyle: mapLayerStyle ?? this.mapLayerStyle,
      showMapLabels: showMapLabels ?? this.showMapLabels,
      showAlertRadius: showAlertRadius ?? this.showAlertRadius,
      isListView: isListView ?? this.isListView,
      isPickingLocationOnMap:
          isPickingLocationOnMap ?? this.isPickingLocationOnMap,
      cameraMoveTick: cameraMoveTick ?? this.cameraMoveTick,
      markerFocusTick: markerFocusTick ?? this.markerFocusTick,
    );
  }

  @override
  List<Object?> get props => [
    status,
    errorMessage,
    locationStatus,
    locationMessage,
    locationBannerDismissed,
    currentPosition,
    selectedLocation,
    allIssues,
    visibleIssues,
    selectedIssueId,
    selectedCategory,
    selectedStatus,
    maxDistanceMeters,
    minSeverity,
    reportedDateFilter,
    sortBy,
    searchQuery,
    locationSuggestions,
    isSearchingLocations,
    mapLayerStyle,
    showMapLabels,
    showAlertRadius,
    isListView,
    isPickingLocationOnMap,
    cameraMoveTick,
    markerFocusTick,
  ];
}
