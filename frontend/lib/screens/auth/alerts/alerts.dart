import 'package:civic_connect/screens/auth/explore/widgets/explore_issue_detail_sheet.dart';
import 'package:civic_connect/services/auth_session.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:civic_connect/res/res_colors.dart';
import 'package:civic_connect/res/res_text_styles.dart';
import 'package:civic_connect/screens/auth/alerts/bloc/alerts_cubit.dart';
import 'package:civic_connect/screens/auth/alerts/bloc/alerts_state.dart';
import 'package:civic_connect/screens/auth/alerts/repo/alerts_repo.dart';
import 'package:civic_connect/services/app_telemetry.dart';

import 'package:civic_connect/widget/ui/common_loader.dart';

/// Dashboard tab screen showing location-matched and followed civic issue alerts.
class AlertsScreen extends StatefulWidget {
  /// Optional prebuilt repository for testing.
  final AlertsRepo? repo;

  /// Optional callback notified whenever the unread alert count changes.
  final ValueChanged<int>? onUnreadCountChanged;

  /// Creates an [AlertsScreen].
  const AlertsScreen({super.key, this.repo, this.onUnreadCountChanged});

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  late final AlertsCubit _cubit;

  @override
  void initState() {
    super.initState();
    _cubit = AlertsCubit(widget.repo ?? AlertsRepo(AuthSession.client()))
      ..initialize();
    unawaited(
      AppTelemetry.logScreenView(
        screenName: 'alerts_screen',
        screenClass: 'AlertsScreen',
      ),
    );
  }

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _cubit,
      child: BlocConsumer<AlertsCubit, AlertsState>(
        listener: (context, state) {
          widget.onUnreadCountChanged?.call(
            _cubit.quiet ? 0 : state.unreadCount,
          );
        },
        builder: (context, state) {
          return Scaffold(
            backgroundColor: ResColors.white,
            appBar: AppBar(
              backgroundColor: ResColors.white,
              surfaceTintColor: Colors.transparent,
              title: Text(
                'Alerts',
                style: ResTextStyles.h2.copyWith(fontSize: 19.sp),
              ),
              actions: [
                IconButton(
                  tooltip: state.unreadOnly
                      ? 'Show all alerts'
                      : 'Show unread only',
                  onPressed: _cubit.toggleUnreadFilter,
                  icon: Icon(
                    Icons.tune,
                    size: 21.r,
                    color: state.unreadOnly ? ResColors.primary : ResColors.ink,
                  ),
                ),
              ],
              bottom: PreferredSize(
                preferredSize: Size.fromHeight(1.h),
                child: Container(height: 1.h, color: ResColors.line),
              ),
            ),
            body: state.status == AlertsLoadStatus.failure
                ? Center(
                    child: TextButton(
                      onPressed: _cubit.initialize,
                      child: const Text('Could not sync alerts. Retry'),
                    ),
                  )
                : state.status == AlertsLoadStatus.loading
                ? const Center(child: CommonLoader())
                : ListView(
                    padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 28.h),
                    children: [
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            state.unreadCount > 0
                                ? '${state.unreadCount} unread'
                                : 'All caught up',
                            style: ResTextStyles.caption.copyWith(
                              fontSize: 13.sp,
                              color: ResColors.slate,
                            ),
                          ),

                          TextButton.icon(
                            onPressed: state.unreadCount > 0
                                ? _cubit.markAllRead
                                : null,
                            icon: Icon(Icons.done_all, size: 17.r),
                            label: const Text('Mark all read'),
                            style: TextButton.styleFrom(
                              foregroundColor: ResColors.primary,
                            ),
                          ),
                        ],
                      ),
                      if (state.visibleItems.isEmpty)
                        Padding(
                          padding: EdgeInsets.symmetric(vertical: 28.h),
                          child: Center(
                            child: Text(
                              'No unread alerts right now.',
                              style: ResTextStyles.subtitle.copyWith(
                                fontSize: 14.sp,
                              ),
                            ),
                          ),
                        )
                      else
                        ...state.visibleItems.map(_buildAlertRow),
                      SizedBox(height: 14.h),
                      Text(
                        'Tap an alert to view the issue.',
                        style: ResTextStyles.caption.copyWith(
                          fontSize: 12.5.sp,
                          color: ResColors.slate,
                        ),
                      ),
                    ],
                  ),
          );
        },
      ),
    );
  }

  Widget _buildAlertRow(CivicAlertItem item) {
    final color = item.category.color;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: () async {
            await _cubit.markRead(item.id);
            if (mounted && item.issueId.isNotEmpty) {
              await openIssue(context, item.issueId);
            }
          },
          borderRadius: BorderRadius.circular(12.r),
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 12.h),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40.r,
                  height: 40.r,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color.withValues(alpha: 0.14),
                  ),
                  child: Icon(item.category.icon, size: 20.r, color: color),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: ResTextStyles.h3.copyWith(
                          fontSize: 14.5.sp,
                          fontWeight: item.isRead
                              ? FontWeight.w500
                              : FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        item.locationLabel,
                        style: ResTextStyles.caption.copyWith(
                          fontSize: 13.sp,
                          color: ResColors.slate,
                        ),
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        item.metaLabel,
                        style: ResTextStyles.caption.copyWith(
                          fontSize: 12.5.sp,
                          color: ResColors.slate,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!item.isRead)
                  Padding(
                    padding: EdgeInsets.only(top: 6.h, left: 8.w),
                    child: Container(
                      width: 8.r,
                      height: 8.r,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: ResColors.primary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Divider(height: 1.h, color: ResColors.line),
      ],
    );
  }
}
