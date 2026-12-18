import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import 'package:civic_connect/res/res_colors.dart';

/// Issue categories available inside the Report Issue workflow.
enum ReportIssueCategory {
  pothole(
    label: 'Pothole',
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
  streetDrainage(
    label: 'Street Drainage',
    icon: Icons.waves_rounded,
    color: ResColors.categoryDrainage,
  ),
  plantTreeIssues(
    label: 'Plant/Tree Issues',
    icon: Icons.park_outlined,
    color: ResColors.statusResolvedAccent,
  ),
  other(
    label: 'Other',
    icon: Icons.more_horiz_rounded,
    color: ResColors.categoryNotice,
  );

  /// User-facing category label.
  final String label;

  /// Category icon.
  final IconData icon;

  /// Accent color matching the Civic Connect palette.
  final Color color;

  const ReportIssueCategory({
    required this.label,
    required this.icon,
    required this.color,
  });
}

/// Captured camera photo metadata attached to a new civic report.
class CapturedIssuePhoto extends Equatable {
  /// Local filesystem or XFile path.
  final String path;

  /// Human-readable file name for metadata display.
  final String name;

  /// Creates a [CapturedIssuePhoto].
  const CapturedIssuePhoto({required this.path, required this.name});

  @override
  List<Object?> get props => [path, name];
}

/// Confirmed geographical coordinate & label for a new civic report.
class ReportLocationSelection extends Equatable {
  /// Selected latitude.
  final double latitude;

  /// Selected longitude.
  final double longitude;

  /// Friendly area or coordinate label shown in Step 1 & Step 2.
  final String label;

  /// Creates a [ReportLocationSelection].
  const ReportLocationSelection({
    required this.latitude,
    required this.longitude,
    required this.label,
  });

  /// Returns a [LatLng] coordinate for map rendering.
  LatLng get latLng => LatLng(latitude, longitude);

  @override
  List<Object?> get props => [latitude, longitude, label];
}

/// Domain payload returned when a new civic issue report is submitted.
class SubmittedIssueReport extends Equatable {
  /// Generated reference code (e.g., `'CC-1088'`).
  final String code;

  /// Confirmed issue category.
  final ReportIssueCategory category;

  /// Report headline.
  final String title;

  /// Issue description.
  final String description;

  /// Confirmed map location.
  final ReportLocationSelection location;

  /// Attached camera photo metadata.
  final CapturedIssuePhoto photo;

  /// Creates a [SubmittedIssueReport].
  const SubmittedIssueReport({
    required this.code,
    required this.category,
    required this.title,
    required this.description,
    required this.location,
    required this.photo,
  });

  @override
  List<Object?> get props => [
    code,
    category,
    title,
    description,
    location,
    photo,
  ];
}
