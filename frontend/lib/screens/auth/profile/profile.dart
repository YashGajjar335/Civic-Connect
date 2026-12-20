import 'package:civic_connect/screens/non_auth/change_password/change_password_sheet.dart';
import 'package:civic_connect/services/auth_session.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:civic_connect/res/res_colors.dart';
import 'package:civic_connect/res/res_fonts.dart';
import 'package:civic_connect/res/res_text_styles.dart';
import 'package:civic_connect/services/app_permission_service.dart';
import 'package:civic_connect/services/app_telemetry.dart';
import 'package:civic_connect/screens/auth/profile/account_pages.dart';
import 'package:civic_connect/screens/auth/profile/officer_queue.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:civic_connect/services/auth_session_cubit.dart';
import 'package:civic_connect/widget/ui/civic_brand_logo.dart';
import 'package:civic_connect/widget/view/common_permission_dialog.dart';

/// Dashboard tab screen displaying the resident identity header, navigation
/// shortcuts (My reports, Saved places and issues, Alert settings, App
/// permissions), Sign out, and the Civic Connect footer.
class ProfileScreen extends StatefulWidget {
  /// Resident display name from the signed-in session.
  final String userName;

  /// Resident email from the signed-in session.
  final String userEmail;

  /// Optional callback to open the Saved dashboard tab.
  final VoidCallback? onOpenSavedTab;

  /// Optional callback to open the Alerts dashboard tab.
  final VoidCallback? onOpenAlertsTab;

  /// Optional sign-out action callback wired from the dashboard shell.
  final VoidCallback? onSignOut;

  /// Optional permission service override for tests.
  final AppPermissionService permissionService;

