import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:latlong2/latlong.dart';

import 'package:civic_connect/screens/auth/explore/bloc/explore_state.dart';
import 'package:civic_connect/screens/auth/explore/models/explore_models.dart';
import 'package:civic_connect/screens/auth/explore/repo/explore_repo.dart';
import 'package:civic_connect/services/app_permission_service.dart';
import 'package:civic_connect/services/app_telemetry.dart';
import 'package:civic_connect/services/explore_location_service.dart';
import 'package:civic_connect/services/local_session_store.dart';
import 'package:civic_connect/utils/api/api_exceptions.dart';

/// State manager ([Cubit]) governing map location, geolocation permissions,
/// OpenFreeMap layer settings, filtering, and marker/card synchronization for
/// `ExploreScreen`.
class ExploreCubit extends Cubit<ExploreState> {
  final ExploreRepo _repo;
  ExploreRepo get repository => _repo;
  final LocationService _locationService;
  final LocalSessionStore _sessionStore;

  /// Optional email of the signed-in user for saving location preferences.
  final String? userEmail;
  final DateTime Function() _clock;

  /// Creates an [ExploreCubit] backed by [_repo] and [_locationService].
  ExploreCubit(
    this._repo, {
    LocationService? locationService,
    LocalSessionStore? sessionStore,
    this.userEmail,
    DateTime Function()? clock,
  }) : _locationService = locationService ?? const GeolocatorLocationService(),
       _sessionStore = sessionStore ?? LocalSessionStore.instance,
       _clock = clock ?? DateTime.now,
       super(const ExploreState());

  /// Restores saved location for logged-in users or requests GPS location.
  ///
  /// When neither exists yet, keeps `selectedLocation == null` so the user
  /// sets their location explicitly via GPS, search, or tapping the Ahmedabad map.
  Future<void> initialize() async {
    final email = userEmail?.trim();
    if (email != null && email.isNotEmpty) {
      final savedLocation = await _sessionStore.getExploreLocation(
        userEmail: email,
      );
      if (isClosed) return;
      if (savedLocation != null) {
        emit(
          state.copyWith(
            status: ExploreLoadStatus.loading,
            selectedLocation: savedLocation,
            currentPosition: savedLocation.isCurrentLocation
                ? savedLocation.latLng
                : null,
            cameraMoveTick: state.cameraMoveTick + 1,
          ),
        );
        await _loadIssuesForLocation(savedLocation);
        return;
      }
    }

    final locationResult = await _locationService.getCurrentLocation(
      requestPermission: true,
    );
    if (isClosed) return;

    if (locationResult.hasCoordinates) {
      final anchor = LocationOption(
        id: 'current-gps',
        name: 'Current location',
        subtitle:
            '${locationResult.latitude!.toStringAsFixed(4)}, ${locationResult.longitude!.toStringAsFixed(4)}',
        latitude: locationResult.latitude!,
        longitude: locationResult.longitude!,
        isCurrentLocation: true,
      );
      await _persistIfLoggedIn(anchor);
      if (isClosed) return;
      emit(
        state.copyWith(
          status: ExploreLoadStatus.loading,
          selectedLocation: anchor,
          currentPosition: anchor.latLng,
          locationStatus: locationResult.status,
          locationMessage: null,
          cameraMoveTick: state.cameraMoveTick + 1,
        ),
      );
      await _loadIssuesForLocation(anchor);
    } else {
      emit(
        state.copyWith(
          status: ExploreLoadStatus.ready,
          selectedLocation: null,
          allIssues: const [],
          visibleIssues: const [],
          locationStatus: locationResult.status,
          locationMessage: locationResult.message,
        ),
      );
    }
  }

