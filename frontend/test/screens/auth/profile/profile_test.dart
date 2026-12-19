import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:permission_handler/permission_handler.dart' as ph;

import 'package:civic_connect/res/res_text_styles.dart';
import 'package:civic_connect/screens/auth/profile/profile.dart';
import 'package:civic_connect/services/app_permission_service.dart';
import 'package:civic_connect/utils/constant.dart';
import 'package:civic_connect/widget/view/common_permission_dialog.dart';

class _StubProfilePermissionGateway implements PermissionGateway {
  AppPermissionStatus status = AppPermissionStatus.permanentlyDenied;

  @override
  Future<AppPermissionStatus> checkStatus(ph.Permission permission) async =>
      status;

  @override
  Future<AppPermissionStatus> request(ph.Permission permission) async => status;

  @override
  Future<bool> openAppSettings() async => true;
}

void main() {
  testWidgets(
    'ProfileScreen displays centered identity header, menu rows, permission sheet, and sign out',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(393, 852));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      var signedOut = false;
      var openedSaved = false;
      var openedAlerts = false;

      await tester.pumpWidget(
        ScreenUtilInit(
          key: UniqueKey(),
          designSize: AppConstants.designSize,
          minTextAdapt: true,
          fontSizeResolver: FontSizeResolvers.radius,
          builder: (_, _) => MaterialApp(
            theme: AppTheme.light,
            home: ProfileScreen(
              userName: 'Asha Patel',
              userEmail: 'asha@example.com',
              permissionService: AppPermissionService(
                gateway: _StubProfilePermissionGateway(),
              ),
              onOpenSavedTab: () => openedSaved = true,
              onOpenAlertsTab: () => openedAlerts = true,
              onSignOut: () => signedOut = true,
            ),
          ),
        ),
      );

      expect(find.text('Profile'), findsOneWidget);
      expect(find.text('AP'), findsOneWidget);
      expect(find.text('Asha Patel'), findsOneWidget);
      expect(find.text('asha@example.com'), findsOneWidget);
      expect(find.text('Civic Connect member'), findsOneWidget);
      expect(find.text('My reports'), findsOneWidget);
      expect(find.text('Saved places and issues'), findsOneWidget);
      expect(find.text('Alert settings'), findsOneWidget);
      expect(find.text('App permissions'), findsOneWidget);

      await tester.tap(find.text('Saved places and issues'));
      await tester.pump();
      expect(openedSaved, isTrue);

      await tester.tap(find.text('Alert settings'));
      await tester.pump();
      await tester.pumpAndSettle();
      expect(find.text('Alert settings'), findsOneWidget);
      expect(openedAlerts, isFalse);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('App permissions'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Camera access'));
      await tester.pumpAndSettle();
      expect(find.byType(CommonPermissionDialog), findsOneWidget);
      expect(find.text('Camera Permission Required'), findsOneWidget);

      await tester.tap(find.text('Not now'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Sign out'));
      await tester.pump();
      expect(signedOut, isTrue);
    },
  );
}
