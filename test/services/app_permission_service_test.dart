import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:permission_handler/permission_handler.dart' as ph;

import 'package:civic_connect/services/app_permission_service.dart';

class _FakePermissionGateway implements PermissionGateway {
  AppPermissionStatus checkResult = AppPermissionStatus.denied;
  AppPermissionStatus requestResult = AppPermissionStatus.granted;
  bool openSettingsResult = true;

  int checkCalls = 0;
  int requestCalls = 0;
  int openSettingsCalls = 0;
  ph.Permission? lastPermission;

  @override
  Future<AppPermissionStatus> checkStatus(ph.Permission permission) async {
    checkCalls++;
    lastPermission = permission;
    return checkResult;
  }

  @override
  Future<AppPermissionStatus> request(ph.Permission permission) async {
    requestCalls++;
    lastPermission = permission;
    return requestResult;
  }

  @override
  Future<bool> openAppSettings() async {
    openSettingsCalls++;
    return openSettingsResult;
  }
}

void main() {
  group('AppPermissionService', () {
    late _FakePermissionGateway gateway;
    late AppPermissionService service;

    setUp(() {
      gateway = _FakePermissionGateway();
      service = AppPermissionService(gateway: gateway);
    });

    test(
      'returns granted immediately when already granted without requesting',
      () async {
        gateway.checkResult = AppPermissionStatus.granted;

        final result = await service.requestPermission(
          ph.Permission.locationWhenInUse,
        );

        expect(result, AppPermissionStatus.granted);
        expect(gateway.checkCalls, 1);
        expect(gateway.requestCalls, 0);
      },
    );

    test('triggers native request when not yet granted', () async {
      gateway.checkResult = AppPermissionStatus.denied;
      gateway.requestResult = AppPermissionStatus.permanentlyDenied;

      final result = await service.requestPermission(ph.Permission.camera);

      expect(result, AppPermissionStatus.permanentlyDenied);
      expect(gateway.lastPermission, ph.Permission.camera);
      expect(gateway.checkCalls, 1);
      expect(gateway.requestCalls, 1);
    });

    test('delegates openAppSettings to gateway', () async {
      final opened = await service.openAppSettings();
      expect(opened, isTrue);
      expect(gateway.openSettingsCalls, 1);
    });
  });

  group('AppPermissionConfig presets', () {
    test(
      'provides Android and iOS instructions for location, camera, microphone',
      () {
        final location = AppPermissionConfig.fromType(
          AppPermissionType.location,
        );
        expect(location.title, 'Location Permission Required');
        expect(location.permission, ph.Permission.locationWhenInUse);
        expect(
          location.instructionsForPlatform(TargetPlatform.android),
          contains('Select Civic Connect.'),
        );
        expect(
          location.instructionsForPlatform(TargetPlatform.iOS),
          isNotEmpty,
        );

        final camera = AppPermissionConfig.fromType(AppPermissionType.camera);
        expect(camera.title, 'Camera Permission Required');
        expect(camera.permission, ph.Permission.camera);

        final mic = AppPermissionConfig.fromType(AppPermissionType.microphone);
        expect(mic.title, 'Microphone Permission Required');
        expect(mic.permission, ph.Permission.microphone);
      },
    );
  });
}
