import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:civic_connect/res/res_text_styles.dart';
import 'package:civic_connect/screens/auth/explore/models/explore_models.dart';

/// Pill showing an issue's severity, for example `High` or
/// `Critical (unverified)`. Matches the status pill on issue cards.
class IssueSeverityBadge extends StatelessWidget {
  /// Issue whose severity is shown.
  final ExploreIssue issue;

  /// Adds the word "severity" (`High severity`) for places with more room.
  final bool showSuffix;

  /// Creates an [IssueSeverityBadge].
  const IssueSeverityBadge({
    super.key,
    required this.issue,
    this.showSuffix = false,
  });

  @override
  Widget build(BuildContext context) {
    final severity = issue.severity;
    final unverifiedCritical =
        severity == IssueSeverity.critical && !issue.severityVerified;
    final label = unverifiedCritical
        ? 'Critical (unverified)'
        : showSuffix
        ? '${severity.label} severity'
        : severity.label;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
      decoration: BoxDecoration(
        color: severity.backgroundColor,
        borderRadius: BorderRadius.circular(20.r),
        // A dashed look is not available on BoxDecoration, so an unverified
        // critical gets an outline instead of a solid look.
        border: unverifiedCritical
            ? Border.all(color: severity.accentColor)
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            issue.dangerToLife
                ? Icons.warning_rounded
                : Icons.local_fire_department_outlined,
            size: 12.r,
            color: severity.accentColor,
          ),
          SizedBox(width: 4.w),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ResTextStyles.caption.copyWith(
                fontSize: 11.sp,
                fontWeight: FontWeight.w600,
                color: severity.textColor,
                height: 1.15,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
