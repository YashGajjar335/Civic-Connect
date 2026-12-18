import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:civic_connect/res/res_colors.dart';
import 'package:civic_connect/res/res_fonts.dart';
import 'package:civic_connect/res/res_text_styles.dart';
import 'package:civic_connect/services/app_permission_service.dart';
import 'package:civic_connect/services/app_telemetry.dart';
import 'package:civic_connect/widget/view/common_button.dart';

/// Requests a runtime permission and orchestrates the complete UX flow:
/// 1. Checks/requests via the native OS dialog.
/// 2. Invokes [onGranted] immediately when granted.
/// 3. Handles simple denial via [onDenied] unless [showDialogOnDenied] is true.
/// 4. Opens [CommonPermissionDialog] when permanently denied (or forced),
///    re-checking status automatically when returning from App Settings and
///    resuming [onGranted] if enabled.
Future<AppPermissionStatus> ensureAppPermission({
  required BuildContext context,
  AppPermissionType? type,
  AppPermissionConfig? config,
  AppPermissionService service = const AppPermissionService(),
  VoidCallback? onGranted,
  VoidCallback? onDenied,
  bool showDialogOnDenied = false,
}) async {
  assert(
    type != null || config != null,
    'Provide either an AppPermissionType or a custom AppPermissionConfig.',
  );
  final resolvedConfig = config ?? AppPermissionConfig.fromType(type!);

  final status = await service.requestPermission(resolvedConfig.permission);
  if (status == AppPermissionStatus.granted) {
    onGranted?.call();
    return AppPermissionStatus.granted;
  }

  if (status == AppPermissionStatus.denied && !showDialogOnDenied) {
    onDenied?.call();
    return AppPermissionStatus.denied;
  }

  if (!context.mounted) return status;

  unawaited(
    AppTelemetry.logEvent(
      'permission_settings_dialog_open',
      parameters: {'title': resolvedConfig.title},
    ),
  );

  final grantedAfterSettings = await showCommonPermissionDialog(
    context: context,
    config: resolvedConfig,
    service: service,
  );

  if (grantedAfterSettings == true) {
    onGranted?.call();
    return AppPermissionStatus.granted;
  }

  onDenied?.call();
  return await service.checkStatus(resolvedConfig.permission);
}

/// Displays [CommonPermissionDialog] directly with configurable title,
/// rationale, numbered Settings steps, and automatic resume verification.
Future<bool?> showCommonPermissionDialog({
  required BuildContext context,
  required AppPermissionConfig config,
  AppPermissionService service = const AppPermissionService(),
}) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (_) => CommonPermissionDialog(config: config, service: service),
  );
}

/// Universal, overflow-safe permission guidance dialog supporting any feature
/// permission across Android and iOS, automatically re-checking status on
/// [AppLifecycleState.resumed] after visiting App Settings.
class CommonPermissionDialog extends StatefulWidget {
  /// Dynamic permission title, description, and platform instructions.
  final AppPermissionConfig config;

  /// Service used to open App Settings and verify permission on resume.
  final AppPermissionService service;

  /// Creates a [CommonPermissionDialog].
  const CommonPermissionDialog({
    super.key,
    required this.config,
    this.service = const AppPermissionService(),
  });

  @override
  State<CommonPermissionDialog> createState() => _CommonPermissionDialogState();
}

