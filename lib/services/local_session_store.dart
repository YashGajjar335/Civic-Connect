import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:civic_connect/screens/auth/explore/models/explore_models.dart';
import 'package:civic_connect/screens/non_auth/login/repo/login_repo.dart';

/// Persistent local storage for authenticated resident sessions and their
/// saved Explore location preferences using [SharedPreferences] with a
/// resilient in-memory fallback for headless tests.
class LocalSessionStore {
  LocalSessionStore._();

  /// Shared singleton used by app routes and screens.
  static final LocalSessionStore instance = LocalSessionStore._();

  static const String _sessionKey = 'civic_connect.active_session';
  static const String _locationPrefix = 'civic_connect.explore_location_';

  String? _memorySessionJson;
  final Map<String, String> _memoryLocations = <String, String>{};

  String _locationKey(String email) =>
      '$_locationPrefix${email.trim().toLowerCase()}';

  /// Saves the signed-in user [session] to local storage.
  Future<void> saveSession(LoginSession session) async {
    final encoded = jsonEncode({
      'token': session.token,
      'name': session.name,
      'email': session.email.trim().toLowerCase(),
    });
    _memorySessionJson = encoded;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_sessionKey, encoded);
    } catch (_) {
      // Fallback already cached in memory.
    }
  }

  /// Restores the previously saved [LoginSession], if one exists.
  Future<LoginSession?> getSession() async {
    String? raw;
    try {
      final prefs = await SharedPreferences.getInstance();
      raw = prefs.getString(_sessionKey) ?? _memorySessionJson;
    } catch (_) {
      raw = _memorySessionJson;
    }
    if (raw == null || raw.isEmpty) return null;

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final token = decoded['token']?.toString() ?? '';
      final name = decoded['name']?.toString() ?? '';
      final email = decoded['email']?.toString() ?? '';
      if (email.isEmpty) return null;
      return LoginSession(token: token, name: name, email: email);
    } catch (_) {
      return null;
    }
  }

  /// Clears the active saved session (e.g., on Sign out).
  Future<void> clearSession() async {
    _memorySessionJson = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_sessionKey);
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
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_sessionKey);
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
