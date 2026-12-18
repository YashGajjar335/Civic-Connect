import 'package:latlong2/latlong.dart';

import 'package:civic_connect/screens/auth/explore/models/explore_models.dart';
import 'package:civic_connect/utils/api/api_base_helper.dart';
import 'package:civic_connect/utils/api/api_const.dart';

/// Repository managing nearby civic issues, place autocomplete, and user
/// bookmark/support actions for `ExploreScreen`.
class ExploreRepo {
  static const Distance _geodesic = Distance();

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

  final bool? _useMockOverride;

  /// Whether online Nominatim geocoding should be attempted for place queries.
  final bool enableOnlineGeocoding;

  final DateTime Function() _clock;

  // Maintains local prototype bookmark/support toggles across fetches.
  final Map<String, ({bool isSaved, bool isSupported, int supporterCount})>
  _localOverrides = {};

  /// Creates an [ExploreRepo] backed by [_apiHelper].
  ExploreRepo(
    this._apiHelper, {
    this.geocodingHelper,
    bool? useMockData,
    this.enableOnlineGeocoding = true,
    DateTime Function()? clock,
  }) : _useMockOverride = useMockData,
       _clock = clock ?? DateTime.now;

  bool get _useMockData =>
      _useMockOverride ??
      (_apiHelper.client == null &&
          _apiHelper.baseUrl == ApiConst.placeholderBaseUrl);

