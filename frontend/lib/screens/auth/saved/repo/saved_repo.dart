import 'package:equatable/equatable.dart';

import 'package:civic_connect/screens/auth/explore/models/explore_models.dart';
import 'package:civic_connect/screens/auth/explore/repo/explore_repo.dart';
import 'package:civic_connect/utils/api/api_base_helper.dart';

/// Saved neighborhood alert subscription shown on [SavedScreen].
class SavedAlertPlace extends Equatable {
  /// Stable identifier.
  final String id;
  final double? latitude, longitude;

  /// Place nickname (e.g., `'Home'`, `'Work'`, `'College'`).
  final String label;

  /// Neighborhood / road description.
  final String areaSubtitle;

  /// Alert radius in meters.
  final int radiusMeters;

  /// Creates a [SavedAlertPlace].
  const SavedAlertPlace({
    required this.id,
    this.latitude,
    this.longitude,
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
  /// Shared API helper for saved-places & follow endpoints.
  final ApiBaseHelper apiHelper;
  SavedRepo(this.apiHelper, {ExploreRepo? exploreRepo});
  Future<List<SavedAlertPlace>> fetchAlertPlaces() async {
    final res = await apiHelper.get('/alert-places');
    return [
      for (final a in res.data['data']['places'])
        SavedAlertPlace(
          id: a['id'],
          label: a['label'],
          areaSubtitle: a['areaSubtitle'],
          radiusMeters: a['radiusMeters'],
          latitude: a['latitude'].toDouble(),
          longitude: a['longitude'].toDouble(),
        ),
    ];
  }

  Future<List<SavedAlertPlace>> addAlertPlace(SavedAlertPlace place) async {
    await apiHelper.post(
      '/alert-places',
      body: {
        'label': place.label,
        'areaSubtitle': place.areaSubtitle,
        'latitude': place.latitude,
        'longitude': place.longitude,
        'radiusMeters': place.radiusMeters,
      },
    );
    return fetchAlertPlaces();
  }

  Future<List<SavedAlertPlace>> removeAlertPlace(String id) async {
    await apiHelper.delete('/alert-places/$id');
    return fetchAlertPlaces();
  }

  Future<List<ExploreIssue>> fetchFollowedIssues() async =>
      (await apiHelper.pages(
        '/users/me/followed-issues',
        'issues',
      )).map(ExploreIssue.fromJson).toList();
  Future<void> unfollow(String id) async {
    await apiHelper.delete('/issues/$id/follow');
  }
}