class _CommonPermissionDialogState extends State<CommonPermissionDialog>
    with WidgetsBindingObserver {
  bool _awaitingSettingsReturn = false;
  bool _stillDeniedAfterReturn = false;
  bool _openingSettings = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _awaitingSettingsReturn) {
      unawaited(_recheckPermissionAfterSettings());
    }
  }

  Future<void> _recheckPermissionAfterSettings() async {
    _awaitingSettingsReturn = false;
    final status = await widget.service.checkStatus(widget.config.permission);
    if (!mounted) return;

    if (status == AppPermissionStatus.granted) {
      unawaited(
        AppTelemetry.logEvent(
          'permission_granted_after_settings',
          parameters: {'title': widget.config.title},
        ),
      );
      Navigator.of(context).pop(true);
      return;
    }

    setState(() {
      _stillDeniedAfterReturn = true;
    });
  }

  Future<void> _onOpenSettingsPressed() async {
    setState(() {
      _openingSettings = true;
      _awaitingSettingsReturn = true;
    });
    unawaited(
      AppTelemetry.logEvent(
        'permission_open_settings',
        parameters: {'title': widget.config.title},
      ),
    );
    final opened = await widget.service.openAppSettings();
    if (!mounted) return;
    setState(() {
      _openingSettings = false;
      if (!opened) {
        _awaitingSettingsReturn = false;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final platform = Theme.of(context).platform;
    final steps = widget.config.instructionsForPlatform(platform);
    final maxDialogWidth = 360.w.clamp(280.0, 420.0);

    return Dialog(
      backgroundColor: ResColors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 24.h),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(ResFonts.radiusDialog.r),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: maxDialogWidth,
          maxHeight: MediaQuery.sizeOf(context).height * 0.86,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Flexible(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(20.w, 20.h, 20.w, 12.h),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 48.r,
                        height: 48.r,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: ResColors.primarySoft,
                        ),
                        child: Icon(
                          widget.config.icon,
                          size: 24.r,
                          color: ResColors.primary,
                        ),
                      ),
                    ),
                    SizedBox(height: 12.h),
                    Text(
                      widget.config.title,
                      textAlign: TextAlign.center,
                      style: ResTextStyles.h2.copyWith(fontSize: 18.sp),
                    ),
                    SizedBox(height: 6.h),
                    Text(
                      widget.config.description,
                      textAlign: TextAlign.center,
                      style: ResTextStyles.subtitle.copyWith(fontSize: 13.sp),
                    ),
                    SizedBox(height: 14.h),
                    Container(
                      padding: EdgeInsets.all(12.r),
                      decoration: BoxDecoration(
                        color: ResColors.infoCardBg,
                        borderRadius: BorderRadius.circular(
                          ResFonts.radiusInput.r,
                        ),
                        border: Border.all(color: ResColors.line),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'How to enable permission',
                            style: ResTextStyles.fieldLabel.copyWith(
                              fontSize: 13.sp,
                              color: ResColors.ink,
                            ),
                          ),
                          SizedBox(height: 8.h),
                          for (var i = 0; i < steps.length; i++)
                            Padding(
                              padding: EdgeInsets.only(
                                bottom: i == steps.length - 1 ? 0 : 5.h,
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${i + 1}.',
                                    style: ResTextStyles.caption.copyWith(
                                      fontSize: 12.5.sp,
                                      fontWeight: FontWeight.w700,
                                      color: ResColors.primary,
                                    ),
                                  ),
                                  SizedBox(width: 8.w),
                                  Expanded(
                                    child: Text(
                                      steps[i],
                                      style: ResTextStyles.caption.copyWith(
                                        fontSize: 12.5.sp,
                                        color: ResColors.ink,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (_stillDeniedAfterReturn) ...[
                      SizedBox(height: 10.h),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 12.w,
                          vertical: 8.h,
                        ),
                        decoration: BoxDecoration(
                          color: ResColors.statusReportedBg,
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.info_outline,
                              size: 16.r,
                              color: ResColors.statusReportedText,
                            ),
                            SizedBox(width: 8.w),
                            Expanded(
                              child: Text(
                                'Permission is still disabled. Follow the steps above to turn it on in Settings.',
                                style: ResTextStyles.caption.copyWith(
                                  fontSize: 11.5.sp,
                                  color: ResColors.statusReportedText,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(20.w, 6.h, 20.w, 16.h),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CommonButton(
                    label: 'Open Settings',
                    isLoading: _openingSettings,
                    onPressed: _onOpenSettingsPressed,
                  ),
                  SizedBox(height: 8.h),
                  CommonButton(
                    label: 'Not now',
                    variant: CommonButtonVariant.soft,
                    onPressed: () => Navigator.of(context).pop(false),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
