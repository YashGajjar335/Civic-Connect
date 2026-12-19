import 'package:civic_connect/services/auth_session.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:latlong2/latlong.dart';

import 'package:civic_connect/res/res_colors.dart';
import 'package:civic_connect/res/res_fonts.dart';
import 'package:civic_connect/res/res_text_styles.dart';
import 'package:civic_connect/screens/auth/explore/bloc/explore_cubit.dart';
import 'package:civic_connect/screens/auth/explore/bloc/explore_state.dart';
import 'package:civic_connect/screens/auth/explore/models/explore_models.dart';
import 'package:civic_connect/screens/auth/explore/repo/explore_repo.dart';
import 'package:civic_connect/screens/auth/explore/widgets/explore_filter_sheet.dart';
import 'package:civic_connect/screens/auth/explore/widgets/explore_issue_card.dart';
import 'package:civic_connect/screens/auth/explore/widgets/explore_issue_detail_sheet.dart';
import 'package:civic_connect/screens/auth/explore/widgets/explore_location_search_sheet.dart';
import 'package:civic_connect/screens/auth/explore/widgets/explore_map_layers_sheet.dart';
import 'package:civic_connect/screens/auth/explore/widgets/explore_map_view.dart';
import 'package:civic_connect/services/app_permission_service.dart';
import 'package:civic_connect/services/app_telemetry.dart';
import 'package:civic_connect/services/explore_location_service.dart';
import 'package:civic_connect/services/local_session_store.dart';
import 'package:civic_connect/utils/api/api_base_helper.dart';
import 'package:civic_connect/widget/ui/civic_brand_logo.dart';
import 'package:civic_connect/widget/ui/common_loader.dart';
import 'package:civic_connect/widget/view/common_button.dart';
import 'package:civic_connect/widget/view/common_permission_dialog.dart';

/// Map-first Explore tab powered by OpenFreeMap, live geolocation, category
/// chips, location autocomplete, filter/sort sheet, and synchronized preview
/// cards.
class ExploreScreen extends StatelessWidget {
  /// User initials displayed in the top bar avatar pill.
  final String userInitials;

  /// Email of the signed-in user so selected locations persist locally.
  final String? userEmail;

  /// Optional prebuilt [ExploreCubit] (primarily for widget tests).
  final ExploreCubit? cubit;

  /// Optional API helper forwarded to [ExploreRepo] when creating default state.
  final ApiBaseHelper? apiHelper;

  /// Optional custom repository override.
  final ExploreRepo? repo;

  /// Optional geolocation service override.
  final LocationService? locationService;

  /// Optional local session/location storage override for tests.
  final LocalSessionStore? sessionStore;

  /// Optional reusable permission service override for runtime permission flows.
  final AppPermissionService permissionService;

  /// Optional map layer builder hook for deterministic offline tests.
  final ExploreMapLayerBuilder? mapLayerBuilder;

  /// Creates an [ExploreScreen].
  const ExploreScreen({
    super.key,
    this.userInitials = 'CC',
    this.userEmail,
    this.cubit,
    this.apiHelper,
    this.repo,
    this.locationService,
    this.sessionStore,
    this.permissionService = const AppPermissionService(),
    this.mapLayerBuilder,
  });

  @override
  Widget build(BuildContext context) {
    if (cubit != null) {
      return BlocProvider<ExploreCubit>.value(
        value: cubit!,
        child: _ExploreView(
          userInitials: userInitials,
          permissionService: permissionService,
          mapLayerBuilder: mapLayerBuilder,
        ),
      );
    }

    return BlocProvider<ExploreCubit>(
      create: (_) => ExploreCubit(
        repo ?? ExploreRepo(apiHelper ?? AuthSession.client()),
        locationService: locationService,
        sessionStore: sessionStore,
        userEmail: userEmail,
      )..initialize(),
      child: _ExploreView(
        userInitials: userInitials,
        permissionService: permissionService,
        mapLayerBuilder: mapLayerBuilder,
      ),
    );
  }
}

class _ExploreView extends StatefulWidget {
  final String userInitials;
  final AppPermissionService permissionService;
  final ExploreMapLayerBuilder? mapLayerBuilder;