  /// Creates a [ProfileScreen].
  const ProfileScreen({
    super.key,
    this.userName = 'Civic Resident',
    this.userEmail = 'resident@civicconnect.in',
    this.onOpenSavedTab,
    this.onOpenAlertsTab,
    this.onSignOut,
    this.permissionService = const AppPermissionService(),
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    unawaited(
      AppTelemetry.logScreenView(
        screenName: 'profile_screen',
        screenClass: 'ProfileScreen',
      ),
    );
  }

  String _initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'CC';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  Future<void> _openPermissionsSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ResColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(ResFonts.radiusDialog.r),
        ),
      ),
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(20.w, 18.h, 20.w, 20.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'App permissions',
                      style: ResTextStyles.h2.copyWith(fontSize: 18.sp),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    icon: Icon(Icons.close, size: 22.r, color: ResColors.slate),
                  ),
                ],
              ),
              SizedBox(height: 6.h),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.location_on_outlined,
                  size: 21.r,
                  color: ResColors.primary,
                ),
                title: Text(
                  'Location access',
                  style: ResTextStyles.body.copyWith(fontSize: 14.5.sp),
                ),
                subtitle: Text(
                  'Shows nearby civic issues & accurate distances',
                  style: ResTextStyles.caption.copyWith(fontSize: 12.sp),
                ),
                trailing: Icon(Icons.chevron_right, size: 20.r),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _managePermission(AppPermissionType.location);
                },
              ),
              Divider(height: 1.h, color: ResColors.line),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.camera_alt_outlined,
                  size: 21.r,
                  color: ResColors.primary,
                ),
                title: Text(
                  'Camera access',
                  style: ResTextStyles.body.copyWith(fontSize: 14.5.sp),
                ),
                subtitle: Text(
                  'Attach on-the-spot photos when reporting issues',
                  style: ResTextStyles.caption.copyWith(fontSize: 12.sp),
                ),
                trailing: Icon(Icons.chevron_right, size: 20.r),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _managePermission(AppPermissionType.camera);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _managePermission(AppPermissionType type) async {
    await ensureAppPermission(
      context: context,
      type: type,
      service: widget.permissionService,
      showDialogOnDenied: true,
      onGranted: () {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                '${AppPermissionConfig.fromType(type).title.replaceAll(' Required', '')} enabled.',
              ),
            ),
          );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ResColors.white,
      appBar: AppBar(
        backgroundColor: ResColors.white,
        surfaceTintColor: Colors.transparent,
        title: Text(
          'Profile',
          style: ResTextStyles.h2.copyWith(fontSize: 19.sp),
        ),
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(1.h),
          child: Container(height: 1.h, color: ResColors.line),
        ),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16.w, 24.h, 16.w, 28.h),
        children: [
          Center(
            child: CircleAvatar(
              radius: 30.r,
              backgroundColor: ResColors.avatarBg,
              child: Text(
                _initials(widget.userName),
                style: ResTextStyles.h2.copyWith(
                  fontSize: 19.sp,
                  color: ResColors.avatarText,
                ),
              ),
            ),
          ),
          SizedBox(height: 14.h),
          Text(
            widget.userName,
            textAlign: TextAlign.center,
            style: ResTextStyles.h2.copyWith(fontSize: 20.sp),
          ),
          SizedBox(height: 4.h),
          Text(
            widget.userEmail,
            textAlign: TextAlign.center,
            style: ResTextStyles.caption.copyWith(
              fontSize: 13.5.sp,
              color: ResColors.slate,
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            'Civic Connect member',
            textAlign: TextAlign.center,
            style: ResTextStyles.caption.copyWith(
              fontSize: 13.sp,
              color: ResColors.slate,
            ),
          ),
          SizedBox(height: 24.h),
          _buildMenuRow(
            icon: Icons.description_outlined,
            label: 'My reports',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ReportsPage()),
            ),
          ),
          if ([
            'officer',
            'moderator',
          ].contains(context.watch<AuthSessionCubit?>()?.state.user?.role)) ...[
            _buildMenuRow(
              icon: Icons.assignment_outlined,
              label: 'Officer queue',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const OfficerQueuePage()),
              ),
            ),
            _buildMenuRow(
              icon: Icons.replay,
              label: 'Reopened cases',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      const OfficerQueuePage(startOnReopened: true),
                ),
              ),
            ),
          ],
          Divider(height: 1.h, color: ResColors.line),
          _buildMenuRow(
            icon: Icons.bookmark_border,
            label: 'Saved places and issues',
            onTap: widget.onOpenSavedTab ?? () {},
          ),
          Divider(height: 1.h, color: ResColors.line),
          _buildMenuRow(
            icon: Icons.notifications_none_outlined,
            label: 'Alert settings',
            onTap: () async {
              final changed = await Navigator.push<bool>(
                context,
                MaterialPageRoute(builder: (_) => const AlertPreferences()),
              );
              if (mounted && changed == true) widget.onOpenAlertsTab?.call();
            },
          ),
          Divider(height: 1.h, color: ResColors.line),
          _buildMenuRow(
            icon: Icons.verified_user_outlined,
            label: 'App permissions',
            onTap: _openPermissionsSheet,
          ),
          Divider(height: 1.h, color: ResColors.line),
          if (widget.onSignOut != null) ...[
            _buildMenuRow(
              icon: Icons.lock_outline,
              label: 'Change password',
              onTap: () async {
                final changed = await showChangePasswordSheet(
                  context: context,
                  apiHelper: AuthSession.client(),
                );
                if (!context.mounted || !mounted || changed != true) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Password changed. Sign in again.'),
                  ),
                );
                widget.onSignOut?.call();
              },
            ),
            Divider(height: 1.h, color: ResColors.line),
            Tooltip(
              message: 'Sign out',
              child: _buildMenuRow(
                icon: Icons.logout_outlined,
                label: 'Sign out',
                showChevron: false,
                onTap: widget.onSignOut!,
              ),
            ),
            Divider(height: 1.h, color: ResColors.line),
          ],
          SizedBox(height: 28.h),
          const Center(child: CivicBrandLogo(emblemSize: 24, fontSize: 18)),
          SizedBox(height: 10.h),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 14.w),
            child: Text(
              'Civic Connect · Report anonymously, verify collectively, and track neighborhood infrastructure updates transparently.',
              textAlign: TextAlign.center,
              style: ResTextStyles.caption.copyWith(
                fontSize: 12.sp,
                color: ResColors.slate,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuRow({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool showChevron = true,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 15.h, horizontal: 4.w),
        child: Row(
          children: [
            Icon(icon, size: 21.r, color: ResColors.slate),
            SizedBox(width: 14.w),
            Expanded(
              child: Text(
                label,
                style: ResTextStyles.fieldLabel.copyWith(
                  fontSize: 15.sp,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (showChevron)
              Icon(Icons.chevron_right, size: 20.r, color: ResColors.slate),
          ],
        ),
      ),
    );
  }
}
