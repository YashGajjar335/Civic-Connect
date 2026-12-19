import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:civic_connect/screens/auth/explore/models/explore_models.dart';
import 'package:civic_connect/screens/non_auth/login/repo/login_repo.dart';

/// Credentials use platform secure storage. Explore preferences stay separate.
class LocalSessionStore {
  LocalSessionStore._();

  /// Shared singleton used by app routes and screens.
  static final LocalSessionStore instance = LocalSessionStore._();

  static const String _sessionKey =
      'civic_connect.active_session.'
      '${String.fromEnvironment("BASE_URL", defaultValue: "local")}';
  static const String _isLoggedInKey = 'civic_connect.is_logged_in';
  static const String _userProfileKey = 'civic_connect.user_profile';
  static const String _locationPrefix = 'civic_connect.explore_location_';

  String? _memorySessionJson;

  bool get hasActiveSession => _memorySessionJson != null;

  /// Synchronous check indicating whether an active session is loaded in memory.
  bool get isLoggedIn => hasActiveSession;
  final Map<String, String> _memoryLocations = <String, String>{};

  String _locationKey(String email) =>
      '$_locationPrefix${email.trim().toLowerCase()}';

  static const _storage = FlutterSecureStorage();

  /// Persists the full [LoginSession] model (`token` + complete `user`) to
  /// secure storage and stores the `isLoggedIn` flag and user profile metadata.
  Future<void> saveSession(LoginSession session) async {
    if (!session.isLoggedIn) return;
    final encoded = jsonEncode(session.toJson());
    _memorySessionJson = encoded;
    try {
      await _storage.write(key: _sessionKey, value: encoded);
    } catch (_) {
      // Devices without secure storage keep only the in-memory session.
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_isLoggedInKey, true);
      await prefs.setString(
        _userProfileKey,
        jsonEncode(session.resolvedUser.toJson()),
      );
    } catch (_) {
      // Preferences may be unavailable in isolated test bindings.
    }
  }

  /// Restores the full stored [LoginSession] (including [AuthUserModel]), or
  /// returns `null` when no valid session exists.
  Future<LoginSession?> getSession() async {
    try {
      final raw = _memorySessionJson ?? await _storage.read(key: _sessionKey);
      if (raw == null) return null;
      final data = jsonDecode(raw) as Map<String, dynamic>;
      final session = LoginSession.fromJson(data, fallbackEmail: '');
      if (!session.isLoggedIn) return null;
      _memorySessionJson ??= jsonEncode(session.toJson());
      return session;
    } catch (_) {
      return null;
    }
  }

  /// Returns whether a valid persisted session + `isLoggedIn` marker exists.
  Future<bool> readIsLoggedIn() async {
    final session = await getSession();
    return session?.isLoggedIn ?? false;
  }

  /// Clears stored session credentials and logged-in state.
  Future<void> clearSession() async {
    _memorySessionJson = null;
    try {
      await _storage.delete(key: _sessionKey);
    } catch (_) {
      // Storage may be unavailable on this platform.
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_isLoggedInKey);
      await prefs.remove(_userProfileKey);
    } catch (_) {
      // Ignore storage failures.
    }
  }

  /// Persists the selected [location] for the logged-in [userEmail].
  Future<void> saveExploreLocation({
    required String userEmail,
    required LocationOption location,
  }) async {
    final normalizedEmail = userEmail.trim().toLowerCase();
    if (normalizedEmail.isEmpty) return;

    final key = _locationKey(normalizedEmail);
    final encoded = jsonEncode({
      'id': location.id,
      'name': location.name,
      'subtitle': location.subtitle,
      'latitude': location.latitude,
      'longitude': location.longitude,
      'isCurrentLocation': location.isCurrentLocation,
    });
    _memoryLocations[key] = encoded;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(key, encoded);
    } catch (_) {
      // Fallback already cached in memory.
    }
  }

  /// Loads any previously saved [LocationOption] for [userEmail].
  Future<LocationOption?> getExploreLocation({
    required String userEmail,
  }) async {
    final normalizedEmail = userEmail.trim().toLowerCase();
    if (normalizedEmail.isEmpty) return null;

    final key = _locationKey(normalizedEmail);
    String? raw;
    try {
      final prefs = await SharedPreferences.getInstance();
      raw = prefs.getString(key) ?? _memoryLocations[key];
    } catch (_) {
      raw = _memoryLocations[key];
    }
    if (raw == null || raw.isEmpty) return null;

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final lat = (decoded['latitude'] as num?)?.toDouble();
      final lng = (decoded['longitude'] as num?)?.toDouble();
      final name = decoded['name']?.toString() ?? '';
      if (lat == null || lng == null || name.isEmpty) return null;
      return LocationOption(
        id: decoded['id']?.toString() ?? 'saved-location',
        name: name,
        subtitle: decoded['subtitle']?.toString() ?? '',
        latitude: lat,
        longitude: lng,
        isCurrentLocation: decoded['isCurrentLocation'] == true,
      );
    } catch (_) {
      return null;
    }
  }

  /// Removes any stored Explore location for [userEmail].
  Future<void> clearExploreLocation({required String userEmail}) async {
    final normalizedEmail = userEmail.trim().toLowerCase();
    if (normalizedEmail.isEmpty) return;
    final key = _locationKey(normalizedEmail);
    _memoryLocations.remove(key);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(key);
    } catch (_) {
      // Ignore storage failures.
    }
  }

  /// Resets in-memory and SharedPreferences entries between tests.
  @visibleForTesting
  Future<void> resetForTesting() async {
    _memorySessionJson = null;
    _memoryLocations.clear();
    await clearSession();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('civic_connect.active_session');
      await prefs.remove(_isLoggedInKey);
      await prefs.remove(_userProfileKey);
      final keys = prefs
          .getKeys()
          .where((k) => k.startsWith(_locationPrefix))
          .toList();
      for (final key in keys) {
        await prefs.remove(key);
      }
    } catch (_) {
      // Ignore when SharedPreferences isn't registered.
    }
  }
}
