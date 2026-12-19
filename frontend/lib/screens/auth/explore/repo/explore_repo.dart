import 'package:latlong2/latlong.dart';

import 'package:civic_connect/screens/auth/explore/models/explore_models.dart';
import 'package:civic_connect/utils/api/api_base_helper.dart';
import 'package:civic_connect/utils/api/api_const.dart';

/// Repository managing nearby civic issues, place autocomplete, and user
/// bookmark/support actions for `ExploreScreen`.
class ExploreRepo {
  /// Default OpenFreeMap city center (Ahmedabad, Gujarat) shown before the
  /// user sets a specific location.
  static const LatLng ahmedabadCenter = LatLng(23.0225, 72.5714);

  /// Curated civic areas used for instant offline/prototype place autocomplete.
  static const List<LocationOption> curatedLocations = [
    LocationOption(
      id: 'ahmedabad-navrangpura',
      name: 'Navrangpura, Ahmedabad',
      subtitle: 'University & CG Road Corridor, Ahmedabad',
      latitude: 23.0365,
      longitude: 72.5611,
    ),
    LocationOption(
      id: 'ahmedabad-cg-road',
      name: 'CG Road, Ahmedabad',
      subtitle: 'Mithakhali & Panchvati Circle, Ahmedabad',
      latitude: 23.0273,
      longitude: 72.5597,
    ),
    LocationOption(
      id: 'ahmedabad-vastrapur',
      name: 'Vastrapur, Ahmedabad',
      subtitle: 'Vastrapur Lake & IIM Road, Ahmedabad',
      latitude: 23.0387,
      longitude: 72.5293,
    ),
    LocationOption(
      id: 'ahmedabad-satellite',
      name: 'Satellite, Ahmedabad',
      subtitle: 'Jodhpur Cross Road, Ahmedabad',
      latitude: 23.0262,
      longitude: 72.5177,
    ),
    LocationOption(
      id: 'ahmedabad-prahlad-nagar',
      name: 'Prahlad Nagar, Ahmedabad',
      subtitle: '100 Feet Anand Nagar Road, Ahmedabad',
      latitude: 23.0120,
      longitude: 72.5108,
    ),
    LocationOption(
      id: 'ahmedabad-maninagar',
      name: 'Maninagar, Ahmedabad',
      subtitle: 'Kankaria Lakefront Road, Ahmedabad',
      latitude: 22.9962,
      longitude: 72.6030,
    ),
    LocationOption(
      id: 'ahmedabad-sg-highway',
      name: 'SG Highway, Ahmedabad',
      subtitle: 'Thaltej Cross Road, Ahmedabad',
      latitude: 23.0499,
      longitude: 72.5023,
    ),
    LocationOption(
      id: 'surat-adajan',
      name: 'Adajan, Surat',
      subtitle: 'LP Savani & Anand Mahal Road, Surat',
      latitude: 21.1986,
      longitude: 72.7906,
    ),
    LocationOption(
      id: 'surat-piplod',
      name: 'Piplod, Surat',
      subtitle: 'Dumas Road corridor, Surat',
      latitude: 21.1680,
      longitude: 72.7790,
    ),
  ];

  final ApiBaseHelper _apiHelper;

  /// Optional dedicated helper for OpenStreetMap Nominatim autocomplete requests.
  final ApiBaseHelper? geocodingHelper;

  /// Whether online Nominatim geocoding should be attempted for place queries.
  final bool enableOnlineGeocoding;

  /// Creates an [ExploreRepo] backed by [_apiHelper].
  ExploreRepo(
    this._apiHelper, {
    this.geocodingHelper,
    this.enableOnlineGeocoding = true,
  });

  /// Loads civic issues centered near ([latitude], [longitude]) with distances
  /// computed relative to that origin.
  Future<List<ExploreIssue>> fetchIssues({
    required double latitude,
    required double longitude,
  }) async {
    final rows = await _apiHelper.pages(
      ApiConst.issues,
      'issues',
      query: {'lat': latitude, 'lng': longitude},
    );
    return rows
        .map(ExploreIssue.fromJson)
        .map(
          (issue) => issue.copyWith(
            distanceMeters: issue.computeDistanceMeters(latitude, longitude),
          ),
        )
        .toList();
  }

