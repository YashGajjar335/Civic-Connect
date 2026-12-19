import 'dart:async';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:civic_connect/utils/app_logger.dart';

/// Backend contract used by [AppTelemetry] so tests can verify analytics and
/// crash-reporting calls without requiring a live Firebase instance.
abstract interface class TelemetryBackend {
  /// Returns navigator observers attached to [MaterialApp].
  List<NavigatorObserver> get navigatorObservers;

  /// Configures global Flutter and platform error handlers for Crashlytics.
  Future<void> initializeCrashlytics();

  /// Logs a screen view event and crash breadcrumb.
  Future<void> logScreenView({required String screenName, String? screenClass});

  /// Logs a custom analytics event with optional [parameters].
  Future<void> logEvent({
    required String name,
    Map<String, Object>? parameters,
  });

  /// Associates or clears the active user identifier across Analytics and Crashlytics.
  Future<void> setUserId(String? userId);

  /// Records a non-fatal or fatal error in Crashlytics.
  Future<void> recordError(
    Object error,
    StackTrace stackTrace, {
    String? reason,
    bool fatal = false,
  });

  /// Records a diagnostic breadcrumb message in Crashlytics.
  Future<void> log(String message);
}

/// Default production [TelemetryBackend] backed by Firebase Analytics and
/// Firebase Crashlytics.
final class FirebaseTelemetryBackend implements TelemetryBackend {
  const FirebaseTelemetryBackend();

  bool get _isFirebaseInitialized => Firebase.apps.isNotEmpty;
  bool get _supportsCrashlytics =>
      !kIsWeb && !kDebugMode && _isFirebaseInitialized;

  @override
  List<NavigatorObserver> get navigatorObservers {
    if (!_isFirebaseInitialized) {
      return const <NavigatorObserver>[];
    }
    return <NavigatorObserver>[
      FirebaseAnalyticsObserver(analytics: FirebaseAnalytics.instance),
    ];
  }

  @override
  Future<void> initializeCrashlytics() async {
    if (kIsWeb || !_isFirebaseInitialized) return;

    await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(
      !kDebugMode,
    );
    if (kDebugMode) return;

    FlutterError.onError = (FlutterErrorDetails details) {
      FlutterError.presentError(details);
      unawaited(FirebaseCrashlytics.instance.recordFlutterFatalError(details));
    };

    PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
      unawaited(
        FirebaseCrashlytics.instance.recordError(error, stack, fatal: true),
      );
      return true;
    };
  }

  @override
  Future<void> logScreenView({
    required String screenName,
    String? screenClass,
  }) async {
    if (_supportsCrashlytics) {
      await FirebaseCrashlytics.instance.log('Screen: $screenName');
    }
    if (_isFirebaseInitialized) {
      await FirebaseAnalytics.instance.logScreenView(
        screenName: screenName,
        screenClass: screenClass,
      );
    }
  }

  @override
  Future<void> logEvent({
    required String name,
    Map<String, Object>? parameters,
  }) async {
    if (_supportsCrashlytics) {
      await FirebaseCrashlytics.instance.log('Event: $name');
    }
    if (_isFirebaseInitialized) {
      await FirebaseAnalytics.instance.logEvent(
        name: name,
        parameters: parameters,
      );
    }
  }

  @override
  Future<void> setUserId(String? userId) async {
    if (_supportsCrashlytics) {
      await FirebaseCrashlytics.instance.setUserIdentifier(userId ?? '');
    }
    if (_isFirebaseInitialized) {
      await FirebaseAnalytics.instance.setUserId(id: userId);
    }
  }

  @override
  Future<void> recordError(
    Object error,
    StackTrace stackTrace, {
    String? reason,
    bool fatal = false,
  }) async {
    if (!_supportsCrashlytics) return;
    await FirebaseCrashlytics.instance.recordError(
      error,
      stackTrace,
      reason: reason,
      fatal: fatal,
    );
  }

  @override
  Future<void> log(String message) async {
    if (!_supportsCrashlytics) return;
    await FirebaseCrashlytics.instance.log(message);
  }
}

/// Centralized Analytics and Crashlytics facade for all screens and services.
abstract final class AppTelemetry {
  static TelemetryBackend _backend = const FirebaseTelemetryBackend();

  /// Replaces the telemetry backend in unit or widget tests.
  @visibleForTesting
  static void setBackendForTesting(TelemetryBackend? backend) {
    _backend = backend ?? const FirebaseTelemetryBackend();
  }

  /// Navigator observers to wire into [MaterialApp.navigatorObservers].
  static List<NavigatorObserver> get navigatorObservers =>
      _backend.navigatorObservers;

  /// Initializes Crashlytics error hooks after `Firebase.initializeApp`.
  static Future<void> initializeCrashlytics() {
    return _runSafely(
      'Failed to initialize Crashlytics',
      () => _backend.initializeCrashlytics(),
    );
  }

  /// Logs a screen view across Analytics and Crashlytics breadcrumbs.
  static Future<void> logScreenView({
    required String screenName,
    String? screenClass,
  }) {
    return _runSafely(
      'Failed to log screen view: $screenName',
      () => _backend.logScreenView(
        screenName: screenName,
        screenClass: screenClass,
      ),
    );
  }

  /// Logs an analytics event with optional [parameters].
  static Future<void> logEvent(String name, {Map<String, Object>? parameters}) {
    return _runSafely(
      'Failed to log event: $name',
      () => _backend.logEvent(name: name, parameters: parameters),
    );
  }

  /// Associates or clears the signed-in user identifier.
  static Future<void> setUserId(String? userId) {
    return _runSafely(
      'Failed to set user ID',
      () => _backend.setUserId(userId),
    );
  }

  /// Reports an error to Crashlytics and [AppLogger].
  static Future<void> recordError(
    Object error,
    StackTrace stackTrace, {
    String? reason,
    bool fatal = false,
  }) {
    AppLogger.error(
      reason ?? 'Recorded error',
      tag: 'AppTelemetry',
      error: error,
    );
    return _runSafely(
      'Failed to send error to Crashlytics',
      () =>
          _backend.recordError(error, stackTrace, reason: reason, fatal: fatal),
    );
  }

  /// Adds a breadcrumb message to Crashlytics logs.
  static Future<void> log(String message) {
    return _runSafely(
      'Failed to write Crashlytics breadcrumb',
      () => _backend.log(message),
    );
  }

  static Future<void> _runSafely(
    String failureMessage,
    Future<void> Function() action,
  ) async {
    try {
      await action();
    } catch (error) {
      AppLogger.error(failureMessage, tag: 'AppTelemetry', error: error);
    }
  }
}
