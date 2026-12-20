import 'package:civic_connect/services/auth_session.dart';
import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_vector_tiles/flutter_map_vector_tiles.dart' as vt;
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:latlong2/latlong.dart' hide Path;

import 'package:civic_connect/res/res_colors.dart';
import 'package:civic_connect/res/res_fonts.dart';
import 'package:civic_connect/res/res_text_styles.dart';
import 'package:civic_connect/screens/auth/explore/models/explore_models.dart';
import 'package:civic_connect/screens/auth/explore/widgets/explore_map_view.dart';
import 'package:civic_connect/screens/auth/report/bloc/report_cubit.dart';
import 'package:civic_connect/screens/auth/report/bloc/report_state.dart';
import 'package:civic_connect/screens/auth/report/models/report_models.dart';
import 'package:civic_connect/screens/auth/report/repo/report_camera_service.dart';
import 'package:civic_connect/screens/auth/report/repo/report_repo.dart';
import 'package:civic_connect/services/app_permission_service.dart';
import 'package:civic_connect/services/app_telemetry.dart';
import 'package:civic_connect/services/explore_location_service.dart';
import 'package:civic_connect/utils/api/api_base_helper.dart';
import 'package:civic_connect/utils/constant.dart';
import 'package:civic_connect/utils/validators/validator.dart';
import 'package:civic_connect/widget/view/common_button.dart';
import 'package:civic_connect/widget/view/common_permission_dialog.dart';
import 'package:civic_connect/widget/view/common_textfield.dart';

import 'package:civic_connect/screens/auth/report/nearby_reports.dart';

/// Multi-step civic issue reporting screen:
/// - Step 1: Select & confirm incident location on an interactive OpenFreeMap.
/// - Step 2: Select category, fill details, capture photo with camera
///   permission handling, validate, and submit via [ReportCubit].
class ReportScreen extends StatelessWidget {
  /// Optional API helper forwarded to [ReportRepo].
  final ApiBaseHelper? apiHelper;

  /// Optional custom repository override.
  final ReportRepo? repo;

  /// Optional geolocation service override.
  final LocationService? locationService;

  /// Optional camera service override for tests.
  final ReportCameraService? cameraService;

  /// Optional permission service override for tests.
  final AppPermissionService permissionService;

  /// Optional map layer builder hook for offline widget tests.
  final ExploreMapLayerBuilder? mapLayerBuilder;

  /// Creates a [ReportScreen].
  const ReportScreen({
    super.key,
    this.apiHelper,
    this.repo,
    this.locationService,
    this.cameraService,
    this.permissionService = const AppPermissionService(),
    this.mapLayerBuilder,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ReportCubit>(
      create: (_) => ReportCubit(
        repo ?? ReportRepo(apiHelper ?? AuthSession.client()),
        locationService: locationService,
        cameraService: cameraService,
      )..initialize(),
      child: _ReportView(
        permissionService: permissionService,
        mapLayerBuilder: mapLayerBuilder,
      ),
    );
  }
}

class _ReportView extends StatefulWidget {
  final AppPermissionService permissionService;
  final ExploreMapLayerBuilder? mapLayerBuilder;

  const _ReportView({required this.permissionService, this.mapLayerBuilder});

