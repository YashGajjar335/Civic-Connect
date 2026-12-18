import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:civic_connect/res/res_colors.dart';
import 'package:civic_connect/res/res_fonts.dart';
import 'package:civic_connect/res/res_text_styles.dart';
import 'package:civic_connect/screens/auth/explore/repo/explore_repo.dart';
import 'package:civic_connect/screens/auth/explore/widgets/explore_issue_card.dart';
import 'package:civic_connect/screens/auth/saved/bloc/saved_cubit.dart';
import 'package:civic_connect/screens/auth/saved/bloc/saved_state.dart';
import 'package:civic_connect/screens/auth/saved/repo/saved_repo.dart';
import 'package:civic_connect/services/app_telemetry.dart';
import 'package:civic_connect/utils/api/api_base_helper.dart';
import 'package:civic_connect/utils/validators/validator.dart';
import 'package:civic_connect/widget/ui/common_loader.dart';
import 'package:civic_connect/widget/view/common_button.dart';
import 'package:civic_connect/widget/view/common_textfield.dart';

/// Dashboard tab screen managing saved neighborhood alert locations and
/// followed civic issues.
class SavedScreen extends StatefulWidget {
  /// Optional prebuilt repository for testing.
  final SavedRepo? repo;

  /// API helper used when [repo] is not supplied.
  final ApiBaseHelper? apiHelper;

  /// Whether this tab is currently visible. Reloads data when it turns true.
  final bool isActive;

  /// Creates a [SavedScreen].
  const SavedScreen({
    super.key,
    this.repo,
    this.apiHelper,
    this.isActive = false,
  });

  @override
  State<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends State<SavedScreen> {
  late final SavedCubit _cubit;
  StreamSubscription<String?>? _errorSub;

  @override
  void initState() {
    super.initState();
    _cubit = SavedCubit(
      widget.repo ?? SavedRepo(widget.apiHelper ?? ApiBaseHelper()),
    )..initialize();
    _errorSub = _cubit.stream
        .map((state) => state.errorMessage)
        .distinct()
        .listen((message) {
          if (message == null || !mounted) return;
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(message)));
        });
    unawaited(
      AppTelemetry.logScreenView(
        screenName: 'saved_screen',
        screenClass: 'SavedScreen',
      ),
    );
  }

  @override
  void didUpdateWidget(covariant SavedScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) {
      unawaited(_cubit.refresh());
    }
  }

  @override
  void dispose() {
    unawaited(_errorSub?.cancel());
    _cubit.close();
    super.dispose();
  }

  Future<void> _openAddPlaceSheet() async {
    final formKey = GlobalKey<FormState>();
    final labelController = TextEditingController(text: 'Work');
    final areaController = TextEditingController(
      text: ExploreRepo.curatedLocations[2].name,
    );

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ResColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(ResFonts.radiusDialog.r),
        ),
      ),
      builder: (sheetContext) {
        final bottomInset = MediaQuery.viewInsetsOf(sheetContext).bottom;
        return SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.only(bottom: bottomInset),
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(20.w, 18.h, 20.w, 20.h),
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Add alert place',
                            style: ResTextStyles.h2.copyWith(fontSize: 18.sp),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(sheetContext).pop(false),
                          icon: Icon(Icons.close, size: 22.r),
                        ),
                      ],
                    ),
                    SizedBox(height: 10.h),
                    CommonTextField(
                      title: 'Place label',
                      controller: labelController,
                      hint: 'e.g. Home, Work, College',
                      validator: (v) =>
                          Validator.isEmpty(v, fieldName: 'Place label'),
                    ),
                    SizedBox(height: 12.h),
                    CommonTextField(
                      title: 'Neighborhood or road',
                      controller: areaController,
                      hint: 'e.g. Near LP Savani Road',
                      validator: (v) =>
                          Validator.isEmpty(v, fieldName: 'Neighborhood'),
                    ),
                    SizedBox(height: 18.h),
                    CommonButton(
                      label: 'Save alert location',
                      onPressed: () {
                        if (!(formKey.currentState?.validate() ?? false)) return;
                        Navigator.of(sheetContext).pop(true);
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );

    final label = labelController.text;
    final area = areaController.text;
    labelController.dispose();
    areaController.dispose();

    if (!mounted || confirmed != true) return;
    await _cubit.addPlace(label: label, areaSubtitle: area);
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _cubit,
      child: Scaffold(
        backgroundColor: ResColors.white,
        appBar: AppBar(
          backgroundColor: ResColors.white,
          surfaceTintColor: Colors.transparent,
          title: Text(
            'Saved',
            style: ResTextStyles.h2.copyWith(fontSize: 19.sp),
          ),
          bottom: PreferredSize(
            preferredSize: Size.fromHeight(1.h),
            child: Container(height: 1.h, color: ResColors.line),
          ),
        ),
        body: BlocBuilder<SavedCubit, SavedState>(
          builder: (context, state) {
            if (state.status == SavedLoadStatus.loading) {
              return const Center(child: CommonLoader());
            }

            return ListView(
              padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 28.h),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Alert locations',
                        style: ResTextStyles.h3.copyWith(fontSize: 17.sp),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _openAddPlaceSheet,
                      icon: Icon(Icons.add, size: 17.r),
                      label: const Text('Add place'),
                      style: TextButton.styleFrom(
                        foregroundColor: ResColors.primary,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 8.h),
                if (state.alertPlaces.isEmpty)
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 12.h),
                    child: Text(
                      'No alert locations saved yet. Tap + Add place to monitor your neighborhood.',
                      style: ResTextStyles.subtitle.copyWith(fontSize: 13.sp),
                    ),
                  )
                else
                  ...state.alertPlaces.map(_buildPlaceTile),
                Divider(height: 28.h, color: ResColors.line),
                Text(
                  'Following · ${state.followedIssues.length}',
                  style: ResTextStyles.h3.copyWith(fontSize: 17.sp),
                ),
                SizedBox(height: 12.h),
                if (state.followedIssues.isEmpty)
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 16.h),
                    child: Text(
                      'You are not following any issues yet. Bookmark issues from Explore to track updates here.',
                      style: ResTextStyles.subtitle.copyWith(fontSize: 13.5.sp),
                    ),
                  )
                else
                  ...state.followedIssues.map(
                    (issue) => Padding(
                      padding: EdgeInsets.only(bottom: 12.h),
                      child: ExploreIssueCard(
                        issue: issue,
                        elevated: false,
                        onTap: () {
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(
                              SnackBar(
                                content: Text(
                                  '${issue.title} · ${issue.status.label}',
                                ),
                              ),
                            );
                        },
                        onBookmarkTap: () => _cubit.unfollowIssue(issue.id),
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

  Widget _buildPlaceTile(SavedAlertPlace place) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8.h),
      child: Row(
        children: [
          Container(
            width: 42.r,
            height: 42.r,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: ResColors.primarySoft,
            ),
            child: Icon(
              Icons.home_outlined,
              size: 20.r,
              color: ResColors.primary,
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  place.label,
                  style: ResTextStyles.fieldLabel.copyWith(fontSize: 14.5.sp),
                ),
                SizedBox(height: 2.h),
                Text(
                  '${place.areaSubtitle} · ${place.radiusMeters} m',
                  style: ResTextStyles.caption.copyWith(fontSize: 12.5.sp),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => _cubit.removePlace(place.id),
            tooltip: 'Remove place',
            icon: Icon(
              Icons.delete_outline,
              size: 20.r,
              color: ResColors.slate,
            ),
          ),
        ],
      ),
    );
  }
}
