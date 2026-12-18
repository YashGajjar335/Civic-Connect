import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:permission_handler/permission_handler.dart' as ph;

import 'package:civic_connect/res/res_text_styles.dart';
import 'package:civic_connect/services/app_permission_service.dart';
import 'package:civic_connect/utils/constant.dart';
import 'package:civic_connect/widget/view/common_permission_dialog.dart';

class _TestPermissionGateway implements PermissionGateway {
  AppPermissionStatus status = AppPermissionStatus.denied;
  AppPermissionStatus requestResponse = AppPermissionStatus.denied;
  int requestCount = 0;
  int openSettingsCount = 0;

  @override
  Future<AppPermissionStatus> checkStatus(ph.Permission permission) async =>
      status;

  @override
  Future<AppPermissionStatus> request(ph.Permission permission) async {
    requestCount++;
    status = requestResponse;
    return requestResponse;
  }

  @override
  Future<bool> openAppSettings() async {
    openSettingsCount++;
    return true;
  }
}

Widget _wrapHost({required Widget child}) {
  return ScreenUtilInit(
    key: UniqueKey(),
    designSize: AppConstants.designSize,
    minTextAdapt: true,
    fontSizeResolver: FontSizeResolvers.radius,
    builder: (_, _) => MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  testWidgets(
    'ensureAppPermission runs onGranted immediately when native request grants',
    (tester) async {
      final gateway = _TestPermissionGateway()
        ..status = AppPermissionStatus.denied
        ..requestResponse = AppPermissionStatus.granted;
      final service = AppPermissionService(gateway: gateway);

      var grantedCalled = false;

      await tester.pumpWidget(
        _wrapHost(
          child: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => ensureAppPermission(
                context: context,
                type: AppPermissionType.camera,
                service: service,
                onGranted: () => grantedCalled = true,
              ),
              child: const Text('Use Camera'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Use Camera'));
      await tester.pumpAndSettle();

      expect(grantedCalled, isTrue);
      expect(gateway.requestCount, 1);
      expect(find.byType(CommonPermissionDialog), findsNothing);
    },
  );

  testWidgets(
    'CommonPermissionDialog guides permanently denied users to Open Settings and resumes action on grant',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(393, 852));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final gateway = _TestPermissionGateway()
        ..status = AppPermissionStatus.denied
        ..requestResponse = AppPermissionStatus.permanentlyDenied;
      final service = AppPermissionService(gateway: gateway);

      var grantedCalled = false;
      var deniedCalled = false;

      await tester.pumpWidget(
        _wrapHost(
          child: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => ensureAppPermission(
                context: context,
                type: AppPermissionType.location,
                service: service,
                onGranted: () => grantedCalled = true,
                onDenied: () => deniedCalled = true,
              ),
              child: const Text('Check Location'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Check Location'));
      await tester.pumpAndSettle();

      expect(find.byType(CommonPermissionDialog), findsOneWidget);
      expect(find.text('Location Permission Required'), findsOneWidget);
      expect(find.text('Open your device Settings.'), findsOneWidget);
      expect(find.text('Open Settings'), findsOneWidget);

      await tester.tap(find.text('Open Settings'));
      await tester.pump();
      expect(gateway.openSettingsCount, 1);

      // Return from Settings with permission still denied -> dialog remains open with guidance.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(find.byType(CommonPermissionDialog), findsOneWidget);
      expect(
        find.textContaining('Permission is still disabled'),
        findsOneWidget,
      );
      expect(grantedCalled, isFalse);

      // Re-open Settings, enable permission, and return -> dialog closes and resumes feature.
      await tester.tap(find.text('Open Settings'));
      await tester.pump();
      expect(gateway.openSettingsCount, 2);

      gateway.status = AppPermissionStatus.granted;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(find.byType(CommonPermissionDialog), findsNothing);
      expect(grantedCalled, isTrue);
      expect(deniedCalled, isFalse);
    },
  );

  testWidgets(
    'CommonPermissionDialog renders dynamic copy for microphone config',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(393, 852));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final micConfig = AppPermissionConfig.fromType(
        AppPermissionType.microphone,
      );

      await tester.pumpWidget(
        _wrapHost(
          child: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => showCommonPermissionDialog(
                context: context,
                config: micConfig,
              ),
              child: const Text('Open Mic Dialog'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Mic Dialog'));
      await tester.pumpAndSettle();

      expect(find.text('Microphone Permission Required'), findsOneWidget);
      expect(find.text('Select Microphone.'), findsOneWidget);
      await tester.tap(find.text('Not now'));
      await tester.pumpAndSettle();
      expect(find.byType(CommonPermissionDialog), findsNothing);
    },
  );
}
