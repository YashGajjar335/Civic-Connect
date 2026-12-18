import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:civic_connect/res/res_colors.dart';
import 'package:civic_connect/res/res_fonts.dart';
import 'package:civic_connect/res/res_text_styles.dart';
import 'package:civic_connect/screens/auth/explore/bloc/explore_cubit.dart';
import 'package:civic_connect/screens/auth/explore/bloc/explore_state.dart';
import 'package:civic_connect/screens/auth/explore/models/explore_models.dart';

/// Opens the combined Place Autocomplete & Issue Search bottom sheet allowing
/// users to switch location via GPS, search/autocomplete, or map picking, or
/// jump directly to matching civic issues.
Future<void> showExploreSearchSheet({
  required BuildContext context,
  required ExploreCubit cubit,
  required ValueChanged<ExploreIssue> onIssuePicked,
  VoidCallback? onUseCurrentLocation,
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
      child: _ExploreSearchSheet(
        onIssuePicked: onIssuePicked,
        onUseCurrentLocation: onUseCurrentLocation,
      ),
    ),
  );
}

class _ExploreSearchSheet extends StatefulWidget {
  final ValueChanged<ExploreIssue> onIssuePicked;
  final VoidCallback? onUseCurrentLocation;

  const _ExploreSearchSheet({
    required this.onIssuePicked,
    this.onUseCurrentLocation,
  });

  @override
  State<_ExploreSearchSheet> createState() => _ExploreSearchSheetState();
}