  /// Searches curated civic areas and optionally OpenStreetMap Nominatim
  /// autocomplete for matching places.
  Future<List<LocationOption>> searchLocations(String query) async {
    final trimmed = query.trim();
    final lower = trimmed.toLowerCase();
    final localMatches = curatedLocations
        .where(
          (loc) =>
              lower.isEmpty ||
              loc.name.toLowerCase().contains(lower) ||
              loc.subtitle.toLowerCase().contains(lower),
        )
        .toList();

    if (!enableOnlineGeocoding || trimmed.length < 3) {
      return localMatches;
    }

    try {
      final helper =
          geocodingHelper ??
          ApiBaseHelper(
            baseUrl: 'https://nominatim.openstreetmap.org',
            timeout: const Duration(seconds: 6),
          );
      final response = await helper.get(
        '/search',
        requiresAuth: false,
        headers: const {'User-Agent': 'CivicConnectApp/1.0'},
        queryParameters: {
          'q': trimmed,
          'format': 'jsonv2',
          'limit': '5',
          'addressdetails': '1',
        },
      );
      final data = response.data;
      if (data is! List) return localMatches;

      final remote = <LocationOption>[];
      for (var i = 0; i < data.length; i++) {
        final item = data[i];
        if (item is! Map<String, dynamic>) continue;
        final lat = double.tryParse(item['lat']?.toString() ?? '');
        final lon = double.tryParse(item['lon']?.toString() ?? '');
        final displayName = item['display_name']?.toString() ?? '';
        if (lat == null || lon == null || displayName.isEmpty) continue;
        final parts = displayName.split(',').map((s) => s.trim()).toList();
        final shortName = parts.take(2).join(', ');
        final subtitle = parts.length > 2
            ? parts.skip(2).take(3).join(', ')
            : displayName;
        remote.add(
          LocationOption(
            id: 'osm-${item['place_id'] ?? i}',
            name: shortName,
            subtitle: subtitle,
            latitude: lat,
            longitude: lon,
          ),
        );
      }

      return [...localMatches, ...remote];
    } catch (_) {
      return localMatches;
    }
  }

  Future<ExploreIssue> detail(String id) async {
    final response = await _apiHelper.get('/issues/$id');
    return ExploreIssue.fromJson(ApiConst.authData(response.data)['issue']);
  }

  Future<Map<String, dynamic>> community(
    String id,
    String order,
    int page,
  ) async {
    final response = await _apiHelper.get(
      '/issues/$id/community',
      queryParameters: {'page': page, 'sort': order},
    );
    final data = ApiConst.authData(response.data);
    if (data['comments'] is! List) {
      throw const FormatException('Community unavailable');
    }
    return data;
  }

  Future<void> addEntry(
    String id,
    String text,
    String? imageUrl, {
    required bool update,
  }) async {
    await _apiHelper.post(
      '/issues/$id/${update ? 'updates' : 'comments'}',
      body: {'text': text, 'imageUrl': ?imageUrl},
    );
  }

  Future<void> rate(String id, Set<String> choices) async {
    await _apiHelper.put(
      '/issues/$id/impact',
      body: {'choices': choices.toList()},
    );
  }

  Future<void> react(String id, String comment, {bool? like}) async {
    final path = '/issues/$id/comments/$comment';
    if (like == true) {
      await _apiHelper.put('$path/like', body: {});
    } else {
      await _apiHelper.delete(like == false ? '$path/like' : path);
    }
  }

  Future<ExploreIssue> update(
    ExploreIssue issue,
    Map<String, dynamic> body, {
    required bool officer,
  }) async {
    final path = '/issues/${issue.id}';
    final response = officer
        ? await _apiHelper.patch('$path/status', body: body)
        : body['reopen'] == true
        ? await _apiHelper.post(
            '$path/reopen',
            body: Map<String, dynamic>.of(body)..remove('reopen'),
          )
        : await _apiHelper.put('$path/observation', body: body);
    return ExploreIssue.fromJson(
      ApiConst.authData(response.data)['issue'],
    ).copyWith(distanceMeters: issue.distanceMeters);
  }

  Future<ExploreIssue> _toggle(
    ExploreIssue issue,
    String action,
    bool active,
  ) async {
    final path = '/issues/${issue.id}/$action';
    final res = active
        ? await _apiHelper.delete(path)
        : await _apiHelper.post(path);
    return ExploreIssue.fromJson(
      ApiConst.authData(res.data)['issue'],
    ).copyWith(distanceMeters: issue.distanceMeters);
  }

  /// Toggles bookmark status for [issue] via the API.
  Future<ExploreIssue> toggleBookmark(ExploreIssue issue) =>
      _toggle(issue, 'follow', issue.isSaved);

  /// Toggles support/confirmation for [issue] via the API.
  Future<ExploreIssue> toggleSupport(ExploreIssue issue) =>
      _toggle(issue, 'support', issue.isSupported);
}
