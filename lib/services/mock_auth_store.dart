import 'package:flutter/foundation.dart';

import 'package:civic_connect/screens/non_auth/login/repo/login_repo.dart';
import 'package:civic_connect/utils/api/api_exceptions.dart';
import 'package:civic_connect/utils/constant.dart';

class _MockUserRecord {
  final String name;
  final String email;
  String password;
  bool verified;

  _MockUserRecord({
    required this.name,
    required this.email,
    required this.password,
    this.verified = false,
  });
}

/// In-memory prototype authentication store used by auth repositories when no
/// live backend `BASE_URL` is configured.
///
/// Centralizes mock sign-up, login, OTP verification (`123456`), and password
/// reset state so repositories share consistent session behavior until a real
/// backend replaces mock mode.
final class MockAuthStore {
  MockAuthStore._();

  /// Shared singleton instance used across auth repositories in prototype mode.
  static final MockAuthStore instance = MockAuthStore._();

  final Map<String, _MockUserRecord> _users = <String, _MockUserRecord>{};

  /// Clears all in-memory prototype accounts for deterministic testing.
  @visibleForTesting
  void reset() {
    _users.clear();
  }

  /// Stores a pending resident registration awaiting OTP verification.
  LoginSession registerPending({
    required String fullName,
    required String email,
    required String password,
  }) {
    final normalizedEmail = email.trim().toLowerCase();
    final normalizedName = fullName.trim().isEmpty
        ? _deriveNameFromEmail(normalizedEmail)
        : fullName.trim();

    _users[normalizedEmail] = _MockUserRecord(
      name: normalizedName,
      email: normalizedEmail,
      password: password,
      verified: false,
    );

    return LoginSession(
      email: normalizedEmail,
      name: normalizedName,
      token: 'pending-otp-$normalizedEmail',
    );
  }

  /// Authenticates [email] and [password] against prototype account state.
  LoginSession login({required String email, required String password}) {
    final normalizedEmail = email.trim().toLowerCase();
    final existing = _users[normalizedEmail];

    if (existing != null) {
      if (existing.password != password) {
        throw const UnauthorizedException(
          message: 'Invalid email or password.',
        );
      }
      return LoginSession(
        email: existing.email,
        name: existing.name,
        token: 'mock-token-${existing.email}',
      );
    }

    final derivedName = _deriveNameFromEmail(normalizedEmail);
    _users[normalizedEmail] = _MockUserRecord(
      name: derivedName,
      email: normalizedEmail,
      password: password,
      verified: true,
    );
    return LoginSession(
      email: normalizedEmail,
      name: derivedName,
      token: 'mock-token-$normalizedEmail',
    );
  }

  /// Initiates a prototype password reset request for [email].
  void requestPasswordReset({required String email}) {
    final normalizedEmail = email.trim().toLowerCase();
    _users.putIfAbsent(
      normalizedEmail,
      () => _MockUserRecord(
        name: _deriveNameFromEmail(normalizedEmail),
        email: normalizedEmail,
        password: '',
      ),
    );
  }

  /// Verifies [otp] against [AppConstants.staticOtp] (`123456`).
  ///
  /// When [isSignUp] is `true`, activates the pending account and returns its
  /// authenticated [LoginSession].
  LoginSession? verifyOtp({
    required String email,
    required String otp,
    required bool isSignUp,
  }) {
    if (otp.trim() != AppConstants.staticOtp) {
      throw const ValidationException(
        message: 'Invalid OTP. Please enter ${AppConstants.staticOtp}.',
      );
    }

    final normalizedEmail = email.trim().toLowerCase();
    final existing = _users[normalizedEmail];
    if (!isSignUp) {
      return null;
    }

    if (existing != null) {
      existing.verified = true;
      return LoginSession(
        email: existing.email,
        name: existing.name,
        token: 'mock-token-${existing.email}',
      );
    }

    final derivedName = _deriveNameFromEmail(normalizedEmail);
    return LoginSession(
      email: normalizedEmail,
      name: derivedName,
      token: 'mock-token-$normalizedEmail',
    );
  }

  /// Simulates resending the static OTP for [email].
  void resendOtp({required String email}) {
    // Prototype uses AppConstants.staticOtp; no external dispatch required.
  }

  /// Verifies [otp] and updates the stored password for [email].
  void resetPassword({
    required String email,
    required String otp,
    required String newPassword,
  }) {
    if (otp.trim() != AppConstants.staticOtp) {
      throw const ValidationException(
        message: 'Invalid OTP. Please enter ${AppConstants.staticOtp}.',
      );
    }

    final normalizedEmail = email.trim().toLowerCase();
    final existing = _users[normalizedEmail];
    if (existing != null) {
      existing.password = newPassword;
      existing.verified = true;
    } else {
      _users[normalizedEmail] = _MockUserRecord(
        name: _deriveNameFromEmail(normalizedEmail),
        email: normalizedEmail,
        password: newPassword,
        verified: true,
      );
    }
  }

  String _deriveNameFromEmail(String email) {
    final localPart = email.split('@').first;
    if (localPart.isEmpty) return 'Resident';
    final cleaned = localPart.replaceAll(RegExp(r'[^a-zA-Z0-9]+'), ' ').trim();
    if (cleaned.isEmpty) return 'Resident';
    return cleaned
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .map(
          (part) =>
              '${part[0].toUpperCase()}${part.length > 1 ? part.substring(1) : ''}',
        )
        .join(' ');
  }
}
