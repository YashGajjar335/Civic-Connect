import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart' as ph;

import 'package:civic_connect/services/app_permission_service.dart';

/// Permission and service states returned by [LocationService.getCurrentLocation].
enum LocationAccessStatus {
  granted,
  denied,
  deniedForever,
  serviceDisabled,
  error,
}

/// Result of attempting to determine the device's current GPS position.
class LocationLookupResult {
  /// Resolved permission/service outcome.
  final LocationAccessStatus status;

  /// Latitude when [status] is [LocationAccessStatus.granted].
  final double? latitude;

  /// Longitude when [status] is [LocationAccessStatus.granted].
  final double? longitude;

  /// Optional user-friendly explanation when location could not be retrieved.
  final String? message;

  /// Creates a [LocationLookupResult].
  const LocationLookupResult({
    required this.status,
    this.latitude,
    this.longitude,
    this.message,
  });

  /// Returns `true` when valid coordinates were obtained.
  bool get hasCoordinates =>
      status == LocationAccessStatus.granted &&
      latitude != null &&
      longitude != null;
}

/// Abstraction over platform geolocation services for testability.
abstract interface class LocationService {
  /// Checks permissions/services and fetches the user's current position.
  Future<LocationLookupResult> getCurrentLocation({
    bool requestPermission = true,
  });

  /// Opens the OS application settings screen so users can grant permissions.
  Future<bool> openAppSettings();

  /// Opens OS location settings when GPS services are disabled.
  Future<bool> openLocationSettings();
}

/// Production [LocationService] coordinating [AppPermissionService] with
/// `package:geolocator` GPS coordinate lookup.
class GeolocatorLocationService implements LocationService {
  /// Permission service handling runtime location requests and Settings jumps.
  final AppPermissionService permissionService;

  /// Creates a [GeolocatorLocationService].
  const GeolocatorLocationService({
    this.permissionService = const AppPermissionService(),
  });

  @override
  Future<LocationLookupResult> getCurrentLocation({
    bool requestPermission = true,
  }) async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return const LocationLookupResult(
          status: LocationAccessStatus.serviceDisabled,
          message:
              'Location services are turned off. Enable GPS, search a place, or tap the map.',
        );
      }

      final permissionStatus = requestPermission
          ? await permissionService.requestPermission(
              ph.Permission.locationWhenInUse,
            )
          : await permissionService.checkStatus(
              ph.Permission.locationWhenInUse,
            );

      if (permissionStatus == AppPermissionStatus.denied) {
        return const LocationLookupResult(
          status: LocationAccessStatus.denied,
          message:
              'Location permission denied. Search a neighborhood or tap on the map to set your location.',
        );
      }

      if (permissionStatus == AppPermissionStatus.permanentlyDenied) {
        return const LocationLookupResult(
          status: LocationAccessStatus.deniedForever,
          message:
              'Location permission is disabled. Enable it in Settings or choose a place on the map.',
        );
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      ).timeout(const Duration(seconds: 10));

      return LocationLookupResult(
        status: LocationAccessStatus.granted,
        latitude: position.latitude,
        longitude: position.longitude,
      );
    } catch (_) {
      return const LocationLookupResult(
        status: LocationAccessStatus.error,
        message:
            'Unable to read current GPS position. Pick or search a location manually.',
      );
    }
  }

  @override
  Future<bool> openAppSettings() => permissionService.openAppSettings();

  @override
  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();
}
