import 'dart:convert';

import 'package:civic_connect/res/res_text_styles.dart';
import 'package:civic_connect/services/app_telemetry.dart';
import 'package:civic_connect/utils/api/api_base_helper.dart';
import 'package:civic_connect/utils/app_routes.dart';
import 'package:civic_connect/utils/constant.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _FakeTelemetryBackend implements TelemetryBackend {
  final List<String> screenViews = <String>[];
  final List<String> events = <String>[];
  final List<String?> userIds = <String?>[];
  final List<Object> errors = <Object>[];
  final List<String> logs = <String>[];
  bool crashlyticsInitialized = false;
  bool shouldThrow = false;

  @override
  List<NavigatorObserver> get navigatorObservers => const <NavigatorObserver>[];

  @override
  Future<void> initializeCrashlytics() async {
    if (shouldThrow) throw StateError('init failed');
    crashlyticsInitialized = true;
  }

  @override
  Future<void> logScreenView({
    required String screenName,
    String? screenClass,
  }) async {
    if (shouldThrow) throw StateError('screen view failed');
    screenViews.add(screenName);
  }

  @override
  Future<void> logEvent({
    required String name,
    Map<String, Object>? parameters,
  }) async {
    if (shouldThrow) throw StateError('event failed');
    events.add(name);
  }

  @override
  Future<void> setUserId(String? userId) async {
    if (shouldThrow) throw StateError('user id failed');
    userIds.add(userId);
  }

  @override
  Future<void> recordError(
    Object error,
    StackTrace stackTrace, {
    String? reason,
    bool fatal = false,
  }) async {
    if (shouldThrow) throw StateError('record error failed');
    errors.add(error);
  }

  @override
  Future<void> log(String message) async {
    if (shouldThrow) throw StateError('log failed');
    logs.add(message);
  }
}

void main() {
  late _FakeTelemetryBackend backend;

  setUp(() {
    backend = _FakeTelemetryBackend();
    AppTelemetry.setBackendForTesting(backend);
  });

  tearDown(() {
    AppTelemetry.setBackendForTesting(null);
  });

  group('AppTelemetry', () {
    test('delegates Crashlytics and Analytics calls to backend', () async {
      await AppTelemetry.initializeCrashlytics();
      await AppTelemetry.logScreenView(
        screenName: 'login_screen',
        screenClass: 'LoginScreen',
      );
      await AppTelemetry.logEvent(
        'login_success',
        parameters: {'method': 'email'},
      );
      await AppTelemetry.setUserId('asha@example.com');
      await AppTelemetry.log('breadcrumb');
      await AppTelemetry.recordError(
        StateError('boom'),
        StackTrace.current,
        reason: 'test',
      );

      expect(backend.crashlyticsInitialized, isTrue);
      expect(backend.screenViews, ['login_screen']);
      expect(backend.events, ['login_success']);
      expect(backend.userIds, ['asha@example.com']);
      expect(backend.logs, ['breadcrumb']);
      expect(backend.errors, hasLength(1));
    });

    test('swallows backend errors safely without throwing', () async {
      backend.shouldThrow = true;

      await expectLater(AppTelemetry.initializeCrashlytics(), completes);
      await expectLater(
        AppTelemetry.logScreenView(screenName: 'login_screen'),
        completes,
      );
      await expectLater(AppTelemetry.logEvent('login_attempt'), completes);
      await expectLater(AppTelemetry.setUserId('user@example.com'), completes);
      await expectLater(AppTelemetry.log('msg'), completes);
      await expectLater(
        AppTelemetry.recordError(Exception('err'), StackTrace.current),
        completes,
      );
    });

    testWidgets(
      'LoginScreen and HomeScreen log screen views, events, and user IDs',
      (tester) async {
        final helper = ApiBaseHelper(
          baseUrl: 'https://api.example.com/v1',
          client: MockClient((_) async {
            return http.Response(
              jsonEncode({
                'token': 'jwt-tok',
                'user': {'name': 'Asha Patel', 'email': 'asha@example.com'},
              }),
              200,
            );
          }),
        );

        await tester.pumpWidget(
          ScreenUtilInit(
            key: UniqueKey(),
            designSize: AppConstants.designSize,
            minTextAdapt: true,
            fontSizeResolver: FontSizeResolvers.radius,
            builder: (_, _) => MaterialApp(
              theme: AppTheme.light,
              navigatorObservers: AppTelemetry.navigatorObservers,
              initialRoute: AppRoutes.login,
              onGenerateRoute: (settings) =>
                  AppRoutes.onGenerateRoute(settings, apiHelper: helper),
            ),
          ),
        );

        expect(backend.screenViews, contains('login_screen'));

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Enter your email address'),
          'asha@example.com',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Enter your password'),
          'Civic@123',
        );
        await tester.tap(find.text('Sign in'));
        await tester.pumpAndSettle();

        expect(backend.events, containsAll(['login_attempt', 'login_success']));
        expect(backend.userIds, isNot(contains('asha@example.com')));
        expect(backend.screenViews, contains('dashboard_screen'));

        await tester.tap(find.text('Profile').last);
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Sign out'));
        await tester.pumpAndSettle();

        expect(backend.events, contains('sign_out'));
        expect(backend.userIds.last, isNull);
      },
    );
  });
}
