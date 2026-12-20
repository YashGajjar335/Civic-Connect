import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import 'package:civic_connect/res/res_colors.dart';
import 'package:civic_connect/utils/api/api_const.dart';

String? _evidenceUrl(String? value) {
  if (value == null) return null;
  final uri = Uri.tryParse(value);
  final api = Uri.parse(ApiConst.baseUrl);
  if (uri == null || !['https', 'http'].contains(uri.scheme)) return null;
  if (uri.scheme == 'http' &&
      api.scheme == 'https' &&
      uri.host == api.host &&
      !uri.hasPort) {
    return uri.replace(scheme: 'https').toString();
  }
  return value;
}

/// Civic issue categories surfaced as map markers and filter chips.
enum IssueCategory {
  all(
    label: 'All issues',
    icon: Icons.grid_view_rounded,
    color: ResColors.primary,
  ),
  potholes(
    label: 'Potholes',
    icon: Icons.warning_amber_rounded,
    color: ResColors.categoryPothole,
  ),
  garbage(
    label: 'Garbage',
    icon: Icons.delete_outline,
    color: ResColors.categoryGarbage,
  ),
  waterLeakage(
    label: 'Water Leakage',
    icon: Icons.water_drop_outlined,
    color: ResColors.categoryWaterLeak,
  ),
  streetLights(
    label: 'Street Lights',
    icon: Icons.lightbulb_outline,
    color: ResColors.categoryStreetlight,
  ),
  lighting(
    label: 'Lighting',
    icon: Icons.bolt_rounded,
    color: ResColors.statusInProgressAccent,
  ),
  drainage(
    label: 'Drainage',
    icon: Icons.waves_rounded,
    color: ResColors.categoryDrainage,
  ),
  tree(label: 'Tree', icon: Icons.park_outlined, color: Colors.green),
  other(label: 'Other', icon: Icons.place_outlined, color: Colors.blueGrey),
  notice(
    label: 'Notices',
    icon: Icons.campaign_outlined,
    color: ResColors.categoryNotice,
  );

  /// Display title rendered on filter chips and detail headers.
  final String label;

  /// Vector icon rendered inside markers, chips, and thumbnails.
  final IconData icon;

  /// Signature marker/accent color from the Civic Connect design palette.
  final Color color;

  const IssueCategory({
    required this.label,
    required this.icon,
    required this.color,
  });

  /// Parses an API category key, defaulting safely to [IssueCategory.potholes].
  static IssueCategory fromKey(String? raw) {
    final value = raw?.trim().toLowerCase() ?? '';
    return switch (value) {
      'pothole' || 'potholes' => IssueCategory.potholes,
      'garbage' || 'waste' => IssueCategory.garbage,
      'water' || 'water_leak' || 'water_leakage' => IssueCategory.waterLeakage,
      'streetlight' ||
      'street_lights' ||
      'streetlights' => IssueCategory.streetLights,
      'lighting' || 'lightning' || 'power' => IssueCategory.lighting,
      'drainage' || 'drain' => IssueCategory.drainage,
      'tree' => IssueCategory.tree,
      'other' => IssueCategory.other,
      'notice' || 'notices' => IssueCategory.notice,
      _ => IssueCategory.potholes,
    };
  }
}

/// Lifecycle statuses supported by issue badges and filters.
enum IssueStatus {
  open(
    label: 'Open',
    accentColor: ResColors.statusReportedAccent,
    textColor: ResColors.statusReportedText,
    backgroundColor: ResColors.statusReportedBg,
  ),
  inProgress(
    label: 'In Progress',
    accentColor: ResColors.statusInProgressAccent,
    textColor: ResColors.statusInProgressText,
    backgroundColor: ResColors.statusInProgressBg,
  ),
  repairSubmitted(
    label: 'Repair submitted',
    accentColor: ResColors.statusRepairAccent,
    textColor: ResColors.statusRepairText,
    backgroundColor: ResColors.statusRepairBg,
  ),
  resolved(
    label: 'Resolved',
    accentColor: ResColors.statusResolvedAccent,
    textColor: ResColors.statusResolvedText,
    backgroundColor: ResColors.statusResolvedBg,
  ),
  unconfirmed(
    label: 'Unconfirmed',
    accentColor: ResColors.statusRepairAccent,
    textColor: ResColors.statusRepairText,
    backgroundColor: ResColors.statusRepairBg,
  ),
  disputed(
    label: 'Disputed',
    accentColor: ResColors.categoryDrainage,
    textColor: ResColors.ink,
    backgroundColor: ResColors.infoCardBg,
  );

  /// User-facing status badge label.
  final String label;

