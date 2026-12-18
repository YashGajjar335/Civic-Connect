import 'package:equatable/equatable.dart';

import 'package:civic_connect/screens/auth/explore/models/explore_models.dart';
import 'package:civic_connect/utils/api/api_base_helper.dart';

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

/// Repository providing local/simulated alerts for `AlertsScreen`.
class AlertsRepo {
  /// Shared API helper for future inbox endpoints.
  final ApiBaseHelper apiHelper;

  /// Creates an [AlertsRepo].
  AlertsRepo(this.apiHelper);

  /// Fetches local/simulated alerts matching the Civic Connect prototype.
  Future<List<CivicAlertItem>> fetchAlerts() async {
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
