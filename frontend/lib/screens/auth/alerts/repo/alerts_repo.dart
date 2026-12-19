import 'package:civic_connect/utils/api/api_exceptions.dart';
import 'package:equatable/equatable.dart';

import 'package:civic_connect/screens/auth/explore/models/explore_models.dart';
import 'package:civic_connect/utils/api/api_base_helper.dart';

/// Simulated or API-delivered neighborhood alert displayed on [AlertsScreen].
class CivicAlertItem extends Equatable {
  /// Unique alert ID.
  final String id;
  final String issueId;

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
    this.issueId = '',
    required this.title,
    required this.locationLabel,
    required this.metaLabel,
    required this.category,
    this.isRead = false,
  });

  /// Returns an updated copy.
  CivicAlertItem copyWith({bool? isRead}) {
    return CivicAlertItem(
      id: id,
      issueId: issueId,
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

/// Repository providing server alerts for `AlertsScreen`.
class AlertsRepo {
  /// Shared API helper for inbox endpoints.
  final ApiBaseHelper apiHelper;

  /// Creates an [AlertsRepo].
  AlertsRepo(this.apiHelper);

  bool quiet = false;
  Future<List<CivicAlertItem>> fetchAlerts() async {
    final rows = await apiHelper.pages('/alerts', 'alerts');
    try {
      final prefs = await apiHelper.get('/users/me/alert-settings');
      quiet = prefs.data['data']['digest'] == true;
    } on NotFoundException {
      quiet = false;
    }
    return [
      for (final a in rows)
        CivicAlertItem(
          id: a['id'],
          issueId: a['issueId'],
          title: a['title'],
          locationLabel: a['locationLabel'],
          metaLabel:
              "${a['source']} · ${DateTime.parse(a['createdAt']).toLocal().toString().substring(0, 16)}",
          category: IssueCategory.fromKey(a['category']),
          isRead: a['isRead'],
        ),
    ];
  }

  Future<void> read(String id) async {
    await apiHelper.patch('/alerts/$id/read');
  }

  Future<void> readAll() async {
    await apiHelper.post('/alerts/read-all');
  }
}