  /// Leading status dot color.
  final Color accentColor;

  /// Badge text color.
  final Color textColor;

  /// Soft pill fill color.
  final Color backgroundColor;

  const IssueStatus({
    required this.label,
    required this.accentColor,
    required this.textColor,
    required this.backgroundColor,
  });

  /// Parses an API status string into an [IssueStatus].
  static IssueStatus fromKey(String? raw) {
    final value = raw?.trim().toLowerCase() ?? '';
    return switch (value) {
      'open' || 'reported' => IssueStatus.open,
      'in_progress' || 'in progress' => IssueStatus.inProgress,
      'repair_submitted' || 'repair submitted' => IssueStatus.repairSubmitted,
      'resolved' => IssueStatus.resolved,
      'unconfirmed' => IssueStatus.unconfirmed,
      'disputed' => IssueStatus.disputed,
      _ => IssueStatus.open,
    };
  }
}

/// How serious an issue is. Shown as a badge and as a ring on map pins.
enum IssueSeverity {
  low(
    key: 'low',
    label: 'Low',
    accentColor: ResColors.severityLowAccent,
    textColor: ResColors.severityLowText,
    backgroundColor: ResColors.severityLowBg,
  ),
  moderate(
    key: 'moderate',
    label: 'Moderate',
    accentColor: ResColors.severityModerateAccent,
    textColor: ResColors.severityModerateText,
    backgroundColor: ResColors.severityModerateBg,
  ),
  high(
    key: 'high',
    label: 'High',
    accentColor: ResColors.severityHighAccent,
    textColor: ResColors.severityHighText,
    backgroundColor: ResColors.severityHighBg,
  ),
  critical(
    key: 'critical',
    label: 'Critical',
    accentColor: ResColors.severityCriticalAccent,
    textColor: ResColors.severityCriticalText,
    backgroundColor: ResColors.severityCriticalBg,
  );

  /// Value sent to and received from the API.
  final String key;

  /// User-facing label.
  final String label;

  /// Pin ring and dot color.
  final Color accentColor;

  /// Badge text color.
  final Color textColor;

  /// Soft badge fill color.
  final Color backgroundColor;

  const IssueSeverity({
    required this.key,
    required this.label,
    required this.accentColor,
    required this.textColor,
    required this.backgroundColor,
  });

  /// Parses an API severity, defaulting to [IssueSeverity.moderate].
  static IssueSeverity fromKey(String? raw) {
    final value = raw?.trim().toLowerCase();
    return IssueSeverity.values.firstWhere(
      (s) => s.key == value,
      orElse: () => IssueSeverity.moderate,
    );
  }
}

/// How far a report can be trusted, as worked out by the backend.
enum IssueCredibility {
  unverified('Unverified', Icons.help_outline),
  communityVerified('Community verified', Icons.groups_outlined),
  authorityVerified('Authority verified', Icons.verified_outlined),
  needsReview('Needs review', Icons.flag_outlined),
  disputed('Disputed', Icons.report_outlined);

  /// User-facing label.
  final String label;

  /// Icon shown next to [label].
  final IconData icon;

  const IssueCredibility(this.label, this.icon);

  /// Parses an API credibility value, defaulting to [unverified].
  static IssueCredibility fromKey(String? raw) {
    return switch (raw) {
      'community_verified' => IssueCredibility.communityVerified,
      'authority_verified' => IssueCredibility.authorityVerified,
      'needs_review' => IssueCredibility.needsReview,
      'disputed' => IssueCredibility.disputed,
      _ => IssueCredibility.unverified,
    };
  }
}

/// Reported recency filter options inside the Explore filter sheet.
enum ReportedDateFilter {
  any(label: 'Any time', maxAge: null),
  last24Hours(label: 'Last 24 hr', maxAge: Duration(hours: 24)),
  last7Days(label: 'Last 7 days', maxAge: Duration(days: 7)),
  last30Days(label: 'Last 30 days', maxAge: Duration(days: 30));

  /// Chip display text.
  final String label;

  /// Maximum issue age allowed when selected; `null` includes all dates.
  final Duration? maxAge;

  const ReportedDateFilter({required this.label, required this.maxAge});
}

/// Sort modes for nearby civic issues.
enum IssueSortOption {
  nearest('Nearest'),
  newest('Newest'),
  mostRelevant('Most relevant');

  /// Display title rendered inside the filter sheet.
  final String label;

  const IssueSortOption(this.label);
}

