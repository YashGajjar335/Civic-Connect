import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:civic_connect/res/res_colors.dart';
import 'package:civic_connect/res/res_fonts.dart';
import 'package:civic_connect/res/res_text_styles.dart';
import 'package:civic_connect/screens/auth/explore/bloc/explore_cubit.dart';
import 'package:civic_connect/screens/auth/explore/bloc/explore_state.dart';
import 'package:civic_connect/screens/auth/explore/models/explore_models.dart';
import 'package:civic_connect/screens/auth/explore/widgets/explore_issue_card.dart';

/// Opens the detailed civic issue bottom sheet matching the reference prototype
/// (`Category · Code`, bookmark button, address & distance, thumbnail, status,
/// description, support/bookmark actions, and Issue history timeline).
Future<void> showExploreIssueDetailSheet({
  required BuildContext context,
  required ExploreCubit cubit,
  required String issueId,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: ResColors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(ResFonts.radiusDialog.r),
      ),
    ),
    builder: (_) => BlocProvider.value(
      value: cubit,
      child: _ExploreIssueDetailSheet(issueId: issueId),
    ),
  );
}

class _ExploreIssueDetailSheet extends StatelessWidget {
  final String issueId;

  const _ExploreIssueDetailSheet({required this.issueId});

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.86;

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: BlocBuilder<ExploreCubit, ExploreState>(
          builder: (context, state) {
            final issue = state.allIssues
                .where((item) => item.id == issueId)
                .firstOrNull;
            if (issue == null) {
              return const SizedBox.shrink();
            }

            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(8.w, 10.h, 8.w, 6.h),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: Icon(
                          Icons.arrow_back,
                          size: 22.r,
                          color: ResColors.ink,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          '${issue.category.label} · ${issue.code}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ResTextStyles.caption.copyWith(
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => context
                            .read<ExploreCubit>()
                            .toggleBookmark(issue.id),
                        icon: Icon(
                          issue.isSaved
                              ? Icons.bookmark
                              : Icons.bookmark_border,
                          size: 22.r,
                          color: issue.isSaved
                              ? ResColors.primary
                              : ResColors.slate,
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1.h, color: ResColors.line),
                Flexible(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 24.h),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          issue.title,
                          style: ResTextStyles.h1.copyWith(fontSize: 21.sp),
                        ),
                        SizedBox(height: 6.h),
                        Row(
                          children: [
                            Icon(
                              Icons.location_on_outlined,
                              size: 16.r,
                              color: ResColors.slate,
                            ),
                            SizedBox(width: 4.w),
                            Expanded(
                              child: Text(
                                '${issue.address} · ${issue.formattedDistance()}',
                                style: ResTextStyles.caption.copyWith(
                                  fontSize: 13.sp,
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 16.h),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ExploreIssueThumbnail(issue: issue, size: 96.r),
                            SizedBox(width: 14.w),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 10.w,
                                      vertical: 4.h,
                                    ),
                                    decoration: BoxDecoration(
                                      color: issue.status.backgroundColor,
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
                                            color: issue.status.accentColor,
                                          ),
                                        ),
                                        SizedBox(width: 6.w),
                                        Text(
                                          issue.status.label,
                                          style: ResTextStyles.caption.copyWith(
                                            fontSize: 12.sp,
                                            fontWeight: FontWeight.w600,
                                            color: issue.status.textColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  SizedBox(height: 8.h),
                                  Text(
                                    issue.description,
                                    style: ResTextStyles.body.copyWith(
                                      fontSize: 13.5.sp,
                                      color: ResColors.ink,
                                    ),
                                  ),
                                  SizedBox(height: 6.h),
                                  Text(
                                    '${issue.formattedReportedTime()} · Anonymous report',
                                    style: ResTextStyles.caption.copyWith(
                                      fontSize: 12.sp,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 16.h),
                        Row(
                          children: [
                            Expanded(
                              child: _buildActionPill(
                                icon: issue.isSaved
                                    ? Icons.bookmark
                                    : Icons.bookmark_border,
                                label: issue.isSaved ? 'Following' : 'Follow',
                                active: issue.isSaved,
                                onTap: () => context
                                    .read<ExploreCubit>()
                                    .toggleBookmark(issue.id),
                              ),
                            ),
                            SizedBox(width: 10.w),
                            Expanded(
                              child: _buildActionPill(
                                icon: issue.isSupported
                                    ? Icons.thumb_up
                                    : Icons.thumb_up_outlined,
                                label: 'Support (${issue.supporterCount})',
                                active: issue.isSupported,
                                onTap: () => context
                                    .read<ExploreCubit>()
                                    .toggleSupport(issue.id),
                              ),
                            ),
                          ],
                        ),
                        if (issue.history.isNotEmpty) ...[
                          SizedBox(height: 22.h),
                          Text(
                            'Issue history',
                            style: ResTextStyles.h3.copyWith(fontSize: 16.sp),
                          ),
                          SizedBox(height: 12.h),
                          ...issue.history.map(_buildHistoryRow),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildActionPill({
    required IconData icon,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24.r),
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 10.h, horizontal: 12.w),
        decoration: BoxDecoration(
          color: active ? ResColors.primarySoft : ResColors.fieldBg,
          borderRadius: BorderRadius.circular(24.r),
          border: Border.all(
            color: active
                ? ResColors.primary.withValues(alpha: 0.3)
                : ResColors.line,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 17.r,
              color: active ? ResColors.primary : ResColors.ink,
            ),
            SizedBox(width: 6.w),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ResTextStyles.button.copyWith(
                  fontSize: 13.sp,
                  color: active ? ResColors.primary : ResColors.ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryRow(IssueHistoryEntry entry) {
    return Padding(
      padding: EdgeInsets.only(bottom: 12.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(top: 5.h),
            child: Container(
              width: 8.r,
              height: 8.r,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: entry.isCurrent
                    ? ResColors.primary
                    : ResColors.inputBorder,
              ),
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        entry.title,
                        style: ResTextStyles.fieldLabel.copyWith(
                          fontSize: 13.5.sp,
                        ),
                      ),
                    ),
                    Text(
                      entry.timeLabel,
                      style: ResTextStyles.caption.copyWith(fontSize: 12.sp),
                    ),
                  ],
                ),
                SizedBox(height: 2.h),
                Text(
                  entry.description,
                  style: ResTextStyles.caption.copyWith(fontSize: 12.5.sp),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