  @override
  State<_ReportView> createState() => _ReportViewState();
}

class _ReportViewState extends State<_ReportView> {
  Future<void> _checkNearby() async {
    final cubit = context.read<ReportCubit>();
    final pin = cubit.state.selectedLocation;
    final decision = await showModalBottomSheet<NearbyDecision>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => NearbyReports(cubit: cubit, pin: pin),
    );
    if (!mounted) return;
    if (decision == NearbyDecision.supported) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Existing report supported. No new incident created.'),
        ),
      );
      Navigator.pop(context);
    } else if (decision == NearbyDecision.create) {
      final current = cubit.state.selectedLocation;
      if (pin.latitude != current.latitude ||
          pin.longitude != current.longitude) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Location changed. Confirm the new pin to check nearby reports.',
            ),
          ),
        );
        return;
      }
      cubit.confirmLocation();
    }
  }

  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _titleFocus = FocusNode();
  final _descriptionFocus = FocusNode();
  final _mapController = MapController();

  Future<vt.Style>? _styleFuture;
  vt.Style? _loadedStyle;
  int _lastCameraMoveTick = 0;

  @override
  void initState() {
    super.initState();
    unawaited(
      AppTelemetry.logScreenView(
        screenName: 'report_screen',
        screenClass: 'ReportScreen',
      ),
    );
    if (widget.mapLayerBuilder == null) {
      _styleFuture = vt.StyleReader(uri: ExploreMapLayerStyle.standard.styleUrl)
          .read()
          .then((style) {
            _loadedStyle = style;
            return style;
          });
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _titleFocus.dispose();
    _descriptionFocus.dispose();
    _mapController.dispose();
    _loadedStyle?.dispose();
    super.dispose();
  }

  void _moveMapSafely(LatLng target) {
    try {
      final zoom = _mapController.camera.zoom;
      _mapController.move(target, zoom < 14 ? 15.5 : zoom);
    } catch (_) {
      // Ignore if MapController is not yet attached.
    }
  }

  Future<void> _onRecenterPressed() async {
    final cubit = context.read<ReportCubit>();
    if (cubit.state.locationStatus == LocationAccessStatus.serviceDisabled) {
      await const GeolocatorLocationService().openLocationSettings();
      return;
    }

    final result = await ensureAppPermission(
      context: context,
      type: AppPermissionType.location,
      service: widget.permissionService,
      onGranted: () {
        if (mounted) {
          unawaited(cubit.recenterToCurrentLocation(requestPermission: false));
        }
      },
      onDenied: () {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text(
                'Location access denied. Tap anywhere on the map to place the pin manually.',
              ),
            ),
          );
      },
    );

    if (result == AppPermissionStatus.granted && mounted) {
      unawaited(cubit.recenterToCurrentLocation(requestPermission: false));
    }
  }

  Future<void> _onAddPhotoPressed() async {
    final cubit = context.read<ReportCubit>();
    await ensureAppPermission(
      context: context,
      type: AppPermissionType.camera,
      service: widget.permissionService,
      onGranted: () {
        if (mounted) {
          unawaited(cubit.capturePhotoFromCamera());
        }
      },
      onDenied: () {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text(
                'Camera permission is needed to capture an issue photo.',
              ),
            ),
          );
      },
    );
  }

  void _onSubmitPressed() {
    final formValid = _formKey.currentState?.validate() ?? false;
    // Always trigger cubit.submit validation even if form fields are invalid
    // so category/photo inline errors surface together cleanly.
    if (!formValid) {
      context.read<ReportCubit>().submit(
        title: _titleController.text,
        description: _descriptionController.text,
      );
      return;
    }
    FocusScope.of(context).unfocus();
    unawaited(AppTelemetry.logEvent('report_submit_attempt'));
    context.read<ReportCubit>().submit(
      title: _titleController.text,
      description: _descriptionController.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ReportCubit, ReportState>(
      listener: (context, state) {
        if (state.cameraMoveTick != _lastCameraMoveTick) {
          _lastCameraMoveTick = state.cameraMoveTick;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _moveMapSafely(state.selectedLocation.latLng);
          });
        }
        if (state.submitStatus == ReportSubmitStatus.failure &&
            state.errorMessage != null) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(state.errorMessage!)));
        } else if (state.submitStatus == ReportSubmitStatus.success &&
            state.submittedReport != null) {
          final report = state.submittedReport!;
          unawaited(
            AppTelemetry.logEvent(
              'report_submit_success',
              parameters: {
                'code': report.code,
                'category': report.category.name,
              },
            ),
          );
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text('Issue ${report.code} submitted successfully.'),
              ),
            );
          Navigator.of(context).pop(report);
        }
      },
      builder: (context, state) {
        return Scaffold(
          backgroundColor: ResColors.canvasBg,
          appBar: AppBar(
            backgroundColor: ResColors.white,
            surfaceTintColor: Colors.transparent,
            leading: IconButton(
              onPressed: () {
                if (state.step == ReportStep.fillDetails) {
                  context.read<ReportCubit>().editLocation();
                } else {
                  Navigator.of(context).pop();
                }
              },
              icon: const Icon(Icons.arrow_back, color: ResColors.ink),
              tooltip: 'Back',
            ),
            title: Text(
              'Report',
              style: ResTextStyles.h2.copyWith(fontSize: 19.sp),
            ),
            bottom: PreferredSize(
              preferredSize: Size.fromHeight(1.h),
              child: Container(height: 1.h, color: ResColors.line),
            ),
          ),
          body: state.step == ReportStep.pickLocation
              ? _buildStepOneMap(context, state)
              : _buildStepTwoForm(context, state),
        );
      },
    );
  }

  Widget _buildStepOneMap(BuildContext context, ReportState state) {
    return Stack(
      children: [
        Positioned.fill(
          child: FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: state.selectedLocation.latLng,
              initialZoom: 15.5,
              minZoom: 3.0,
              maxZoom: 20.0,
              backgroundColor: const Color(0xFFEAECEF),
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
              ),
              onTap: (_, point) {
                context.read<ReportCubit>().pickMapPoint(point);
                _moveMapSafely(point);
              },
            ),
            children: [
              if (widget.mapLayerBuilder != null)
                widget.mapLayerBuilder!(
                  context,
                  ExploreMapLayerStyle.standard,
                  true,
                )
              else
                FutureBuilder<vt.Style>(
                  future: _styleFuture,
                  builder: (_, snapshot) {
                    if (snapshot.hasError || snapshot.data == null) {
                      return const ColoredBox(color: ResColors.canvasBg);
                    }
                    final style = snapshot.data!;
                    return vt.VectorTileLayer(
                      theme: style.theme,
                      tileProviders: style.providers,
                      rasterSources: style.rasterSources,
                      sprites: style.sprites,
                      glyphs: style.glyphs,
                      showLabels: true,
                    );
                  },
                ),
              MarkerLayer(
                markers: [
                  Marker(
                    key: const ValueKey('report-location-pin'),
                    point: state.selectedLocation.latLng,
                    width: 46.r,
                    height: 54.r,
                    alignment: Alignment.bottomCenter,
                    child: Icon(
                      Icons.location_on,
                      size: 42.r,
                      color: ResColors.primary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Positioned(
          top: 12.h,
          left: 14.w,
          right: 14.w,
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
            decoration: BoxDecoration(
              color: ResColors.white.withValues(alpha: 0.95),
              borderRadius: BorderRadius.circular(14.r),
              border: Border.all(color: ResColors.line),
              boxShadow: [
                BoxShadow(
                  color: ResColors.ink.withValues(alpha: 0.08),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Icon(
                  Icons.touch_app_outlined,
                  size: 18.r,
                  color: ResColors.primary,
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: Text(
                    'Step 1 of 2 · Tap anywhere on the map to adjust the issue location',
                    style: ResTextStyles.caption.copyWith(
                      fontSize: 12.sp,
                      color: ResColors.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.only(right: 14.w, bottom: 10.h),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Material(
                      color: ResColors.white,
                      shape: const CircleBorder(),
                      elevation: 3,
                      child: InkWell(
                        onTap: _onRecenterPressed,
                        customBorder: const CircleBorder(),
                        child: Tooltip(
                          message: 'Use current location',
                          child: SizedBox(
                            width: 46.r,
                            height: 46.r,
                            child: Icon(
                              Icons.my_location,
                              size: 22.r,
                              color: ResColors.primary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Container(
                  margin: EdgeInsets.fromLTRB(14.w, 0, 14.w, 14.h),
                  padding: EdgeInsets.all(16.r),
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
                      Row(
                        children: [
                          Icon(
                            Icons.place,
                            size: 18.r,
                            color: ResColors.primary,
                          ),
                          SizedBox(width: 6.w),
                          Expanded(
                            child: Text(
                              state.selectedLocation.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ResTextStyles.fieldLabel.copyWith(
                                fontSize: 13.5.sp,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 12.h),
                      CommonButton(
                        label: 'Confirm Location',
                        onPressed: _checkNearby,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStepTwoForm(BuildContext context, ReportState state) {
    final isSubmitting = state.submitStatus == ReportSubmitStatus.submitting;
    final safeBottom = MediaQuery.paddingOf(context).bottom;

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppConstants.railMaxWidth,
          ),
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 24.h + safeBottom),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: EdgeInsets.all(12.r),
                    decoration: BoxDecoration(
                      color: ResColors.white,
                      borderRadius: BorderRadius.circular(
                        ResFonts.radiusInput.r,
                      ),
                      border: Border.all(color: ResColors.line),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 17.r,
                          backgroundColor: ResColors.primarySoft,
                          child: Icon(
                            Icons.location_on_outlined,
                            size: 18.r,
                            color: ResColors.primary,
                          ),
                        ),
                        SizedBox(width: 10.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Confirmed location',
                                style: ResTextStyles.caption.copyWith(
                                  fontSize: 11.5.sp,
                                ),
                              ),
                              Text(
                                state.selectedLocation.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: ResTextStyles.fieldLabel.copyWith(
                                  fontSize: 13.5.sp,
                                ),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: isSubmitting
                              ? null
                              : () =>
                                    context.read<ReportCubit>().editLocation(),
                          child: const Text('Change'),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 18.h),
                  Text(
                    'Issue category',
                    style: ResTextStyles.fieldLabel.copyWith(fontSize: 14.sp),
                  ),
                  SizedBox(height: 10.h),
                  Wrap(
                    spacing: 8.w,
                    runSpacing: 8.h,
                    children: ReportIssueCategory.values.map((cat) {
                      final isSelected = state.selectedCategory == cat;
                      return InkWell(
                        onTap: isSubmitting
                            ? null
                            : () => context.read<ReportCubit>().selectCategory(
                                cat,
                              ),
                        borderRadius: BorderRadius.circular(24.r),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: EdgeInsets.symmetric(
                            horizontal: 12.w,
                            vertical: 8.h,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? ResColors.primary
                                : ResColors.white,
                            borderRadius: BorderRadius.circular(24.r),
                            border: Border.all(
                              color: isSelected
                                  ? ResColors.primary
                                  : ResColors.chipBorder,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                cat.icon,
                                size: 16.r,
                                color: isSelected ? ResColors.white : cat.color,
                              ),
                              SizedBox(width: 6.w),
                              Text(
                                cat.label,
                                style: ResTextStyles.caption.copyWith(
                                  fontSize: 12.5.sp,
                                  fontWeight: FontWeight.w600,
                                  color: isSelected
                                      ? ResColors.white
                                      : ResColors.ink,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  if (state.categoryError != null) ...[
                    SizedBox(height: 6.h),
                    Text(
                      state.categoryError!,
                      style: ResTextStyles.caption.copyWith(
                        fontSize: 12.sp,
                        color: ResColors.statusReportedText,
                      ),
                    ),
                  ],
                  SizedBox(height: 18.h),
                  Text(
                    'How serious is it? (optional)',
                    style: ResTextStyles.fieldLabel.copyWith(fontSize: 14.sp),
                  ),
                  SizedBox(height: 10.h),
                  Wrap(
                    spacing: 8.w,
                    runSpacing: 8.h,
                    children: IssueSeverity.values.map((severity) {
                      final isSelected = state.selectedSeverity == severity;
                      return InkWell(
                        onTap: isSubmitting
                            ? null
                            : () => context.read<ReportCubit>().selectSeverity(
                                severity,
                              ),
                        borderRadius: BorderRadius.circular(24.r),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: EdgeInsets.symmetric(
                            horizontal: 12.w,
                            vertical: 8.h,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? severity.accentColor
                                : ResColors.white,
                            borderRadius: BorderRadius.circular(24.r),
                            border: Border.all(
                              color: isSelected
                                  ? severity.accentColor
                                  : ResColors.chipBorder,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 8.r,
                                height: 8.r,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isSelected
                                      ? ResColors.white
                                      : severity.accentColor,
                                ),
                              ),
                              SizedBox(width: 6.w),
                              Text(
                                severity.label,
                                style: ResTextStyles.caption.copyWith(
                                  fontSize: 12.5.sp,
                                  fontWeight: FontWeight.w600,
                                  color: isSelected
                                      ? ResColors.white
                                      : ResColors.ink,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  SizedBox(height: 6.h),
                  Text(
                    state.selectedSeverity == IssueSeverity.critical
                        ? 'Critical reports show as unverified until an officer or residents confirm them.'
                        : 'Leave this empty and the category decides.',
                    style: ResTextStyles.caption.copyWith(
                      fontSize: 12.sp,
                      color: ResColors.slate,
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: state.dangerToLife,
                    onChanged: isSubmitting
                        ? null
                        : context.read<ReportCubit>().setDangerToLife,
                    title: Text(
                      'Is anyone in danger right now?',
                      style: ResTextStyles.fieldLabel.copyWith(fontSize: 14.sp),
                    ),
                    subtitle: Text(
                      'For example exposed wires, a deep open hole or flooding. Marks the report at least High.',
                      style: ResTextStyles.caption.copyWith(
                        fontSize: 12.sp,
                        color: ResColors.slate,
                      ),
                    ),
                  ),
                  SizedBox(height: 12.h),
                  CommonTextField(
                    key: const ValueKey('Issue title'),
                    title: 'Issue title',
                    controller: _titleController,
                    focusNode: _titleFocus,
                    hint: 'e.g. Deep pothole near school gate',
                    enabled: !isSubmitting,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.next,
                    validator: (v) =>
                        Validator.isEmpty(v, fieldName: 'Issue title'),
                    onFieldSubmitted: (_) => _descriptionFocus.requestFocus(),
                  ),
                  SizedBox(height: 16.h),
                  CommonTextField(
                    key: const ValueKey('Description'),
                    title: 'Description',
                    controller: _descriptionController,
                    focusNode: _descriptionFocus,
                    hint: 'Explain what happened and any helpful landmarks...',
                    maxLines: 3,
                    minLines: 3,
                    enabled: !isSubmitting,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.done,
                    validator: (v) =>
                        Validator.isEmpty(v, fieldName: 'Description'),
                  ),
                  SizedBox(height: 18.h),
                  Text(
                    'Photo evidence',
                    style: ResTextStyles.fieldLabel.copyWith(fontSize: 14.sp),
                  ),
                  SizedBox(height: 8.h),
                  _buildPhotoSection(context, state, isSubmitting),
                  if (state.photoError != null) ...[
                    SizedBox(height: 6.h),
                    Text(
                      state.photoError!,
                      style: ResTextStyles.caption.copyWith(
                        fontSize: 12.sp,
                        color: ResColors.statusReportedText,
                      ),
                    ),
                  ],
                  SizedBox(height: 24.h),
                  CommonButton(
                    label: 'Submit issue',
                    isLoading: isSubmitting,
                    onPressed: _onSubmitPressed,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPhotoSection(
    BuildContext context,
    ReportState state,
    bool isSubmitting,
  ) {
    final photo = state.photo;
    if (photo == null) {
      return InkWell(
        onTap: isSubmitting ? null : _onAddPhotoPressed,
        borderRadius: BorderRadius.circular(ResFonts.radiusCard.r),
        child: Container(
          padding: EdgeInsets.symmetric(vertical: 22.h, horizontal: 16.w),
          decoration: BoxDecoration(
            color: ResColors.white,
            borderRadius: BorderRadius.circular(ResFonts.radiusCard.r),
            border: Border.all(
              color: state.photoError != null
                  ? ResColors.statusReportedAccent
                  : ResColors.inputBorder,
            ),
          ),
          child: Column(
            children: [
              CircleAvatar(
                radius: 22.r,
                backgroundColor: ResColors.primarySoft,
                child: Icon(
                  Icons.add_a_photo_outlined,
                  size: 22.r,
                  color: ResColors.primary,
                ),
              ),
              SizedBox(height: 10.h),
              Text(
                'Add Photo',
                style: ResTextStyles.button.copyWith(
                  fontSize: 14.sp,
                  color: ResColors.primary,
                ),
              ),
              SizedBox(height: 4.h),
              Text(
                'Capture an on-the-spot camera photo of the issue.',
                textAlign: TextAlign.center,
                style: ResTextStyles.caption.copyWith(fontSize: 12.sp),
              ),
            ],
          ),
        ),
      );
    }

    final hasLocalFile = !kIsWeb && File(photo.path).existsSync();

    return Container(
      padding: EdgeInsets.all(12.r),
      decoration: BoxDecoration(
        color: ResColors.white,
        borderRadius: BorderRadius.circular(ResFonts.radiusCard.r),
        border: Border.all(color: ResColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12.r),
            child: Container(
              height: 160.h,
              color: ResColors.infoCardBg,
              child: hasLocalFile
                  ? Image.file(
                      File(photo.path),
                      fit: BoxFit.cover,
                      width: double.infinity,
                    )
                  : Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.photo_camera_outlined,
                            size: 36.r,
                            color: ResColors.primary,
                          ),
                          SizedBox(height: 6.h),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 12.w),
                            child: Text(
                              photo.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ResTextStyles.caption.copyWith(
                                fontSize: 12.5.sp,
                                color: ResColors.ink,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ),
          SizedBox(height: 10.h),
          Row(
            children: [
              Expanded(
                child: CommonButton(
                  label: 'Replace',
                  variant: CommonButtonVariant.soft,
                  minHeight: 40,
                  onPressed: isSubmitting ? null : _onAddPhotoPressed,
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: CommonButton(
                  label: 'Remove',
                  variant: CommonButtonVariant.soft,
                  minHeight: 40,
                  onPressed: isSubmitting
                      ? null
                      : () => context.read<ReportCubit>().removePhoto(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