  const _ExploreView({
    required this.userInitials,
    required this.permissionService,
    this.mapLayerBuilder,
  });

  @override
  State<_ExploreView> createState() => _ExploreViewState();
}

class _ExploreViewState extends State<_ExploreView> {
  final MapController _mapController = MapController();
  final PageController _pageController = PageController(viewportFraction: 0.88);
  bool _ignorePageChange = false;
  int _lastCameraMoveTick = 0;
  int _lastMarkerFocusTick = 0;
  String? _lastSyncedIssueId;

  @override
  void initState() {
    super.initState();
    unawaited(
      AppTelemetry.logScreenView(
        screenName: 'explore_screen',
        screenClass: 'ExploreScreen',
      ),
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  void _moveMapSafely(LatLng target, {double? zoom}) {
    try {
      final currentZoom = _mapController.camera.zoom;
      _mapController.move(target, zoom ?? currentZoom);
    } catch (_) {
      // MapController may not have an attached MapCamera during early headless
      // frames; skip gracefully.
    }
  }

  Future<void> _syncCarouselToIndex(int index) async {
    if (!_pageController.hasClients) return;
    final currentPage = _pageController.page?.round();
    if (currentPage == index) return;

    _ignorePageChange = true;
    try {
      await _pageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    } finally {
      _ignorePageChange = false;
    }
  }

  void _onStateChanged(BuildContext context, ExploreState state) {
    if (state.cameraMoveTick != _lastCameraMoveTick) {
      _lastCameraMoveTick = state.cameraMoveTick;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _moveMapSafely(
            state.mapCenter,
            zoom: state.hasSelectedLocation ? 15.0 : 12.5,
          );
        }
      });
    }

