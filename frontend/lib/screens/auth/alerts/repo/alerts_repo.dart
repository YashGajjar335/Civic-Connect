import 'package:equatable/equatable.dart';

import 'package:civic_connect/screens/auth/explore/models/explore_models.dart';
import 'package:civic_connect/utils/api/api_base_helper.dart';
import 'package:civic_connect/utils/api/api_const.dart';

/// Simulated or API-delivered neighborhood alert displayed on [AlertsScreen].
class CivicAlertItem extends Equatable {
  /// Unique alert ID.
  final String id;

  /// Headline (e.g., `'New pothole nearby'`).
  final String title;

  /// Road/locality summary.
  final String locationLabel;

  /// Origin/context + relative timestamp (e.g., `'Near you · 1 hr ago'`).
  final String metaLabel;

  /// Issue category determining icon badge and tint.
  final IssueCategory category;

  /// Whether the resident has already read this alert.
  final bool isRead;

  /// Creates a [CivicAlertItem].
  const CivicAlertItem({
    required this.id,
    required this.title,
    required this.locationLabel,
    required this.metaLabel,
    required this.category,
    this.isRead = false,
  });

  /// Parses an alert from the REST API.
  factory CivicAlertItem.fromJson(Map<String, dynamic> json) {
    final createdAt = DateTime.tryParse(json['createdAt']?.toString() ?? '');
    final source = json['source']?.toString() ?? '';
    final when = createdAt == null ? '' : ExploreIssue.relativeTime(createdAt);
    return CivicAlertItem(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Civic alert',
      locationLabel: json['locationLabel']?.toString() ?? '',
      metaLabel: [source, when].where((p) => p.isNotEmpty).join(' \u00B7 '),
      category: IssueCategory.fromKey(json['category']?.toString()),
      isRead: json['isRead'] == true,
    );
  }

  /// Returns an updated copy.
  CivicAlertItem copyWith({bool? isRead}) {
    return CivicAlertItem(
      id: id,
      title: title,
      locationLabel: locationLabel,
      metaLabel: metaLabel,
      category: category,
      isRead: isRead ?? this.isRead,
    );
  }

  @override
  List<Object?> get props => [
    id,
    title,
    locationLabel,
    metaLabel,
    category,
    isRead,
  ];
}

/// Repository providing alerts for `AlertsScreen`: the live inbox from the API,
/// or local simulated alerts when no backend is configured.
class AlertsRepo {
  /// Shared API helper for inbox endpoints.
  final ApiBaseHelper apiHelper;

  final bool? _useMockOverride;

  /// Creates an [AlertsRepo].
  AlertsRepo(this.apiHelper, {bool? useMockData})
    : _useMockOverride = useMockData;

  bool get _useMockData =>
      _useMockOverride ??
      (apiHelper.client == null &&
          apiHelper.baseUrl == ApiConst.placeholderBaseUrl);

  /// Whether alerts come from the on-device simulation instead of the API.
  bool get isSimulated => _useMockData;

  /// Marks one alert as read on the server.
  Future<void> markRead(String alertId) async {
    if (_useMockData) return;
    await apiHelper.patch(ApiConst.alertRead(alertId));
  }

  /// Marks every alert as read on the server.
  Future<void> markAllRead() async {
    if (_useMockData) return;
    await apiHelper.post(ApiConst.alertsReadAll);
  }

  /// Fetches the resident's alerts, newest first.
  Future<List<CivicAlertItem>> fetchAlerts() async {
    if (!_useMockData) {
      final response = await apiHelper.get(
        ApiConst.alerts,
        queryParameters: {'limit': '100'},
      );
      final items = ApiConst.authData(response.data)['alerts'];
      return [
        if (items is List<dynamic>)
          for (final item in items.whereType<Map<String, dynamic>>())
            CivicAlertItem.fromJson(item),
      ];
    }
    return _mockAlerts();
  }

  /// Local/simulated alerts matching the Civic Connect prototype.
  List<CivicAlertItem> _mockAlerts() {
    return const [
      CivicAlertItem(
        id: 'alert-1',
        title: 'New pothole nearby',
        locationLabel: 'Hazira Road, Adajan',
        metaLabel: 'Near you · 1 hr ago',
        category: IssueCategory.potholes,
        isRead: false,
      ),
      CivicAlertItem(
        id: 'alert-2',
        title: 'Bin cleanup in progress',
        locationLabel: 'Anand Mahal Road, Adajan',
        metaLabel: 'Saved place · Home · 1 hr ago',
        category: IssueCategory.garbage,
        isRead: true,
      ),
      CivicAlertItem(
        id: 'alert-3',
        title: 'Can you check the new lamp?',
        locationLabel: 'LP Savani Road, Adajan',
        metaLabel: 'Following · 2 hr ago',
        category: IssueCategory.streetLights,
        isRead: false,
      ),
    ];
  }
}
