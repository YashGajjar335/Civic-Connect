import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:civic_connect/res/res_colors.dart';
import 'package:civic_connect/res/res_text_styles.dart';
import 'package:civic_connect/screens/auth/alerts/alerts.dart';
import 'package:civic_connect/screens/auth/explore/explore.dart';
import 'package:civic_connect/screens/auth/home/bloc/home_cubit.dart';
import 'package:civic_connect/screens/auth/home/bloc/home_state.dart';
import 'package:civic_connect/screens/auth/profile/profile.dart';
import 'package:civic_connect/screens/auth/saved/saved.dart';
import 'package:civic_connect/services/app_telemetry.dart';
import 'package:civic_connect/services/auth_session.dart';
import 'package:civic_connect/utils/api/api_base_helper.dart';
import 'package:civic_connect/utils/app_routes.dart';
import 'package:civic_connect/widget/ui/common_loader.dart';

/// Authenticated dashboard shell hosting Explore, Saved, Alerts, Profile,
/// and the central Report action.
class HomeScreen extends StatefulWidget {
  /// API helper handed to every dashboard tab. Defaults to mock data when
  /// omitted.
  final ApiBaseHelper? apiHelper;

  /// Creates a [HomeScreen].
  const HomeScreen({super.key, this.apiHelper});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const List<String> _tabNames = [
    'explore',
    'saved',
    'alerts',
    'profile',
  ];

  int _unreadAlertsCount = 2;

  /// Bumped after a report is submitted so Explore reloads nearby issues.
  int _exploreEpoch = 0;

  @override
  void initState() {
    super.initState();
    unawaited(
      AppTelemetry.logScreenView(
        screenName: 'dashboard_screen',
        screenClass: 'HomeScreen',
      ),
    );
  }

  void _onSelectTab(int index) {
    unawaited(
      AppTelemetry.logEvent(
        'dashboard_tab_select',
        parameters: {'tab': _tabNames[index]},
      ),
    );
    context.read<HomeCubit>().selectTab(index);
  }

  Future<void> _onReportPressed() async {
    unawaited(AppTelemetry.logEvent('dashboard_report_open'));
    final submitted = await Navigator.of(context).pushNamed(AppRoutes.report);
    if (submitted != null && mounted) {
      setState(() => _exploreEpoch++);
    }
  }

  void _onSignOutPressed() {
    unawaited(AppTelemetry.logEvent('sign_out'));
    context.read<HomeCubit>().signOut();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<HomeCubit, HomeState>(
      listener: (context, state) {
        if (state is HomeSignedOut) {
          unawaited(AuthSession.signOut());
          unawaited(AppTelemetry.setUserId(null));
          Navigator.of(
            context,
          ).pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
        }
      },
      builder: (context, state) => switch (state) {
        HomeLoading() || HomeSignedOut() => const Scaffold(
          backgroundColor: ResColors.canvasBg,
          body: CommonLoader(),
        ),
        HomeLoaded(:final session, :final selectedIndex) => Scaffold(
          backgroundColor: ResColors.canvasBg,
          body: IndexedStack(
            index: selectedIndex,
            children: [
              ExploreScreen(
                key: ValueKey('explore-$_exploreEpoch'),
                userInitials: _initialsFor(session.name),
                userEmail: session.email,
                apiHelper: widget.apiHelper,
              ),
              SavedScreen(
                apiHelper: widget.apiHelper,
                isActive: selectedIndex == 1,
              ),
              AlertsScreen(
                apiHelper: widget.apiHelper,
                isActive: selectedIndex == 2,
                onUnreadCountChanged: (count) {
                  if (mounted && count != _unreadAlertsCount) {
                    setState(() => _unreadAlertsCount = count);
                  }
                },
              ),
              ProfileScreen(
                userName: session.name,
                userEmail: session.email,
                onOpenSavedTab: () => _onSelectTab(1),
                onOpenAlertsTab: () => _onSelectTab(2),
                onSignOut: _onSignOutPressed,
              ),
            ],
          ),
          floatingActionButtonLocation:
              FloatingActionButtonLocation.centerDocked,
          floatingActionButton: FloatingActionButton(
            onPressed: _onReportPressed,
            tooltip: 'Report',
            backgroundColor: ResColors.primary,
            foregroundColor: ResColors.white,
            elevation: 4,
            shape: const CircleBorder(),
            child: Icon(Icons.add, size: 28.r),
          ),
          bottomNavigationBar: BottomAppBar(
            color: ResColors.white,
            surfaceTintColor: Colors.transparent,
            elevation: 8,
            shape: const CircularNotchedRectangle(),
            notchMargin: 8.r,
            padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 4.h),
            child: Row(
              children: [
                _buildNavItem(
                  index: 0,
                  selectedIndex: selectedIndex,
                  label: 'Explore',
                  icon: Icons.explore_outlined,
                  activeIcon: Icons.explore,
                ),
                _buildNavItem(
                  index: 1,
                  selectedIndex: selectedIndex,
                  label: 'Saved',
                  icon: Icons.bookmark_border,
                  activeIcon: Icons.bookmark,
                ),
                SizedBox(width: 56.r),
                _buildNavItem(
                  index: 2,
                  selectedIndex: selectedIndex,
                  label: 'Alerts',
                  icon: Icons.notifications_none_outlined,
                  activeIcon: Icons.notifications,
                  showBadgeDot: _unreadAlertsCount > 0,
                ),
                _buildNavItem(
                  index: 3,
                  selectedIndex: selectedIndex,
                  label: 'Profile',
                  icon: Icons.person_outline,
                  activeIcon: Icons.person,
                ),
              ],
            ),
          ),
        ),
      },
    );
  }

  String _initialsFor(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'CC';
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  Widget _buildNavItem({
    required int index,
    required int selectedIndex,
    required String label,
    required IconData icon,
    required IconData activeIcon,
    bool showBadgeDot = false,
  }) {
    final isSelected = index == selectedIndex;
    final color = isSelected ? ResColors.navActive : ResColors.navInactive;

    return Expanded(
      child: InkWell(
        onTap: () => _onSelectTab(index),
        borderRadius: BorderRadius.circular(14.r),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 2.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 3.h),
                decoration: BoxDecoration(
                  color: isSelected
                      ? ResColors.navActivePill
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(16.r),
                ),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Icon(
                      isSelected ? activeIcon : icon,
                      size: 21.r,
                      color: color,
                    ),
                    if (showBadgeDot)
                      Positioned(
                        right: -1.r,
                        top: -1.r,
                        child: Container(
                          width: 7.r,
                          height: 7.r,
                          decoration: const BoxDecoration(
                            color: ResColors.statusReportedAccent,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              SizedBox(height: 2.h),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ResTextStyles.caption.copyWith(
                  fontSize: 11.sp,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: color,
                  height: 1.1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
