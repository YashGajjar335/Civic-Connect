import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:civic_connect/res/res_colors.dart';
import 'package:civic_connect/res/res_fonts.dart';
import 'package:civic_connect/res/res_text_styles.dart';
import 'package:civic_connect/screens/auth/explore/models/explore_models.dart';
import 'package:civic_connect/screens/auth/explore/widgets/issue_severity_badge.dart';

/// Compact issue summary card displayed in both the synchronized horizontal
/// map carousel and the expandable Nearby Issues vertical list.
class ExploreIssueCard extends StatelessWidget {
  /// Civic issue displayed in the card.
  final ExploreIssue issue;

  /// Highlights the border subtly when synchronized with the active map pin.
  final bool isSelected;

  /// Invoked when the card body is tapped to inspect full issue details.
  final VoidCallback onTap;

  /// Invoked when the save/bookmark icon is pressed.
  final VoidCallback onBookmarkTap;

  /// Invoked when the supporter count chip is pressed to acknowledge/support.
  final VoidCallback? onSupportTap;

  /// Removes outer drop shadow when used inside flat bottom-sheet rows.
  final bool elevated;
  final bool showDistance;

  /// Creates an [ExploreIssueCard].
  const ExploreIssueCard({
    super.key,
    required this.issue,
    this.isSelected = false,
    required this.onTap,
    required this.onBookmarkTap,
    this.onSupportTap,
    this.elevated = true,
    this.showDistance = true,
  });

  @override
  Widget build(BuildContext context) {
    final status = issue.status;

    return Material(
      color: ResColors.white,
      borderRadius: BorderRadius.circular(ResFonts.radiusCard.r),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(ResFonts.radiusCard.r),
        child: Container(
          padding: EdgeInsets.all(12.r),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(ResFonts.radiusCard.r),
            border: Border.all(
              color: isSelected ? ResColors.primary : ResColors.line,
              width: isSelected ? 1.5 : 1,
            ),
            boxShadow: elevated
                ? [
                    BoxShadow(
                      color: ResColors.ink.withValues(alpha: 0.1),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : null,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              ExploreIssueThumbnail(issue: issue, size: 70.r),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            issue.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ResTextStyles.h3.copyWith(
                              fontSize: 14.5.sp,
                              color: ResColors.ink,
                            ),
                          ),
                        ),
                        SizedBox(width: 4.w),
                        InkResponse(
                          onTap: onBookmarkTap,
                          radius: 18.r,
                          child: Tooltip(
                            message: issue.isSaved
                                ? 'Remove bookmark'
                                : 'Save issue',
                            child: Padding(
                              padding: EdgeInsets.all(4.r),
                              child: Icon(
                                issue.isSaved
                                    ? Icons.bookmark
                                    : Icons.bookmark_border,
                                size: 20.r,
                                color: issue.isSaved
                                    ? ResColors.primary
                                    : ResColors.slate,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      showDistance
                          ? '${issue.formattedDistance()} · ${issue.formattedReportedTime()}'
                          : issue.formattedReportedTime(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ResTextStyles.caption.copyWith(fontSize: 12.sp),
                    ),
                    SizedBox(height: 6.h),
                    Row(
                      children: [
                        Flexible(
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 8.w,
                              vertical: 3.h,
                            ),
                            decoration: BoxDecoration(
                              color: status.backgroundColor,
                              borderRadius: BorderRadius.circular(20.r),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 6.r,
                                  height: 6.r,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: status.accentColor,
                                  ),
                                ),
                                SizedBox(width: 5.w),
                                Flexible(
                                  child: Text(
                                    status.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: ResTextStyles.caption.copyWith(
                                      fontSize: 11.sp,
                                      fontWeight: FontWeight.w600,
                                      color: status.textColor,
                                      height: 1.15,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        SizedBox(width: 6.w),
                        Flexible(child: IssueSeverityBadge(issue: issue)),
                        SizedBox(width: 10.w),
                        InkWell(
                          onTap: onSupportTap,
                          borderRadius: BorderRadius.circular(12.r),
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 4.w,
                              vertical: 2.h,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  issue.isSupported
                                      ? Icons.people
                                      : Icons.people_outline,
                                  size: 14.r,
                                  color: issue.isSupported
                                      ? ResColors.primary
                                      : ResColors.slate,
                                ),
                                SizedBox(width: 4.w),
                                Text(
                                  '${issue.supporterCount}',
                                  style: ResTextStyles.caption.copyWith(
                                    fontSize: 12.sp,
                                    fontWeight: issue.isSupported
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: issue.isSupported
                                        ? ResColors.primary
                                        : ResColors.slate,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Square rounded issue thumbnail rendering remote photo evidence when
/// available or a prototype-matched tinted category badge fallback.
class ExploreIssueThumbnail extends StatelessWidget {
  /// Source issue metadata.
  final ExploreIssue issue;

  /// Width and height of the rounded square thumbnail.
  final double size;

  /// Creates an [ExploreIssueThumbnail].
  const ExploreIssueThumbnail({
    super.key,
    required this.issue,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    final url = issue.imageUrl;
    final category = issue.category;

    final fallback = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            category.color.withValues(alpha: 0.16),
            category.color.withValues(alpha: 0.06),
          ],
        ),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: category.color.withValues(alpha: 0.18)),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(category.icon, size: size * 0.42, color: category.color),
          Positioned(
            right: 5.r,
            bottom: 5.r,
            child: Container(
              width: 14.r,
              height: 14.r,
              decoration: BoxDecoration(
                color: ResColors.white.withValues(alpha: 0.9),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.photo_camera_outlined,
                size: 8.5.r,
                color: category.color,
              ),
            ),
          ),
        ],
      ),
    );

    if (url == null || url.isEmpty) {
      return fallback;
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(12.r),
      child: SizedBox(
        width: size,
        height: size,
        child: Image.network(
          url,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => fallback,
        ),
      ),
    );
  }
}