  /// Requests or refreshes current GPS coordinates and recenters the map.
  Future<void> recenterToCurrentLocation({
    bool requestPermission = true,
  }) async {
    final locationResult = await _locationService.getCurrentLocation(
      requestPermission: requestPermission,
    );
    if (isClosed) return;

    if (!locationResult.hasCoordinates) {
      emit(
        state.copyWith(
          locationStatus: locationResult.status,
          locationMessage: locationResult.message,
          locationBannerDismissed: false,
        ),
      );
      return;
    }

    final gpsOption = LocationOption(
      id: 'current-gps',
      name: 'Current location',
      subtitle:
          '${locationResult.latitude!.toStringAsFixed(4)}, ${locationResult.longitude!.toStringAsFixed(4)}',
      latitude: locationResult.latitude!,
      longitude: locationResult.longitude!,
      isCurrentLocation: true,
    );

    await _persistIfLoggedIn(gpsOption);
    if (isClosed) return;

    emit(
      state.copyWith(
        status: ExploreLoadStatus.loading,
        currentPosition: gpsOption.latLng,
        selectedLocation: gpsOption,
        locationStatus: LocationAccessStatus.granted,
        locationMessage: null,
        locationBannerDismissed: false,
        isPickingLocationOnMap: false,
        cameraMoveTick: state.cameraMoveTick + 1,
      ),
    );

    await _loadIssuesForLocation(gpsOption);
  }

  /// Syncs a resolved permission outcome without re-triggering the native prompt.
  void reportLocationPermissionStatus(AppPermissionStatus status) {
    final mapped = switch (status) {
      AppPermissionStatus.granted => LocationAccessStatus.granted,
      AppPermissionStatus.denied => LocationAccessStatus.denied,
      AppPermissionStatus.permanentlyDenied =>
        LocationAccessStatus.deniedForever,
    };
    final message = switch (status) {
      AppPermissionStatus.granted => null,
      AppPermissionStatus.denied =>
        'Location permission denied. Search a neighborhood or tap on the map to set your location.',
      AppPermissionStatus.permanentlyDenied =>
        'Location permission is disabled. Enable it in Settings or choose a place on the map.',
    };
    emit(
      state.copyWith(
        locationStatus: mapped,
        locationMessage: message,
        locationBannerDismissed: status == AppPermissionStatus.granted,
      ),
    );
  }

  /// Opens OS app or location settings after permission denial.
  Future<void> openLocationSettings() async {
    if (state.locationStatus == LocationAccessStatus.serviceDisabled) {
      await _locationService.openLocationSettings();
    } else {
      await _locationService.openAppSettings();
    }
  }

  /// Dismisses the non-blocking location banner for the active session.
  void dismissLocationBanner() {
    emit(state.copyWith(locationBannerDismissed: true));
  }

  /// Retries loading issues around [ExploreState.selectedLocation].
  Future<void> retryLoadIssues() async {
    final anchor = state.selectedLocation;
    if (anchor == null) return;
    await _loadIssuesForLocation(anchor);
  }

  /// Changes the selected area to [location], saves it for signed-in users,
  /// recalculates distances, and reloads nearby issues.
  Future<void> selectLocation(LocationOption location) async {
    await _persistIfLoggedIn(location);
    if (isClosed) return;
    emit(
      state.copyWith(
        status: ExploreLoadStatus.loading,
        selectedLocation: location,
        isPickingLocationOnMap: false,
        errorMessage: null,
        cameraMoveTick: state.cameraMoveTick + 1,
      ),
    );
    await _loadIssuesForLocation(location);
  }

  /// Sets a manually tapped/long-pressed map coordinate as the active location.
  Future<void> selectCustomMapPoint(LatLng point) async {
    final location = LocationOption(
      id: 'pinned-${point.latitude.toStringAsFixed(4)}-${point.longitude.toStringAsFixed(4)}',
      name: 'Pinned location',
      subtitle:
          '${point.latitude.toStringAsFixed(4)}, ${point.longitude.toStringAsFixed(4)}',
      latitude: point.latitude,
      longitude: point.longitude,
    );
    await selectLocation(location);
  }

  /// Toggles interactive map-tap location selection mode.
  void setMapPickingMode(bool enabled) {
    emit(state.copyWith(isPickingLocationOnMap: enabled));
  }

  /// Searches curated and OpenStreetMap places matching [query].
  Future<void> searchPlaces(String query) async {
    emit(state.copyWith(isSearchingLocations: true));
    final results = await _repo.searchLocations(query);
    if (isClosed) return;
    emit(
      state.copyWith(locationSuggestions: results, isSearchingLocations: false),
    );
  }

  /// Selects a quick category chip and synchronizes markers & cards.
  void selectCategory(IssueCategory category) {
    final nextState = state.copyWith(selectedCategory: category);
    _emitFiltered(nextState, focusCameraOnSelected: true);
  }