class _ExploreSearchSheetState extends State<_ExploreSearchSheet> {
  late final TextEditingController _controller;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    final cubit = context.read<ExploreCubit>();
    _controller = TextEditingController(text: cubit.state.searchQuery);
    unawaited(cubit.searchPlaces(_controller.text));
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    final cubit = context.read<ExploreCubit>();
    cubit.updateSearchQuery(value);
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 260), () {
      if (mounted) {
        cubit.searchPlaces(value);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final viewInsetsBottom = MediaQuery.viewInsetsOf(context).bottom;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.85;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: viewInsetsBottom),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(20.w, 14.h, 12.w, 8.h),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Search issues or places',
                        style: ResTextStyles.h2.copyWith(fontSize: 18.sp),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: Icon(
                        Icons.close,
                        size: 22.r,
                        color: ResColors.slate,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 20.w),
                child: TextField(
                  controller: _controller,
                  autofocus: true,
                  onChanged: _onQueryChanged,
                  style: ResTextStyles.body.copyWith(fontSize: 14.5.sp),
                  decoration: InputDecoration(
                    hintText: 'Search neighborhood, road, or issue...',
                    prefixIcon: Icon(
                      Icons.search,
                      size: 20.r,
                      color: ResColors.slate,
                    ),
                    suffixIcon: _controller.text.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _controller.clear();
                              _onQueryChanged('');
                            },
                            icon: Icon(
                              Icons.clear,
                              size: 18.r,
                              color: ResColors.slate,
                            ),
                          )
                        : null,
                    filled: true,
                    fillColor: ResColors.fieldBg,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 14.w,
                      vertical: 12.h,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14.r),
                      borderSide: const BorderSide(
                        color: ResColors.inputBorder,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14.r),
                      borderSide: const BorderSide(
                        color: ResColors.inputBorder,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14.r),
                      borderSide: const BorderSide(
                        color: ResColors.primary,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(height: 10.h),
              Flexible(
                child: BlocBuilder<ExploreCubit, ExploreState>(
                  builder: (context, state) {
                    final matchingIssues = state.visibleIssues.take(4).toList();
                    return ListView(
                      shrinkWrap: true,
                      padding: EdgeInsets.fromLTRB(20.w, 4.h, 20.w, 20.h),
                      children: [
                        _buildQuickActionTile(
                          icon: Icons.my_location,
                          iconColor: ResColors.primary,
                          title: 'Use current GPS location',
                          subtitle: 'Center map and sort by live distance',
                          onTap: () {
                            Navigator.of(context).pop();
                            if (widget.onUseCurrentLocation != null) {
                              widget.onUseCurrentLocation!();
                            } else {
                              context
                                  .read<ExploreCubit>()
                                  .recenterToCurrentLocation();
                            }
                          },
                        ),
                        _buildQuickActionTile(
                          icon: Icons.add_location_alt_outlined,
                          iconColor: ResColors.brandTeal,
                          title: 'Choose location on map',
                          subtitle: 'Tap any point on the map to explore there',
                          onTap: () {
                            Navigator.of(context).pop();
                            context.read<ExploreCubit>().setMapPickingMode(
                              true,
                            );
                          },
                        ),
                        SizedBox(height: 10.h),
                        Row(
                          children: [
                            Text(
                              'Places & neighborhoods',
                              style: ResTextStyles.fieldLabel.copyWith(
                                fontSize: 13.sp,
                              ),
                            ),
                            if (state.isSearchingLocations) ...[
                              SizedBox(width: 8.w),
                              SizedBox(
                                width: 12.r,
                                height: 12.r,
                                child: const CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            ],
                          ],
                        ),
                        SizedBox(height: 6.h),
                        if (state.locationSuggestions.isEmpty)
                          Padding(
                            padding: EdgeInsets.symmetric(vertical: 8.h),
                            child: Text(
                              'No matching places found. Long-press or tap the map to choose any point.',
                              style: ResTextStyles.caption.copyWith(
                                fontSize: 12.sp,
                              ),
                            ),
                          )
                        else
                          ...state.locationSuggestions.map(
                            (place) => ListTile(
                              contentPadding: EdgeInsets.zero,
                              dense: true,
                              leading: CircleAvatar(
                                radius: 17.r,
                                backgroundColor: ResColors.primarySoft,
                                child: Icon(
                                  Icons.location_on_outlined,
                                  size: 18.r,
                                  color: ResColors.primary,
                                ),
                              ),
                              title: Text(
                                place.name,
                                style: ResTextStyles.fieldLabel.copyWith(
                                  fontSize: 13.5.sp,
                                ),
                              ),
                              subtitle: Text(
                                place.subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: ResTextStyles.caption.copyWith(
                                  fontSize: 12.sp,
                                ),
                              ),
                              trailing: state.selectedLocation?.id == place.id
                                  ? Icon(
                                      Icons.check_circle,
                                      size: 18.r,
                                      color: ResColors.primary,
                                    )
                                  : null,
                              onTap: () {
                                Navigator.of(context).pop();
                                context.read<ExploreCubit>().selectLocation(
                                  place,
                                );
                              },
                            ),
                          ),
                        if (matchingIssues.isNotEmpty) ...[
                          SizedBox(height: 12.h),
                          Text(
                            'Matching civic issues',
                            style: ResTextStyles.fieldLabel.copyWith(
                              fontSize: 13.sp,
                            ),
                          ),
                          SizedBox(height: 6.h),
                          ...matchingIssues.map(
                            (issue) => ListTile(
                              contentPadding: EdgeInsets.zero,
                              dense: true,
                              leading: CircleAvatar(
                                radius: 17.r,
                                backgroundColor: issue.category.color
                                    .withValues(alpha: 0.14),
                                child: Icon(
                                  issue.category.icon,
                                  size: 17.r,
                                  color: issue.category.color,
                                ),
                              ),
                              title: Text(
                                issue.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: ResTextStyles.fieldLabel.copyWith(
                                  fontSize: 13.5.sp,
                                ),
                              ),
                              subtitle: Text(
                                '${issue.address} · ${issue.formattedDistance()}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: ResTextStyles.caption.copyWith(
                                  fontSize: 12.sp,
                                ),
                              ),
                              onTap: () {
                                Navigator.of(context).pop();
                                widget.onIssuePicked(issue);
                              },
                            ),
                          ),
                        ],
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickActionTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      leading: CircleAvatar(
        radius: 17.r,
        backgroundColor: iconColor.withValues(alpha: 0.12),
        child: Icon(icon, size: 18.r, color: iconColor),
      ),
      title: Text(
        title,
        style: ResTextStyles.fieldLabel.copyWith(fontSize: 13.5.sp),
      ),
      subtitle: Text(
        subtitle,
        style: ResTextStyles.caption.copyWith(fontSize: 12.sp),
      ),
      onTap: onTap,
    );
  }
}
