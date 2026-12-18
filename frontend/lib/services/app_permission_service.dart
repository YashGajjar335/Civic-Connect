import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart' as ph;

/// Normalized cross-platform runtime permission state.
enum AppPermissionStatus {
  /// Permission is granted (or limited/provisional where sufficient).
  granted,

  /// Permission was denied, and the native OS prompt may still be shown.
  denied,

  /// Permission is permanently denied or restricted; requires opening Settings.
  permanentlyDenied,
}

/// Supported feature permission presets across Civic Connect.
enum AppPermissionType { location, camera, microphone, photos, notification }

/// Reusable configuration defining copy, icon, and step-by-step Settings
/// instructions for any requested OS permission.
class AppPermissionConfig {
  /// Underlying `permission_handler` permission identifier.
  final ph.Permission permission;

  /// Dialog headline displayed to the user.
  final String title;

  /// Brief explanation of why Civic Connect requests this permission.
  final String description;

  /// Icon displayed in the dialog badge header.
  final IconData icon;

  /// Step-by-step instructions shown on Android devices.
  final List<String> androidInstructions;

  /// Step-by-step instructions shown on iOS devices.
  final List<String> iosInstructions;

  /// Creates an [AppPermissionConfig].
  const AppPermissionConfig({
    required this.permission,
    required this.title,
    required this.description,
    required this.icon,
    required this.androidInstructions,
    required this.iosInstructions,
  });

  /// Returns platform-appropriate numbered instructions for [platform].
  List<String> instructionsForPlatform(TargetPlatform platform) {
    return switch (platform) {
      TargetPlatform.iOS || TargetPlatform.macOS => iosInstructions,
      _ => androidInstructions,
    };
  }

  /// Resolves a preconfigured [AppPermissionConfig] for [type].
  static AppPermissionConfig fromType(AppPermissionType type) {
    return switch (type) {
      AppPermissionType.location => const AppPermissionConfig(
        permission: ph.Permission.locationWhenInUse,
        title: 'Location Permission Required',
        description:
            'Civic Connect uses your location to highlight nearby civic issues on the map and calculate accurate distances.',
        icon: Icons.location_on_outlined,
        androidInstructions: [
          'Open your device Settings.',
          'Navigate to Apps.',
          'Select Civic Connect.',
          'Open Permissions.',
          'Select Location.',
          'Allow the required location access.',
        ],
        iosInstructions: [
          'Open your iPhone Settings.',
          'Select Civic Connect from the app list.',
          'Tap Location.',
          'Select While Using the App.',
        ],
      ),
      AppPermissionType.camera => const AppPermissionConfig(
        permission: ph.Permission.camera,
        title: 'Camera Permission Required',
        description:
            'Civic Connect needs camera access so you can capture photos of civic issues and repair updates.',
        icon: Icons.camera_alt_outlined,
        androidInstructions: [
          'Open your device Settings.',
          'Navigate to Apps.',
          'Select Civic Connect.',
          'Open Permissions.',
          'Select Camera.',
          'Allow camera access while using the app.',
        ],
        iosInstructions: [
          'Open your iPhone Settings.',
          'Select Civic Connect from the app list.',
          'Turn on the Camera toggle.',
        ],
      ),
      AppPermissionType.microphone => const AppPermissionConfig(
        permission: ph.Permission.microphone,
        title: 'Microphone Permission Required',
        description:
            'Civic Connect uses your microphone to record optional audio notes when describing civic problems.',
        icon: Icons.mic_none_outlined,
        androidInstructions: [
          'Open your device Settings.',
          'Navigate to Apps.',
          'Select Civic Connect.',
          'Open Permissions.',
          'Select Microphone.',
          'Allow microphone access while using the app.',
        ],
        iosInstructions: [
          'Open your iPhone Settings.',
          'Select Civic Connect from the app list.',
          'Turn on the Microphone toggle.',
        ],
      ),
      AppPermissionType.photos => const AppPermissionConfig(
        permission: ph.Permission.photos,
        title: 'Photos Permission Required',
        description:
            'Civic Connect needs photo library access so you can attach existing evidence photos to reports.',
        icon: Icons.photo_library_outlined,
        androidInstructions: [
          'Open your device Settings.',
          'Navigate to Apps.',
          'Select Civic Connect.',
          'Open Permissions.',
          'Select Photos and videos.',
          'Allow photo access.',
        ],
        iosInstructions: [
          'Open your iPhone Settings.',
          'Select Civic Connect from the app list.',
          'Tap Photos and allow selected or full access.',
        ],
      ),
      AppPermissionType.notification => const AppPermissionConfig(
        permission: ph.Permission.notification,
        title: 'Notification Permission Required',
        description:
            'Enable notifications so Civic Connect can alert you when nearby or followed civic issues change status.',
        icon: Icons.notifications_none_outlined,
        androidInstructions: [
          'Open your device Settings.',
          'Navigate to Apps.',
          'Select Civic Connect.',
          'Open Notifications.',
          'Turn on All Civic Connect notifications.',
        ],
        iosInstructions: [
          'Open your iPhone Settings.',
          'Select Civic Connect from the app list.',
          'Tap Notifications and enable Allow Notifications.',
        ],
      ),
    };
  }
}

/// Platform abstraction over native permission prompts and app settings.
abstract interface class PermissionGateway {
  /// Returns the current OS permission status without prompting.
  Future<AppPermissionStatus> checkStatus(ph.Permission permission);

  /// Displays the native OS permission dialog when eligible and returns status.
  Future<AppPermissionStatus> request(ph.Permission permission);

  /// Opens Civic Connect's native application settings page directly.
  Future<bool> openAppSettings();
}

/// Default [PermissionGateway] powered by `package:permission_handler`.
class PermissionHandlerGateway implements PermissionGateway {
  /// Creates a [PermissionHandlerGateway].
  const PermissionHandlerGateway();

  AppPermissionStatus _map(ph.PermissionStatus raw) {
    if (raw.isGranted || raw.isLimited || raw.isProvisional) {
      return AppPermissionStatus.granted;
    }
    if (raw.isPermanentlyDenied || raw.isRestricted) {
      return AppPermissionStatus.permanentlyDenied;
    }
    return AppPermissionStatus.denied;
  }

  @override
  Future<AppPermissionStatus> checkStatus(ph.Permission permission) async {
    return _map(await permission.status);
  }

  @override
  Future<AppPermissionStatus> request(ph.Permission permission) async {
    return _map(await permission.request());
  }

  @override
  Future<bool> openAppSettings() => ph.openAppSettings();
}

/// Centralized reusable permission service used across Civic Connect features.
class AppPermissionService {
  final PermissionGateway _gateway;

  /// Creates an [AppPermissionService].
  const AppPermissionService({PermissionGateway? gateway})
    : _gateway = gateway ?? const PermissionHandlerGateway();

  /// Checks whether [permission] is currently granted, denied, or permanently
  /// denied.
  Future<AppPermissionStatus> checkStatus(ph.Permission permission) {
    return _gateway.checkStatus(permission);
  }

  /// Requests [permission] using the native OS dialog if needed and returns the
  /// resulting [AppPermissionStatus].
  Future<AppPermissionStatus> requestPermission(
    ph.Permission permission,
  ) async {
    final current = await _gateway.checkStatus(permission);
    if (current == AppPermissionStatus.granted) {
      return AppPermissionStatus.granted;
    }
    return _gateway.request(permission);
  }

  /// Redirects directly to the Civic Connect application settings screen so
  /// users can enable permissions without navigating general OS settings.
  Future<bool> openAppSettings() => _gateway.openAppSettings();
}
