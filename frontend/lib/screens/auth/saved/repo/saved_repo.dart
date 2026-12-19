import 'package:equatable/equatable.dart';

import 'package:civic_connect/screens/auth/explore/models/explore_models.dart';
import 'package:civic_connect/screens/auth/explore/repo/explore_repo.dart';
import 'package:civic_connect/utils/api/api_base_helper.dart';

/// Saved neighborhood alert subscription shown on [SavedScreen].
class SavedAlertPlace extends Equatable {
  /// Stable identifier.
  final String id;

  /// Place nickname (e.g., `'Home'`, `'Work'`, `'College'`).
  final String label;

  /// Neighborhood / road description.
  final String areaSubtitle;

  /// Alert radius in meters.
  final int radiusMeters;

  /// Creates a [SavedAlertPlace].
  const SavedAlertPlace({
    required this.id,
    required this.label,
    required this.areaSubtitle,
    this.radiusMeters = 500,
  });

  @override
  List<Object?> get props => [id, label, areaSubtitle, radiusMeters];
}

/// Repository managing saved alert locations and followed issues for
/// `SavedScreen`.
class SavedRepo {
  /// Shared API helper for future saved-places & follow endpoints.
  final ApiBaseHelper apiHelper;
  final ExploreRepo _exploreRepo;

  final List<SavedAlertPlace> _places = [
    const SavedAlertPlace(
      id: 'place-home',
      label: 'Home',
      areaSubtitle: 'Near LP Savani Road',
      radiusMeters: 500,
    ),
  ];

  /// Creates a [SavedRepo].
  SavedRepo(this.apiHelper, {ExploreRepo? exploreRepo})
    : _exploreRepo = exploreRepo ?? ExploreRepo(apiHelper);

  /// Fetches saved alert locations.
  Future<List<SavedAlertPlace>> fetchAlertPlaces() async =>
      List<SavedAlertPlace>.unmodifiable(_places);

  /// Adds a new alert location subscription.
  Future<List<SavedAlertPlace>> addAlertPlace(SavedAlertPlace place) async {
    _places.removeWhere((p) => p.id == place.id);
    _places.add(place);
    return List<SavedAlertPlace>.unmodifiable(_places);
  }

  /// Removes a saved alert location by [placeId].
  Future<List<SavedAlertPlace>> removeAlertPlace(String placeId) async {
    _places.removeWhere((p) => p.id == placeId);
    return List<SavedAlertPlace>.unmodifiable(_places);
  }

  /// Fetches followed/bookmarked civic issues.
  Future<List<ExploreIssue>> fetchFollowedIssues() async {
    final all = await _exploreRepo.fetchIssues(
      latitude: ExploreRepo.ahmedabadCenter.latitude,
      longitude: ExploreRepo.ahmedabadCenter.longitude,
    );
    return all.where((issue) => issue.isSaved).toList();
  }
}