/// Available OpenFreeMap vector map styles matching the Map layers sheet.
enum ExploreMapLayerStyle {
  standard(
    label: 'Standard',
    styleUrl: 'https://tiles.openfreemap.org/styles/liberty',
  ),
  simple(
    label: 'Simple',
    styleUrl: 'https://tiles.openfreemap.org/styles/positron',
  ),
  night(label: 'Night', styleUrl: 'https://tiles.openfreemap.org/styles/dark');

  /// User-facing layer option name.
  final String label;

  /// Public OpenFreeMap MapLibre GL style URL (requires no API key).
  final String styleUrl;

  const ExploreMapLayerStyle({required this.label, required this.styleUrl});
}

/// Represents a selectable geographical anchor on the Explore map.
class LocationOption extends Equatable {
  /// Stable identifier for deduplication.
  final String id;

  /// Short primary locality or landmark label.
  final String name;

  /// Secondary neighborhood, road, or city descriptor.
  final String subtitle;

  /// WGS84 latitude.
  final double latitude;

  /// WGS84 longitude.
  final double longitude;

  /// Whether this point corresponds to the user's live GPS location.
  final bool isCurrentLocation;

  /// Creates a [LocationOption].
  const LocationOption({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.latitude,
    required this.longitude,
    this.isCurrentLocation = false,
  });

  /// Returns a [LatLng] coordinate for `flutter_map`.
  LatLng get latLng => LatLng(latitude, longitude);

  @override
  List<Object?> get props => [
    id,
    name,
    subtitle,
    latitude,
    longitude,
    isCurrentLocation,
  ];
}

/// Timeline event inside an issue's history section.
class IssueHistoryEntry extends Equatable {
  /// Stage title (e.g., `'Repair submitted'`, `'Reported'`).
  final String title;

  /// Supporting work or verification note.
  final String description;

  /// Human-readable timestamp relative to report creation.
  final String timeLabel;
  final String? evidence;

  /// Highlights the latest active milestone with the primary accent dot.
  final bool isCurrent;

  /// Creates an [IssueHistoryEntry].
  const IssueHistoryEntry({
    required this.title,
    required this.description,
    required this.timeLabel,
    this.evidence,
    this.isCurrent = false,
  });

  @override
  List<Object?> get props => [
    title,
    description,
    timeLabel,
    isCurrent,
    evidence,
  ];
}

/// Formats a timestamp the same way as [IssueHistoryEntry.timeLabel].
String _timeLabel(DateTime? at) =>
    at == null ? '' : at.toLocal().toString().substring(0, 16);

/// A resolution an officer recorded with an after-repair photo and note.
class IssueResolution extends Equatable {
  /// After-repair photo, or `null` for notices resolved with a note only.
  final String? imageUrl;

  /// Officer's resolution note.
  final String note;

  /// Team that did the work, if recorded.
  final String? team;

  /// When the issue was resolved.
  final DateTime? at;

  /// Creates an [IssueResolution].
  const IssueResolution({this.imageUrl, this.note = '', this.team, this.at});

  /// Parses one entry of the API's `resolutions` list.
  factory IssueResolution.fromJson(Map<String, dynamic> json) =>
      IssueResolution(
        imageUrl: _evidenceUrl(json['imageUrl']?.toString()),
        note: json['note']?.toString() ?? '',
        team: json['team']?.toString(),
        at: DateTime.tryParse(json['at']?.toString() ?? ''),
      );

  /// Local date and time, for example `2026-12-19 14:05`.
  String get timeLabel => _timeLabel(at);

  @override
  List<Object?> get props => [imageUrl, note, team, at];
}

/// The newest request from a citizen to reopen a closed issue.
class IssueReopen extends Equatable {
  /// When the issue was reopened.
  final DateTime? at;

  /// What the citizen says is still wrong.
  final String note;

  /// New photo or video evidence, if attached.
  final String? evidenceUrl;

  /// Whether [evidenceUrl] is an MP4 video.
  final bool isVideo;

  /// Creates an [IssueReopen].
  const IssueReopen({
    this.at,
    this.note = '',
    this.evidenceUrl,
    this.isVideo = false,
  });

  /// Parses the API's `lastReopen` object.
  factory IssueReopen.fromJson(Map<String, dynamic> json) => IssueReopen(
    at: DateTime.tryParse(json['at']?.toString() ?? ''),
    note: json['note']?.toString() ?? '',
    evidenceUrl: _evidenceUrl(json['imageUrl']?.toString()),
    isVideo: json['isVideo'] == true,
  );

  /// Local date and time, for example `2026-12-19 14:05`.
  String get timeLabel => _timeLabel(at);

  @override
  List<Object?> get props => [at, note, evidenceUrl, isVideo];
}

