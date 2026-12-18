import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:civic_connect/screens/non_auth/otp_verification/repo/otp_verification_repo.dart';

/// Persistent storage for OTP resend countdown expiry timestamps.
///
/// Stores the absolute UTC epoch milliseconds of when the current resend
/// cooldown expires so the timer reflects actual elapsed wall-clock time across
/// app backgrounding, restarts, and lifecycle changes.
class OtpTimerStore {
  OtpTimerStore();

  final Map<String, int> _memoryFallback = <String, int>{};

  String _storageKey({required String email, required OtpPurpose purpose}) {
    return 'otp_expiry_${purpose.name}_${email.trim().toLowerCase()}';
  }

  /// Returns the stored expiry timestamp for [email] and [purpose], if any.
  Future<DateTime?> getExpiry({
    required String email,
    required OtpPurpose purpose,
  }) async {
    final key = _storageKey(email: email, purpose: purpose);
    try {
      final prefs = await SharedPreferences.getInstance();
      final millis = prefs.getInt(key) ?? _memoryFallback[key];
      return millis == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true);
    } catch (_) {
      final millis = _memoryFallback[key];
      return millis == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true);
    }
  }

  /// Persists the OTP resend expiry timestamp [expiresAt].
  Future<void> saveExpiry({
    required String email,
    required OtpPurpose purpose,
    required DateTime expiresAt,
  }) async {
    final key = _storageKey(email: email, purpose: purpose);
    final millis = expiresAt.toUtc().millisecondsSinceEpoch;
    _memoryFallback[key] = millis;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(key, millis);
    } catch (_) {
      // Fallback map already holds the expiry when SharedPreferences is unavailable.
    }
  }

  /// Clears any persisted OTP expiry timestamp for [email] and [purpose].
  Future<void> clearExpiry({
    required String email,
    required OtpPurpose purpose,
  }) async {
    final key = _storageKey(email: email, purpose: purpose);
    _memoryFallback.remove(key);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(key);
    } catch (_) {
      // Ignore storage failures after clearing memory fallback.
    }
  }

  /// Clears all entries in [SharedPreferences] and memory fallback for tests.
  @visibleForTesting
  Future<void> clearAllForTesting() async {
    _memoryFallback.clear();
    try {
      final prefs = await SharedPreferences.getInstance();
      final keys = prefs.getKeys().where((k) => k.startsWith('otp_expiry_'));
      for (final key in keys.toList()) {
        await prefs.remove(key);
      }
    } catch (_) {
      // Ignore when SharedPreferences isn't registered.
    }
  }
}