    if (state.markerFocusTick != _lastMarkerFocusTick &&
        state.selectedIssue != null) {
      _lastMarkerFocusTick = state.markerFocusTick;
      final selected = state.selectedIssue!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _moveMapSafely(selected.latLng);
        }
      });
    }

    if (state.selectedIssueId != _lastSyncedIssueId &&
        state.visibleIssues.isNotEmpty) {
      _lastSyncedIssueId = state.selectedIssueId;
      final idx = state.selectedIssueIndex;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          unawaited(_syncCarouselToIndex(idx));
        }
      });
    }
  }

  Future<void> _openFilterSheet(ExploreState state) async {
    final cubit = context.read<ExploreCubit>();
    unawaited(AppTelemetry.logEvent('explore_filter_open'));
    final selection = await showExploreFilterSheet(
      context: context,
      initialCategory: state.selectedCategory,
      initialStatus: state.selectedStatus,
      initialMaxDistanceMeters: state.maxDistanceMeters,
      initialReportedDateFilter: state.reportedDateFilter,
      initialSortBy: state.sortBy,
      initialMinSeverity: state.minSeverity,
    );
    if (!mounted || selection == null) return;
    cubit.applyFilters(
      category: selection.category,
      status: selection.status,
      maxDistanceMeters: selection.maxDistanceMeters,
      reportedDateFilter: selection.reportedDateFilter,
      sortBy: selection.sortBy,
      minSeverity: selection.minSeverity,
    );
  }

  Future<void> _openLayersSheet(ExploreState state) async {
    final cubit = context.read<ExploreCubit>();
    unawaited(AppTelemetry.logEvent('explore_layers_open'));
    final result = await showExploreMapLayersSheet(
      context: context,
      initialStyle: state.mapLayerStyle,
      initialShowLabels: state.showMapLabels,
      initialShowAlertRadius: state.showAlertRadius,
    );
    if (!mounted || result == null) return;
    cubit.updateMapLayers(
      mapLayerStyle: result.style,
      showMapLabels: result.showLabels,
      showAlertRadius: result.showAlertRadius,
    );
  }

  Future<void> _openSearchSheet(ExploreState state) async {
    final cubit = context.read<ExploreCubit>();
    unawaited(AppTelemetry.logEvent('explore_search_open'));
    await showExploreSearchSheet(
      context: context,
      cubit: cubit,
      onUseCurrentLocation: () => _requestLocationAndRecenter(state),
      onIssuePicked: (issue) {
        cubit.selectIssue(issue.id, panMap: true);
        _openIssueDetail(issue);
      },
    );
  }

  Future<void> _requestLocationAndRecenter(
    ExploreState state, {
    bool forceDialogOnDenied = false,
  }) async {
    final cubit = context.read<ExploreCubit>();
    if (state.locationStatus == LocationAccessStatus.serviceDisabled) {
      await cubit.openLocationSettings();
      return;
    }

    final result = await ensureAppPermission(
      context: context,
      type: AppPermissionType.location,
      service: widget.permissionService,
      showDialogOnDenied: forceDialogOnDenied,
      onGranted: () {
        if (mounted) {
          unawaited(cubit.recenterToCurrentLocation(requestPermission: false));
        }
      },
    );
    if (mounted && result != AppPermissionStatus.granted) {
      cubit.reportLocationPermissionStatus(result);
    }
  }

  Future<void> _openIssueDetail(ExploreIssue issue) async {
    final cubit = context.read<ExploreCubit>();
    cubit.selectIssue(issue.id, panMap: true);
    unawaited(
      AppTelemetry.logEvent(
        'explore_issue_open',
        parameters: {'code': issue.code, 'category': issue.category.name},
      ),
    );
    await showExploreIssueDetailSheet(
      context: context,
      cubit: cubit,
      issueId: issue.id,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ResColors.canvasBg,
      resizeToAvoidBottomInset: false,
      body: BlocConsumer<ExploreCubit, ExploreState>(
        listener: _onStateChanged,
        builder: (context, state) {
          final showPermissionBanner =
              !state.locationBannerDismissed &&
              !state.isPickingLocationOnMap &&
              state.locationStatus != null &&
              state.locationStatus != LocationAccessStatus.granted &&
              state.locationMessage != null;

          return Stack(
            children: [
              Positioned.fill(
                child: ExploreMapView(
                  mapController: _mapController,
                  selectedLocation: state.selectedLocation,
                  currentPosition: state.currentPosition,
                  issues: state.visibleIssues,
                  selectedIssueId: state.selectedIssueId,
                  layerStyle: state.mapLayerStyle,
                  showLabels: state.showMapLabels,
                  showAlertRadius: state.showAlertRadius,
                  isPickingLocation: state.isPickingLocationOnMap,
                  mapLayerBuilder: widget.mapLayerBuilder,
                  onIssueSelected: (issue) {
                    unawaited(
                      AppTelemetry.logEvent(
                        'explore_marker_select',
                        parameters: {'code': issue.code},
                      ),
                    );
                    context.read<ExploreCubit>().selectIssue(
                      issue.id,
                      panMap: true,
                    );
                  },
                  onLocationPicked: (point) {
                    unawaited(
                      AppTelemetry.logEvent('explore_map_pin_location'),
                    );
                    context.read<ExploreCubit>().selectCustomMapPoint(point);
                  },
                ),
              ),
              if (state.isListView)
                Positioned.fill(
                  child: Container(
                    color: ResColors.white,
                    padding: EdgeInsets.only(top: _topHeaderClearance(context)),
                    child: _buildNearbyListView(state),
                  ),
                ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: SafeArea(
                  bottom: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: EdgeInsets.fromLTRB(14.w, 10.h, 14.w, 8.h),
                        child: _buildTopAppBar(state),
                      ),
                      if (state.hasSelectedLocation)
                        _buildCategoryFilterStrip(state),
                      if (state.isPickingLocationOnMap)
                        _buildMapPickerBanner()
                      else if (showPermissionBanner)
                        _buildLocationPermissionBanner(state),
                      if (!state.isListView)
                        Padding(
                          padding: EdgeInsets.only(top: 10.h, right: 14.w),
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: _buildMapCircleButton(
                              tooltip: 'Map layers',
                              icon: Icons.layers_outlined,
                              onPressed: () => _openLayersSheet(state),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (!state.isListView)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: _buildBottomMapOverlay(state),
                ),
            ],
          );
        },
      ),
    );
  }

  double _topHeaderClearance(BuildContext context) {
    return MediaQuery.paddingOf(context).top + 114.h;
  }

  Widget _buildTopAppBar(ExploreState state) {
    final locationLabel = state.selectedLocation?.name ?? 'Set your location';
    final hasSearchQuery = state.searchQuery.trim().isNotEmpty;

    return Container(
      constraints: BoxConstraints(minHeight: 50.h),
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
      decoration: BoxDecoration(
        color: ResColors.white,
        borderRadius: BorderRadius.circular(28.r),
        border: Border.all(color: ResColors.searchBorder),
        boxShadow: [
          BoxShadow(
            color: ResColors.ink.withValues(alpha: 0.08),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          const CivicBrandLogo(showWordmark: false, emblemSize: 26),
          SizedBox(width: 10.w),
          Expanded(
            child: InkWell(
              onTap: () => _openSearchSheet(state),
              borderRadius: BorderRadius.circular(18.r),
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 2.h),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          state.selectedLocation?.isCurrentLocation == true
                              ? Icons.my_location
                              : Icons.location_on_outlined,
                          size: 13.r,
                          color: ResColors.primary,
                        ),
                        SizedBox(width: 4.w),
                        Expanded(
                          child: Text(
                            locationLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ResTextStyles.fieldLabel.copyWith(
                              fontSize: 12.sp,
                              color: ResColors.primary,
                              height: 1.1,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      hasSearchQuery
                          ? 'Filtering: "${state.searchQuery.trim()}"'
                          : state.hasSelectedLocation
                          ? 'Search issues or places'
                          : 'Search place or tap Ahmedabad map',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ResTextStyles.body.copyWith(
                        fontSize: 14.sp,
                        color: hasSearchQuery
                            ? ResColors.ink
                            : ResColors.placeholder,
                        height: 1.15,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Stack(
            clipBehavior: Clip.none,
            children: [
              IconButton(
                onPressed: () => _openFilterSheet(state),
                tooltip: 'Filter and sort',
                constraints: BoxConstraints.tightFor(width: 38.r, height: 38.r),
                padding: EdgeInsets.zero,
                icon: Icon(Icons.tune, size: 20.r, color: ResColors.ink),
              ),
              if (state.activeFilterCount > 0)
                Positioned(
                  right: 5.r,
                  top: 5.r,
                  child: Container(
                    width: 8.r,
                    height: 8.r,
                    decoration: const BoxDecoration(
                      color: ResColors.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(width: 4.w),
          CircleAvatar(
            radius: 16.r,
            backgroundColor: ResColors.avatarBg,
            child: Text(
              widget.userInitials,
              style: ResTextStyles.caption.copyWith(
                fontSize: 11.5.sp,
                fontWeight: FontWeight.w700,
                color: ResColors.avatarText,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryFilterStrip(ExploreState state) {
    return SizedBox(
      height: 38.h,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: 14.w),
        itemCount: IssueCategory.values.length,
        separatorBuilder: (_, _) => SizedBox(width: 8.w),
        itemBuilder: (context, index) {
          final category = IssueCategory.values[index];
          final isSelected = state.selectedCategory == category;

          return Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                unawaited(
                  AppTelemetry.logEvent(
                    'explore_category_select',
                    parameters: {'category': category.name},
                  ),
                );
                context.read<ExploreCubit>().selectCategory(category);
              },
              borderRadius: BorderRadius.circular(22.r),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 7.h),
                decoration: BoxDecoration(
                  color: isSelected ? ResColors.primary : ResColors.white,
                  borderRadius: BorderRadius.circular(22.r),
                  border: Border.all(
                    color: isSelected
                        ? ResColors.primary
                        : ResColors.chipBorder,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: ResColors.ink.withValues(alpha: 0.06),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      category.icon,
                      size: 16.r,
                      color: isSelected ? ResColors.white : category.color,
                    ),
                    SizedBox(width: 6.w),
                    Text(
                      category.label,
                      style: ResTextStyles.caption.copyWith(
                        fontSize: 12.5.sp,
                        fontWeight: FontWeight.w600,
                        color: isSelected ? ResColors.white : ResColors.ink,
                        height: 1.15,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildMapPickerBanner() {
    return Padding(
      padding: EdgeInsets.fromLTRB(14.w, 8.h, 14.w, 0),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: ResColors.toastBg,
          borderRadius: BorderRadius.circular(14.r),
        ),
        child: Row(
          children: [
            Icon(Icons.touch_app_outlined, size: 18.r, color: ResColors.white),
            SizedBox(width: 8.w),
            Expanded(
              child: Text(
                'Tap any spot on the map to explore nearby issues there.',
                style: ResTextStyles.caption.copyWith(
                  fontSize: 12.sp,
                  color: ResColors.white,
                ),
              ),
            ),
            TextButton(
              onPressed: () =>
                  context.read<ExploreCubit>().setMapPickingMode(false),
              child: const Text(
                'Cancel',
                style: TextStyle(color: ResColors.brandTeal),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLocationPermissionBanner(ExploreState state) {
    final isPermanent =
        state.locationStatus == LocationAccessStatus.deniedForever ||
        state.locationStatus == LocationAccessStatus.serviceDisabled;

    return Padding(
      padding: EdgeInsets.fromLTRB(14.w, 8.h, 14.w, 0),
      child: Container(
        padding: EdgeInsets.fromLTRB(12.w, 8.h, 6.w, 8.h),
        decoration: BoxDecoration(
          color: ResColors.noteBg,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(color: ResColors.primarySoftHover),
        ),
        child: Row(
          children: [
            Icon(
              Icons.location_off_outlined,
              size: 17.r,
              color: ResColors.noteText,
            ),
            SizedBox(width: 8.w),
            Expanded(
              child: Text(
                state.locationMessage ?? 'Enable GPS or choose a place.',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: ResTextStyles.caption.copyWith(
                  fontSize: 11.5.sp,
                  color: ResColors.noteText,
                  height: 1.25,
                ),
              ),
            ),
            TextButton(
              onPressed: () =>
                  _requestLocationAndRecenter(state, forceDialogOnDenied: true),
              style: TextButton.styleFrom(
                padding: EdgeInsets.symmetric(horizontal: 8.w),
                minimumSize: Size(0, 30.h),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                isPermanent ? 'Settings' : 'Enable',
                style: ResTextStyles.button.copyWith(
                  fontSize: 12.sp,
                  color: ResColors.primary,
                ),
              ),
            ),
            IconButton(
              onPressed: () =>
                  context.read<ExploreCubit>().dismissLocationBanner(),
              icon: Icon(Icons.close, size: 16.r, color: ResColors.noteText),
              constraints: BoxConstraints.tightFor(width: 28.r, height: 28.r),
              padding: EdgeInsets.zero,
              tooltip: 'Dismiss',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMapCircleButton({
    required String tooltip,
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return Material(
      color: ResColors.white,
      shape: const CircleBorder(),
      elevation: 3,
      shadowColor: ResColors.ink.withValues(alpha: 0.16),
      child: InkWell(
        onTap: onPressed,
        customBorder: const CircleBorder(),
        child: Tooltip(
          message: tooltip,
          child: SizedBox(
            width: 44.r,
            height: 44.r,
            child: Icon(icon, size: 21.r, color: ResColors.ink),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomMapOverlay(ExploreState state) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 14.w),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
                  decoration: BoxDecoration(
                    color: ResColors.white.withValues(alpha: 0.88),
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                  child: Text(
                    'OpenFreeMap · © OpenMapTiles · © OpenStreetMap',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ResTextStyles.caption.copyWith(
                      fontSize: 9.5.sp,
                      color: ResColors.mutedText,
                    ),
                  ),
                ),
              ),
              SizedBox(width: 8.w),
              _buildMapCircleButton(
                tooltip: 'Recenter to current location',
                icon: Icons.my_location,
                onPressed: () {
                  unawaited(AppTelemetry.logEvent('explore_recenter_location'));
                  unawaited(_requestLocationAndRecenter(state));
                },
              ),
            ],
          ),
        ),
        SizedBox(height: 10.h),
        if (!state.hasSelectedLocation)
          _buildChooseLocationCard(state)
        else ...[
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 14.w),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 12.w,
                      vertical: 6.h,
                    ),
                    decoration: BoxDecoration(
                      color: ResColors.white,
                      borderRadius: BorderRadius.circular(20.r),
                      border: Border.all(color: ResColors.line),
                      boxShadow: [
                        BoxShadow(
                          color: ResColors.ink.withValues(alpha: 0.08),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            'Nearby issues',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ResTextStyles.fieldLabel.copyWith(
                              fontSize: 12.5.sp,
                            ),
                          ),
                        ),
                        SizedBox(width: 6.w),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 7.w,
                            vertical: 1.h,
                          ),
                          decoration: BoxDecoration(
                            color: ResColors.canvasBg,
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                          child: Text(
                            '${state.visibleIssues.length}',
                            style: ResTextStyles.caption.copyWith(
                              fontSize: 11.5.sp,
                              fontWeight: FontWeight.w700,
                              color: ResColors.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(width: 8.w),
                Material(
                  color: ResColors.white,
                  borderRadius: BorderRadius.circular(20.r),
                  child: InkWell(
                    onTap: () =>
                        context.read<ExploreCubit>().toggleListView(true),
                    borderRadius: BorderRadius.circular(20.r),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 12.w,
                        vertical: 6.h,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20.r),
                        border: Border.all(color: ResColors.line),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'View all',
                            style: ResTextStyles.button.copyWith(
                              fontSize: 12.5.sp,
                              color: ResColors.primary,
                            ),
                          ),
                          SizedBox(width: 2.w),
                          Icon(
                            Icons.chevron_right,
                            size: 16.r,
                            color: ResColors.primary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 8.h),
          if (state.status == ExploreLoadStatus.loading &&
              state.allIssues.isEmpty)
            SizedBox(
              height: 106.h,
              child: const Center(child: CommonLoader()),
            )
          else if (state.status == ExploreLoadStatus.failure &&
              state.visibleIssues.isEmpty)
            _buildBottomNoticeCard(
              title: state.errorMessage ?? 'Could not load civic issues.',
              actionLabel: 'Retry',
              onAction: () => context.read<ExploreCubit>().retryLoadIssues(),
            )
          else if (state.allIssues.isEmpty)
            _buildBottomNoticeCard(
              title: 'Nothing reported nearby yet.',
              actionLabel: 'Refresh',
              onAction: () => context.read<ExploreCubit>().retryLoadIssues(),
            )
          else if (state.visibleIssues.isEmpty)
            _buildBottomNoticeCard(
              title: 'No issues match these filters nearby.',
              actionLabel: 'Reset filters',
              onAction: () => context.read<ExploreCubit>().resetFilters(),
            )
          else
            SizedBox(
              height: 112.h,
              child: PageView.builder(
                controller: _pageController,
                itemCount: state.visibleIssues.length,
                onPageChanged: (index) {
                  if (_ignorePageChange) return;
                  final issue = state.visibleIssues[index];
                  _lastSyncedIssueId = issue.id;
                  context.read<ExploreCubit>().selectIssue(
                    issue.id,
                    panMap: true,
                  );
                },
                itemBuilder: (context, index) {
                  final issue = state.visibleIssues[index];
                  final isSelected = issue.id == state.selectedIssueId;
                  return Padding(
                    padding: EdgeInsets.symmetric(horizontal: 5.w),
                    child: ExploreIssueCard(
                      key: ValueKey('explore-card-${issue.id}'),
                      issue: issue,
                      isSelected: isSelected,
                      onTap: () => _openIssueDetail(issue),
                      onBookmarkTap: () =>
                          context.read<ExploreCubit>().toggleBookmark(issue.id),
                      onSupportTap: () =>
                          context.read<ExploreCubit>().toggleSupport(issue.id),
                    ),
                  );
                },
              ),
            ),
        ],
        // Extra bottom clearance so HomeScreen's docked central Report FAB does
        // not obscure the active preview card.
        SizedBox(height: 18.h),
      ],
    );
  }

  Widget _buildChooseLocationCard(ExploreState state) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 14.w),
      child: Container(
        padding: EdgeInsets.all(14.r),
        decoration: BoxDecoration(
          color: ResColors.white,
          borderRadius: BorderRadius.circular(ResFonts.radiusCard.r),
          border: Border.all(color: ResColors.line),
          boxShadow: [
            BoxShadow(
              color: ResColors.ink.withValues(alpha: 0.1),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Choose your location to view nearby issues',
              style: ResTextStyles.h3.copyWith(fontSize: 15.sp),
            ),
            SizedBox(height: 4.h),
            Text(
              'Search a place, tap anywhere on the Ahmedabad map, or allow GPS access.',
              style: ResTextStyles.caption.copyWith(fontSize: 12.5.sp),
            ),
            SizedBox(height: 12.h),
            Row(
              children: [
                Expanded(
                  child: CommonButton(
                    label: 'Use GPS',
                    minHeight: 40,
                    onPressed: () => _requestLocationAndRecenter(
                      state,
                      forceDialogOnDenied: true,
                    ),
                  ),
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: CommonButton(
                    label: 'Search',
                    variant: CommonButtonVariant.soft,
                    minHeight: 40,
                    onPressed: () => _openSearchSheet(state),
                  ),
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: CommonButton(
                    label: 'Pick map',
                    variant: CommonButtonVariant.soft,
                    minHeight: 40,
                    onPressed: () =>
                        context.read<ExploreCubit>().setMapPickingMode(true),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomNoticeCard({
    required String title,
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 14.w),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
        decoration: BoxDecoration(
          color: ResColors.white,
          borderRadius: BorderRadius.circular(ResFonts.radiusCard.r),
          border: Border.all(color: ResColors.line),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: ResTextStyles.caption.copyWith(
                  fontSize: 13.sp,
                  color: ResColors.ink,
                ),
              ),
            ),
            SizedBox(width: 8.w),
            TextButton(onPressed: onAction, child: Text(actionLabel)),
          ],
        ),
      ),
    );
  }

  Widget _buildNearbyListView(ExploreState state) {
    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 8.h),
          child: Row(
            children: [
              Text(
                'Nearby issues',
                style: ResTextStyles.h2.copyWith(fontSize: 19.sp),
              ),
              SizedBox(width: 8.w),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
                decoration: BoxDecoration(
                  color: ResColors.canvasBg,
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Text(
                  '${state.visibleIssues.length}',
                  style: ResTextStyles.caption.copyWith(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w700,
                    color: ResColors.ink,
                  ),
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: () =>
                    context.read<ExploreCubit>().toggleListView(false),
                icon: Icon(Icons.map_outlined, size: 17.r),
                label: const Text('Map view'),
              ),
            ],
          ),
        ),
        Expanded(
          child: state.visibleIssues.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        state.allIssues.isEmpty
                            ? 'Nothing reported nearby yet.'
                            : 'No civic issues match the active filters.',
                        style: ResTextStyles.subtitle.copyWith(fontSize: 14.sp),
                      ),
                      SizedBox(height: 10.h),
                      TextButton(
                        onPressed: () => state.allIssues.isEmpty
                            ? context.read<ExploreCubit>().retryLoadIssues()
                            : context.read<ExploreCubit>().resetFilters(),
                        child: Text(
                          state.allIssues.isEmpty ? 'Refresh' : 'Reset filters',
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.separated(
                  padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 28.h),
                  itemCount: state.visibleIssues.length,
                  separatorBuilder: (_, _) => SizedBox(height: 10.h),
                  itemBuilder: (context, index) {
                    final issue = state.visibleIssues[index];
                    return ExploreIssueCard(
                      issue: issue,
                      isSelected: issue.id == state.selectedIssueId,
                      elevated: false,
                      onTap: () => _openIssueDetail(issue),
                      onBookmarkTap: () =>
                          context.read<ExploreCubit>().toggleBookmark(issue.id),
                      onSupportTap: () =>
                          context.read<ExploreCubit>().toggleSupport(issue.id),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
