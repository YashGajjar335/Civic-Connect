import 'package:equatable/equatable.dart';

import 'package:civic_connect/screens/auth/explore/models/explore_models.dart';
import 'package:civic_connect/screens/auth/explore/repo/explore_repo.dart';
import 'package:civic_connect/utils/api/api_base_helper.dart';
import 'package:civic_connect/utils/api/api_const.dart';
import 'package:civic_connect/utils/api/api_exceptions.dart';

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

  /// Latitude of the place center, when known.
  final double? latitude;

  /// Longitude of the place center, when known.
  final double? longitude;

  /// Creates a [SavedAlertPlace].
  const SavedAlertPlace({
    required this.id,
    required this.label,
    required this.areaSubtitle,
    this.radiusMeters = 500,
    this.latitude,
    this.longitude,
  });

  /// Parses a place from the REST API.
  factory SavedAlertPlace.fromJson(Map<String, dynamic> json) {
    return SavedAlertPlace(
      id: json['id']?.toString() ?? '',
      label: json['label']?.toString() ?? 'Place',
      areaSubtitle: json['areaSubtitle']?.toString() ?? '',
      radiusMeters: (json['radiusMeters'] as num?)?.toInt() ?? 500,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
    );
  }

  @override
  List<Object?> get props => [
    id,
    label,
    areaSubtitle,
    radiusMeters,
    latitude,
    longitude,
  ];
}

/// Repository managing saved alert locations and followed issues for
/// `SavedScreen`.
class SavedRepo {
  /// Shared API helper for saved-places & follow endpoints.
  final ApiBaseHelper apiHelper;
  final ExploreRepo _exploreRepo;
  final bool? _useMockOverride;

  final List<SavedAlertPlace> _places = [
    const SavedAlertPlace(
      id: 'place-home',
      label: 'Home',
      areaSubtitle: 'Near LP Savani Road',
      radiusMeters: 500,
    ),
  ];

  /// Creates a [SavedRepo].
  SavedRepo(this.apiHelper, {ExploreRepo? exploreRepo, bool? useMockData})
    : _exploreRepo = exploreRepo ?? ExploreRepo(apiHelper),
      _useMockOverride = useMockData;

  bool get _useMockData =>
      _useMockOverride ??
      (apiHelper.client == null &&
          apiHelper.baseUrl == ApiConst.placeholderBaseUrl);

  /// Fetches saved alert locations.
  Future<List<SavedAlertPlace>> fetchAlertPlaces() async {
    if (_useMockData) return List<SavedAlertPlace>.unmodifiable(_places);

    final response = await apiHelper.get(ApiConst.alertPlaces);
    final items = ApiConst.authData(response.data)['places'];
    return [
      if (items is List<dynamic>)
        for (final item in items.whereType<Map<String, dynamic>>())
          SavedAlertPlace.fromJson(item),
    ];
  }

  /// Adds a new alert location subscription.
  ///
  /// With a live backend the place needs coordinates. When [place] has none,
  /// they are looked up from its neighborhood text.
  Future<List<SavedAlertPlace>> addAlertPlace(SavedAlertPlace place) async {
    if (_useMockData) {
      _places.removeWhere((p) => p.id == place.id);
      _places.add(place);
      return List<SavedAlertPlace>.unmodifiable(_places);
    }

    var latitude = place.latitude;
    var longitude = place.longitude;
    if (latitude == null || longitude == null) {
      final matches = await _exploreRepo.searchLocations(place.areaSubtitle);
      if (matches.isEmpty) {
        throw const BadRequestException(
          message:
              'We could not find that place. Try a nearby neighborhood or road.',
        );
      }
      latitude = matches.first.latitude;
      longitude = matches.first.longitude;
    }

    await apiHelper.post(
      ApiConst.alertPlaces,
      body: {
        'label': place.label,
        'areaSubtitle': place.areaSubtitle,
        'latitude': latitude,
        'longitude': longitude,
        'radiusMeters': place.radiusMeters,
      },
    );
    return fetchAlertPlaces();
  }

  /// Removes a saved alert location by [placeId].
  Future<List<SavedAlertPlace>> removeAlertPlace(String placeId) async {
    if (_useMockData) {
      _places.removeWhere((p) => p.id == placeId);
      return List<SavedAlertPlace>.unmodifiable(_places);
    }

    await apiHelper.delete(ApiConst.alertPlace(placeId));
    return fetchAlertPlaces();
  }

  /// Fetches followed/bookmarked civic issues.
  Future<List<ExploreIssue>> fetchFollowedIssues() async {
    if (_useMockData) {
      final all = await _exploreRepo.fetchIssues(
        latitude: ExploreRepo.ahmedabadCenter.latitude,
        longitude: ExploreRepo.ahmedabadCenter.longitude,
      );
      return all.where((issue) => issue.isSaved).toList();
    }

    final response = await apiHelper.get(
      ApiConst.followedIssues,
      queryParameters: {
        'lat': ExploreRepo.ahmedabadCenter.latitude.toStringAsFixed(6),
        'lng': ExploreRepo.ahmedabadCenter.longitude.toStringAsFixed(6),
      },
    );
    final items = ApiConst.authData(response.data)['issues'];
    return [
      if (items is List<dynamic>)
        for (final item in items.whereType<Map<String, dynamic>>())
          ExploreIssue.fromJson(item),
    ];
  }

  /// Stops following [issueId] on the backend.
  Future<void> unfollowIssue(String issueId) async {
    if (_useMockData) return;
    await apiHelper.delete(ApiConst.issueFollow(issueId));
  }
}