/// Civic infrastructure issue displayed on the Explore map and preview cards.
class ExploreIssue extends Equatable {
  static const Distance _geodesic = Distance();

  /// Unique issue identifier.
  final String id;

  /// Public tracking reference code (e.g. `'CC-1039'`).
  final String code;

  /// Concise issue headline.
  final String title;

  /// Citizen description of the infrastructure problem.
  final String description;

  /// Street / locality summary.
  final String address;

  /// Issue category determining chip filtering and map pin iconography.
  final IssueCategory category;

  /// Current workflow status.
  final IssueStatus status;

  /// Issue latitude in decimal degrees.
  final double latitude;

  /// Issue longitude in decimal degrees.
  final double longitude;

  /// UTC/local timestamp when the incident was originally reported.
  final DateTime reportedAt;

  /// Number of citizens supporting or confirming this issue.
  final int supporterCount;

  /// Whether the current user has supported this issue.
  final bool isSupported;

  /// Whether the current user has bookmarked this issue.
  final bool isSaved;

  /// Optional remote image URL when supplied by the backend API.
  final String? imageUrl;
  final String? team, observation;
  final bool isMine;
  final Map<String, dynamic>? voting;
  final int round, confirmedCount;

  /// Residents who answered that this issue is not there.
  final int absentCount;

  /// Whether enough residents said the issue is not there to request an
  /// officer review. An officer status update clears it.
  final bool needsReview;

  /// How serious the issue is.
  final IssueSeverity severity;

  /// Whether an officer or enough residents confirmed [severity]. An
  /// unverified critical is shown as "Critical (unverified)".
  final bool severityVerified;

  /// Reporter said someone is in danger right now.
  final bool dangerToLife;

  /// How far the report can be trusted.
  final IssueCredibility credibility;

  /// Chronological progress entries shown in the issue detail sheet.
  final List<IssueHistoryEntry> history;

  /// Precomputed distance in meters from the currently selected location.
  final double distanceMeters;

  /// Officer resolutions, newest first. The first is the current "after"
  /// photo when the issue is resolved.
  final List<IssueResolution> resolutions;

  /// How many times citizens reopened this issue.
  final int reopens;

  /// The newest reopen request and its evidence, if any.
  final IssueReopen? lastReopen;

  /// Whether citizens reopened the issue and it is not closed again.
  bool get isActiveReopen =>
      reopens > 0 &&
      status != IssueStatus.resolved &&
      status != IssueStatus.unconfirmed;

  /// Creates an [ExploreIssue].
  const ExploreIssue({
    required this.id,
    required this.code,
    required this.title,
    required this.description,
    required this.address,
    required this.category,
    required this.status,
    required this.latitude,
    required this.longitude,
    required this.reportedAt,
    required this.supporterCount,
    this.isSupported = false,
    this.isSaved = false,
    this.imageUrl,
    this.team,
    this.observation,
    this.isMine = false,
    this.round = 0,
    this.voting,
    this.confirmedCount = 0,
    this.absentCount = 0,
    this.needsReview = false,
    this.severity = IssueSeverity.moderate,
    this.severityVerified = false,
    this.dangerToLife = false,
    this.credibility = IssueCredibility.unverified,
    this.history = const [],
    this.distanceMeters = 0,
    this.resolutions = const [],
    this.reopens = 0,
    this.lastReopen,
  });

  /// Returns the [LatLng] coordinate for this issue's marker.
  LatLng get latLng => LatLng(latitude, longitude);

  /// Severity text for badges, for example `High` or `Critical (unverified)`.
  String get severityLabel =>
      severity == IssueSeverity.critical && !severityVerified
      ? 'Critical (unverified)'
      : severity.label;