  /// Applies multi-criteria filters from the Filter & Sort bottom sheet.
  void applyFilters({
    required IssueCategory category,
    required IssueStatus? status,
    required double? maxDistanceMeters,
    required ReportedDateFilter reportedDateFilter,
    required IssueSortOption sortBy,
    IssueSeverity? minSeverity,
  }) {
    final nextState = state.copyWith(
      selectedCategory: category,
      selectedStatus: status,
      maxDistanceMeters: maxDistanceMeters,
      minSeverity: minSeverity,
      reportedDateFilter: reportedDateFilter,
      sortBy: sortBy,
    );
    _emitFiltered(nextState, focusCameraOnSelected: true);
  }

  /// Resets all Explore filters and sorting back to defaults.
  void resetFilters() {
    final nextState = state.copyWith(
      selectedCategory: IssueCategory.all,
      selectedStatus: null,
      maxDistanceMeters: null,
      minSeverity: null,
      reportedDateFilter: ReportedDateFilter.any,
      sortBy: IssueSortOption.nearest,
      searchQuery: '',
    );
    _emitFiltered(nextState, focusCameraOnSelected: true);
  }

  /// Filters visible issues by search text in title, address, code, or type.
  void updateSearchQuery(String query) {
    final nextState = state.copyWith(searchQuery: query);
    _emitFiltered(nextState, focusCameraOnSelected: true);
  }

  /// Synchronizes the active issue from either a marker tap or card swipe.
  void selectIssue(String issueId, {bool panMap = true}) {
    if (state.selectedIssueId == issueId && !panMap) return;
    emit(
      state.copyWith(
        selectedIssueId: issueId,
        markerFocusTick: panMap
            ? state.markerFocusTick + 1
            : state.markerFocusTick,
      ),
    );
  }

  /// Toggles bookmark state on an issue via [ExploreRepo].
  Future<void> toggleBookmark(String issueId) async {
    final existing = state.allIssues.where((i) => i.id == issueId).firstOrNull;
    if (existing == null) return;

    try {
      final updated = await _repo.toggleBookmark(existing);
      if (!isClosed) _replaceIssue(updated);
    } catch (_) {
      if (!isClosed) {
        emit(
          state.copyWith(
            status: ExploreLoadStatus.failure,
            errorMessage: 'Could not sync the change. Retry.',
          ),
        );
      }
    }
  }

  /// Toggles citizen support count on an issue via [ExploreRepo].
  Future<void> toggleSupport(String issueId) async {
    final existing = state.allIssues.where((i) => i.id == issueId).firstOrNull;
    if (existing == null) return;

    try {
      final updated = await _repo.toggleSupport(existing);
      if (!isClosed) _replaceIssue(updated);
    } catch (_) {
      if (!isClosed) {
        emit(
          state.copyWith(
            status: ExploreLoadStatus.failure,
            errorMessage: 'Could not sync the change. Retry.',
          ),
        );
      }
    }
  }

  /// Updates OpenFreeMap style, label visibility, and alert radius ring.
  void updateMapLayers({
    ExploreMapLayerStyle? mapLayerStyle,
    bool? showMapLabels,
    bool? showAlertRadius,
  }) {
    emit(
      state.copyWith(
        mapLayerStyle: mapLayerStyle ?? state.mapLayerStyle,
        showMapLabels: showMapLabels ?? state.showMapLabels,
        showAlertRadius: showAlertRadius ?? state.showAlertRadius,
      ),
    );
  }

  /// Toggles between the interactive map view and the Nearby Issues list.
  void toggleListView([bool? forceList]) {
    emit(state.copyWith(isListView: forceList ?? !state.isListView));
  }

  Future<void> _persistIfLoggedIn(LocationOption location) async {
    final email = userEmail?.trim();
    if (email == null || email.isEmpty) return;
    await _sessionStore.saveExploreLocation(
      userEmail: email,
      location: location,
    );
  }