  /// Loads civic issues centered near ([latitude], [longitude]) with distances
  /// computed relative to that origin.
  Future<List<ExploreIssue>> fetchIssues({
    required double latitude,
    required double longitude,
  }) async {
    List<ExploreIssue> rawIssues;
    if (_useMockData) {
      rawIssues = _buildMockIssues(latitude, longitude);
    } else {
      final response = await _apiHelper.get(
        ApiConst.issues,
        queryParameters: {
          'lat': latitude.toStringAsFixed(6),
          'lng': longitude.toStringAsFixed(6),
          'limit': '100',
        },
        // Sent with the session token when signed in so the server can mark
        // which issues the resident follows and supports.
        requiresAuth: true,
      );
      final data = ApiConst.authData(response.data);
      final items = data['issues'] is List<dynamic>
          ? data['issues'] as List<dynamic>
          : (response.data is List<dynamic>
                ? response.data as List<dynamic>
                : const []);
      rawIssues = items
          .whereType<Map<String, dynamic>>()
          .map(ExploreIssue.fromJson)
          .toList();
    }

    return rawIssues.map((issue) {
      final savedState = _localOverrides[issue.id];
      final distance = issue.computeDistanceMeters(latitude, longitude);
      return issue.copyWith(
        isSaved: savedState?.isSaved ?? issue.isSaved,
        isSupported: savedState?.isSupported ?? issue.isSupported,
        supporterCount: savedState?.supporterCount ?? issue.supporterCount,
        distanceMeters: distance,
      );
    }).toList();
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

  /// Toggles bookmark status for [issue] and persists it for the session.
  Future<ExploreIssue> toggleBookmark(ExploreIssue issue) async {
    final nextSaved = !issue.isSaved;
    if (!_useMockData) {
      final response = nextSaved
          ? await _apiHelper.post(ApiConst.issueFollow(issue.id))
          : await _apiHelper.delete(ApiConst.issueFollow(issue.id));
      return _mergeServerFlags(issue, response.data) ??
          issue.copyWith(isSaved: nextSaved);
    }
    _localOverrides[issue.id] = (
      isSaved: nextSaved,
      isSupported: issue.isSupported,
      supporterCount: issue.supporterCount,
    );
    return issue.copyWith(isSaved: nextSaved);
  }

  /// Toggles support/confirmation for [issue] and updates the count.
  Future<ExploreIssue> toggleSupport(ExploreIssue issue) async {
    final nextSupported = !issue.isSupported;
    final nextCount = nextSupported
        ? issue.supporterCount + 1
        : (issue.supporterCount > 0 ? issue.supporterCount - 1 : 0);
    if (!_useMockData) {
      final response = nextSupported
          ? await _apiHelper.post(ApiConst.issueSupport(issue.id))
          : await _apiHelper.delete(ApiConst.issueSupport(issue.id));
      return _mergeServerFlags(issue, response.data) ??
          issue.copyWith(
            isSupported: nextSupported,
            supporterCount: nextCount,
          );
    }
    _localOverrides[issue.id] = (
      isSaved: issue.isSaved,
      isSupported: nextSupported,
      supporterCount: nextCount,
    );
    return issue.copyWith(
      isSupported: nextSupported,
      supporterCount: nextCount,
    );
  }

  /// Applies the server's saved/supported flags and supporter count from a
  /// `{ issue: {...} }` response, keeping the locally computed distance.
  ExploreIssue? _mergeServerFlags(ExploreIssue issue, dynamic body) {
    final data = ApiConst.authData(body);
    final raw = data['issue'];
    if (raw is! Map<String, dynamic>) return null;
    final fresh = ExploreIssue.fromJson(raw);
    return issue.copyWith(
      isSaved: fresh.isSaved,
      isSupported: fresh.isSupported,
      supporterCount: fresh.supporterCount,
    );
  }

  List<ExploreIssue> _buildMockIssues(double originLat, double originLng) {
    final now = _clock();
    final ahmedabadDist = _geodesic.as(
      LengthUnit.Meter,
      LatLng(originLat, originLng),
      ahmedabadCenter,
    );
    final suratDist = _geodesic.as(
      LengthUnit.Meter,
      LatLng(originLat, originLng),
      const LatLng(21.1986, 72.7906),
    );

    final ahmedabadIssues = <ExploreIssue>[
      ExploreIssue(
        id: 'ahm-101',
        code: 'CC-3001',
        title: 'Overflowing garbage bin near crossroads',
        description:
            'Municipal bin beside Navrangpura bus stand has overflowed onto the service lane.',
        address: 'CG Road, Navrangpura, Ahmedabad',
        category: IssueCategory.garbage,
        status: IssueStatus.inProgress,
        latitude: 23.0348,
        longitude: 72.5602,
        reportedAt: now.subtract(const Duration(hours: 1)),
        supporterCount: 14,
        isSaved: true,
        history: const [
          IssueHistoryEntry(
            title: 'In progress',
            description: 'AMC sanitation vehicle dispatched for morning clearance.',
            timeLabel: '25 min ago',
            isCurrent: true,
          ),
          IssueHistoryEntry(
            title: 'Reported',
            description: 'Resident submitted a report',
            timeLabel: '1 hr ago',
          ),
        ],
      ),
      ExploreIssue(
        id: 'ahm-102',
        code: 'CC-3002',
        title: 'Deep pothole near Law Garden',
        description:
            'Asphalt depression slowing two-wheeler traffic along the left lane.',
        address: 'Law Garden Road, Ellisbridge, Ahmedabad',
        category: IssueCategory.potholes,
        status: IssueStatus.open,
        latitude: 23.0258,
        longitude: 72.5609,
        reportedAt: now.subtract(const Duration(hours: 2)),
        supporterCount: 19,
        history: const [
          IssueHistoryEntry(
            title: 'Reported',
            description: 'Resident submitted a report',
            timeLabel: '2 hr ago',
            isCurrent: true,
          ),
        ],
      ),
      ExploreIssue(
        id: 'ahm-103',
        code: 'CC-3003',
        title: 'Streetlight out near Vastrapur Lake',
        description:
            'Two consecutive LED poles along the lakefront walkway remain unlit after dusk.',
        address: 'Vastrapur Lake Promenade, Ahmedabad',
        category: IssueCategory.streetLights,
        status: IssueStatus.repairSubmitted,
        latitude: 23.0384,
        longitude: 72.5299,
        reportedAt: now.subtract(const Duration(hours: 3)),
        supporterCount: 8,
        isSaved: true,
        history: const [
          IssueHistoryEntry(
            title: 'Repair submitted',
            description: 'LED driver replaced. Please confirm visibility.',
            timeLabel: '1 hr ago',
            isCurrent: true,
          ),
          IssueHistoryEntry(
            title: 'Reported',
            description: 'Resident submitted a report',
            timeLabel: '3 hr ago',
          ),
        ],
      ),
      ExploreIssue(
        id: 'ahm-104',
        code: 'CC-3004',
        title: 'Water pipeline leakage on 132 Ft Ring Rd',
        description:
            'Clean water leaking continuously from valve chamber near Helmet Circle.',
        address: 'Helmet Circle, Memnagar, Ahmedabad',
        category: IssueCategory.waterLeakage,
        status: IssueStatus.inProgress,
        latitude: 23.0462,
        longitude: 72.5364,
        reportedAt: now.subtract(const Duration(hours: 5)),
        supporterCount: 11,
      ),
      ExploreIssue(
        id: 'ahm-105',
        code: 'CC-3005',
        title: 'Blocked storm drain inlet',
        description:
            'Silt and plastic debris clogging roadside storm grate before subway entry.',
        address: 'Jodhpur Cross Road, Satellite, Ahmedabad',
        category: IssueCategory.drainage,
        status: IssueStatus.open,
        latitude: 23.0268,
        longitude: 72.5184,
        reportedAt: now.subtract(const Duration(hours: 7)),
        supporterCount: 6,
      ),
      ExploreIssue(
        id: 'ahm-106',
        code: 'CC-3006',
        title: 'Flickering junction lighting mast',
        description:
            'High-mast street lighting flickers intermittently near Prahlad Nagar crossroads.',
        address: 'Prahlad Nagar Circle, Ahmedabad',
        category: IssueCategory.lighting,
        status: IssueStatus.open,
        latitude: 23.0124,
        longitude: 72.5112,
        reportedAt: now.subtract(const Duration(days: 1)),
        supporterCount: 9,
      ),
      ExploreIssue(
        id: 'ahm-107',
        code: 'CC-3007',
        title: 'Dumped construction rubble on footpath',
        description:
            'Debris bags blocking pedestrian walkway near Kankaria East gate.',
        address: 'Maninagar East, Ahmedabad',
        category: IssueCategory.garbage,
        status: IssueStatus.open,
        latitude: 22.9968,
        longitude: 72.6024,
        reportedAt: now.subtract(const Duration(days: 2)),
        supporterCount: 5,
      ),
      ExploreIssue(
        id: 'ahm-108',
        code: 'CC-3008',
        title: 'Resurfaced waterlogging patch',
        description:
            'Pothole cluster near Thaltej underpass patched and cleared.',
        address: 'SG Highway, Thaltej, Ahmedabad',
        category: IssueCategory.potholes,
        status: IssueStatus.resolved,
        latitude: 23.0504,
        longitude: 72.5028,
        reportedAt: now.subtract(const Duration(days: 4)),
        supporterCount: 21,
      ),
      ExploreIssue(
        id: 'ahm-109',
        code: 'CC-3009',
        title: 'Scheduled main pipeline flushing',
        description:
            'Low pressure expected in morning supply window along Ashram Road.',
        address: 'Ashram Road, Income Tax, Ahmedabad',
        category: IssueCategory.notice,
        status: IssueStatus.inProgress,
        latitude: 23.0389,
        longitude: 72.5698,
        reportedAt: now.subtract(const Duration(hours: 9)),
        supporterCount: 4,
      ),
    ];

    final suratIssues = <ExploreIssue>[
      ExploreIssue(
        id: 'issue-1042',
        code: 'CC-1042',
        title: 'Overflowing garbage bin',
        description:
            'Municipal bin near the corner junction has been overflowing onto the lane since morning.',
        address: 'Anand Mahal Road, Adajan, Surat',
        category: IssueCategory.garbage,
        status: IssueStatus.inProgress,
        latitude: 21.2016,
        longitude: 72.7924,
        reportedAt: now.subtract(const Duration(hours: 1)),
        supporterCount: 12,
        isSaved: true,
      ),
      ExploreIssue(
        id: 'issue-1039',
        code: 'CC-1039',
        title: 'Streetlight out',
        description: 'The lamp by the garden has been dark for two nights.',
        address: 'LP Savani Road, Adajan, Surat',
        category: IssueCategory.streetLights,
        status: IssueStatus.repairSubmitted,
        latitude: 21.2024,
        longitude: 72.7858,
        reportedAt: now.subtract(const Duration(hours: 2)),
        supporterCount: 7,
        isSaved: true,
      ),
      ExploreIssue(
        id: 'issue-1069',
        code: 'CC-1069',
        title: 'Main water pipeline seepage',
        description:
            'Underground supply joint leakage fixed and roadway resurfaced.',
        address: 'Piplod Cross Road, Surat',
        category: IssueCategory.waterLeakage,
        status: IssueStatus.resolved,
        latitude: 21.1684,
        longitude: 72.7795,
        reportedAt: now.subtract(const Duration(days: 4)),
        supporterCount: 18,
      ),
    ];

    final combined = [...ahmedabadIssues, ...suratIssues];
    if (ahmedabadDist <= 25000 || suratDist <= 25000) {
      return combined;
    }

    return [
      ExploreIssue(
        id: 'remote-1',
        code: 'CC-2101',
        title: 'Corner pothole near transit stop',
        description:
            'Surface break along main approach lane requiring asphalt patching.',
        address: 'Selected area · North junction',
        category: IssueCategory.potholes,
        status: IssueStatus.open,
        latitude: originLat + 0.0024,
        longitude: originLng + 0.0018,
        reportedAt: now.subtract(const Duration(hours: 2)),
        supporterCount: 8,
      ),
      ExploreIssue(
        id: 'remote-2',
        code: 'CC-2102',
        title: 'Uncollected bin along service road',
        description: 'Overflowing community waste container blocking kerb.',
        address: 'Selected area · East market street',
        category: IssueCategory.garbage,
        status: IssueStatus.inProgress,
        latitude: originLat - 0.0016,
        longitude: originLng + 0.0029,
        reportedAt: now.subtract(const Duration(hours: 4)),
        supporterCount: 11,
      ),
      ExploreIssue(
        id: 'remote-3',
        code: 'CC-2103',
        title: 'Water valve seepage',
        description: 'Minor roadside supply valve drip pooling along gutter.',
        address: 'Selected area · West avenue',
        category: IssueCategory.waterLeakage,
        status: IssueStatus.open,
        latitude: originLat + 0.0011,
        longitude: originLng - 0.0034,
        reportedAt: now.subtract(const Duration(hours: 7)),
        supporterCount: 5,
      ),
      ...combined,
    ];
  }
}