  /// Parses an [ExploreIssue] from a REST JSON payload.
  factory ExploreIssue.fromJson(Map<String, dynamic> json) {
    final lat = (json['latitude'] as num?)?.toDouble() ?? 21.1959;
    final lng = (json['longitude'] as num?)?.toDouble() ?? 72.7933;
    final reportedRaw = json['reportedAt']?.toString();
    final parsedDate = reportedRaw != null
        ? DateTime.tryParse(reportedRaw) ?? DateTime.now()
        : DateTime.now();

    return ExploreIssue(
      id: json['id']?.toString() ?? '',
      code: json['code']?.toString() ?? 'CC-0000',
      title: json['title']?.toString() ?? 'Civic issue',
      description: json['description']?.toString() ?? '',
      address: json['address']?.toString() ?? '',
      category: IssueCategory.fromKey(json['category']?.toString()),
      status: IssueStatus.fromKey(json['status']?.toString()),
      latitude: lat,
      longitude: lng,
      reportedAt: parsedDate,
      supporterCount: (json['supporterCount'] as num?)?.toInt() ?? 0,
      isSupported: json['isSupported'] == true,
      isSaved: json['isSaved'] == true,
      team: json['team'],
      observation: json['myObservation'],
      isMine: json['isMine'] == true,
      round: json['round'] ?? 0,
      voting: json['voting'] as Map<String, dynamic>?,
      confirmedCount: json['confirmedCount'] ?? 0,
      absentCount: (json['absentCount'] as num?)?.toInt() ?? 0,
      needsReview: json['needsReview'] == true,
      severity: IssueSeverity.fromKey(json['severity']?.toString()),
      severityVerified: json['severityVerified'] == true,
      dangerToLife: json['dangerToLife'] == true,
      credibility: IssueCredibility.fromKey(json['credibility']?.toString()),
      imageUrl: _evidenceUrl(json['imageUrl']?.toString()),
      distanceMeters: (json['distanceMeters'] as num?)?.toDouble() ?? 0,
      resolutions: [
        for (final entry in json['resolutions'] as List? ?? const [])
          if (entry is Map<String, dynamic>) IssueResolution.fromJson(entry),
      ],
      reopens: (json['reopens'] as num?)?.toInt() ?? 0,
      lastReopen: json['lastReopen'] is Map<String, dynamic>
          ? IssueReopen.fromJson(json['lastReopen'] as Map<String, dynamic>)
          : null,
      history: [
        for (final entry in json['history'] ?? [])
          IssueHistoryEntry(
            evidence: _evidenceUrl(entry['imageUrl']),
            title: entry['title'],
            description: entry['description'] ?? '',
            isCurrent: entry['isCurrent'] == true,
            timeLabel: DateTime.parse(
              entry['at'],
            ).toLocal().toString().substring(0, 16),
          ),
      ],
    );
  }

  /// Computes distance in meters from `(originLat, originLng)`.
  double computeDistanceMeters(double originLat, double originLng) {
    return _geodesic.as(
      LengthUnit.Meter,
      LatLng(originLat, originLng),
      LatLng(latitude, longitude),
    );
  }

  /// Formats [distanceMeters] consistently (e.g. `318 m away`, `2.5 km away`).
  String formattedDistance() {
    if (distanceMeters < 1000) {
      return '${distanceMeters.round()} m away';
    }
    return '${(distanceMeters / 1000).toStringAsFixed(1)} km away';
  }

  /// Formats [reportedAt] relative to [now] (e.g. `2 hr ago`, `Yesterday`).
  String formattedReportedTime({DateTime? now}) {
    final diff = (now ?? DateTime.now()).difference(reportedAt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 1) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24) {
      return diff.inHours == 1 ? '1 hr ago' : '${diff.inHours} hr ago';
    }
    if (diff.inDays == 1) return 'Yesterday';
    return '${diff.inDays} days ago';
  }

  /// Returns an updated copy of this issue.
  ExploreIssue copyWith({
    bool? isSupported,
    bool? isSaved,
    int? supporterCount,
    double? distanceMeters,
  }) {
    return ExploreIssue(
      id: id,
      code: code,
      title: title,
      description: description,
      address: address,
      category: category,
      status: status,
      latitude: latitude,
      longitude: longitude,
      reportedAt: reportedAt,
      supporterCount: supporterCount ?? this.supporterCount,
      isSupported: isSupported ?? this.isSupported,
      isSaved: isSaved ?? this.isSaved,
      imageUrl: imageUrl,
      team: team,
      isMine: isMine,
      observation: observation,
      round: round,
      voting: voting,
      confirmedCount: confirmedCount,
      absentCount: absentCount,
      needsReview: needsReview,
      severity: severity,
      severityVerified: severityVerified,
      dangerToLife: dangerToLife,
      credibility: credibility,
      history: history,
      distanceMeters: distanceMeters ?? this.distanceMeters,
      resolutions: resolutions,
      reopens: reopens,
      lastReopen: lastReopen,
    );
  }

  @override
  List<Object?> get props => [
    id,
    code,
    title,
    description,
    address,
    category,
    status,
    latitude,
    longitude,
    reportedAt,
    supporterCount,
    isSupported,
    isSaved,
    imageUrl,
    team,
    isMine,
    observation,
    round,
    voting,
    confirmedCount,
    absentCount,
    needsReview,
    severity,
    severityVerified,
    dangerToLife,
    credibility,
    history,
    distanceMeters,
    resolutions,
    reopens,
    lastReopen,
  ];
}