  Future<void> _loadIssuesForLocation(LocationOption anchor) async {
    try {
      final issues = await _repo.fetchIssues(
        latitude: anchor.latitude,
        longitude: anchor.longitude,
      );
      if (isClosed) return;

      final nextState = state.copyWith(
        status: ExploreLoadStatus.ready,
        errorMessage: null,
        allIssues: issues,
      );
      _emitFiltered(nextState, focusCameraOnSelected: false);
    } on ApiException catch (e) {
      if (!isClosed) {
        emit(
          state.copyWith(
            status: ExploreLoadStatus.failure,
            errorMessage: e.message,
          ),
        );
      }
    } catch (error, stackTrace) {
      unawaited(
        AppTelemetry.recordError(
          error,
          stackTrace,
          reason: 'Unexpected Explore issues failure',
        ),
      );
      if (!isClosed) {
        emit(
          state.copyWith(
            status: ExploreLoadStatus.failure,
            errorMessage: 'Unable to load nearby civic issues right now.',
          ),
        );
      }
    }
  }

  Future<void> loadDetail(String id) async {
    final issue = await _repo.detail(id);
    if (!isClosed) emit(state.copyWith(allIssues: [issue]));
  }

  Future<void> refreshVote(String id) async {
    final before = state.allIssues.where((i) => i.id == id).firstOrNull;
    if (before == null) return;
    final updated = await _repo.detail(id);
    if (isClosed) return;
    final current = state.allIssues.where((i) => i.id == id).firstOrNull;
    if (identical(current, before)) {
      _replaceIssue(updated.copyWith(distanceMeters: before.distanceMeters));
    }
  }

  Future<void> updateIssue(
    ExploreIssue issue,
    Map<String, dynamic> fields, {
    bool officer = false,
  }) async {
    final updated = await _repo.update(issue, fields, officer: officer);
    if (!isClosed) _replaceIssue(updated);
  }

  void _replaceIssue(ExploreIssue updated) {
    final nextAll = state.allIssues
        .map((item) => item.id == updated.id ? updated : item)
        .toList();
    final nextState = state.copyWith(allIssues: nextAll);
    _emitFiltered(nextState, focusCameraOnSelected: false);
  }

  void _emitFiltered(
    ExploreState baseState, {
    required bool focusCameraOnSelected,
  }) {
    final filtered = _computeVisibleIssues(baseState);
    final preservedId =
        baseState.selectedIssueId != null &&
            filtered.any((i) => i.id == baseState.selectedIssueId)
        ? baseState.selectedIssueId
        : (filtered.isNotEmpty ? filtered.first.id : null);

    emit(
      baseState.copyWith(
        visibleIssues: filtered,
        selectedIssueId: preservedId,
        markerFocusTick: focusCameraOnSelected && preservedId != null
            ? baseState.markerFocusTick + 1
            : baseState.markerFocusTick,
      ),
    );
  }

  List<ExploreIssue> _computeVisibleIssues(ExploreState s) {
    final now = _clock();
    final q = s.searchQuery.trim().toLowerCase();
    final maxAge = s.reportedDateFilter.maxAge;

    final list = s.allIssues.where((issue) {
      if (s.selectedCategory != IssueCategory.all &&
          issue.category != s.selectedCategory) {
        return false;
      }
      if (s.selectedStatus != null && issue.status != s.selectedStatus) {
        return false;
      }
      if (s.maxDistanceMeters != null &&
          issue.distanceMeters > s.maxDistanceMeters!) {
        return false;
      }
      if (maxAge != null && now.difference(issue.reportedAt) > maxAge) {
        return false;
      }
      if (s.minSeverity != null &&
          issue.severity.index < s.minSeverity!.index) {
        return false;
      }
      if (q.isNotEmpty) {
        final haystack =
            '${issue.title} ${issue.address} ${issue.code} ${issue.category.label}'
                .toLowerCase();
        if (!haystack.contains(q)) {
          return false;
        }
      }
      return true;
    }).toList();

    switch (s.sortBy) {
      case IssueSortOption.nearest:
        list.sort((a, b) => a.distanceMeters.compareTo(b.distanceMeters));
      case IssueSortOption.newest:
        list.sort((a, b) => b.reportedAt.compareTo(a.reportedAt));
      case IssueSortOption.mostRelevant:
        // Matches the backend's relevant sort: one severity level outweighs
        // 30 supporters, and an unverified critical ranks as high.
        int rank(ExploreIssue i) =>
            i.severity == IssueSeverity.critical && !i.severityVerified
            ? IssueSeverity.high.index
            : i.severity.index;
        int score(ExploreIssue i) =>
            rank(i) * 3000 +
            i.supporterCount * 100 -
            (i.distanceMeters / 50).round();
        list.sort((a, b) => score(b).compareTo(score(a)));
    }

    return list;
  }
}
