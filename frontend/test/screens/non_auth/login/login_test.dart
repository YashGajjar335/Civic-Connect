import 'dart:convert';

import 'package:civic_connect/res/res_text_styles.dart';
import 'package:civic_connect/utils/api/api_base_helper.dart';
import 'package:civic_connect/utils/app_routes.dart';
import 'package:civic_connect/utils/constant.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _buildTestApp(ApiBaseHelper apiHelper) {
  return ScreenUtilInit(
    key: UniqueKey(),
    designSize: AppConstants.designSize,
    minTextAdapt: true,
    fontSizeResolver: FontSizeResolvers.radius,
    builder: (_, _) => MaterialApp(
      theme: AppTheme.light,
      initialRoute: AppRoutes.login,
      onGenerateRoute: (settings) =>
          AppRoutes.onGenerateRoute(settings, apiHelper: apiHelper),
    ),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets(
    'LoginScreen validates email/password before calling API and displays error snackbar on 401',
    (tester) async {
      var apiCalls = 0;
      final helper = ApiBaseHelper(
        baseUrl: 'https://api.example.com/v1',
        client: MockClient((_) async {
          apiCalls++;
          return http.Response(
            jsonEncode({'message': 'Invalid credentials'}),
            401,
          );
        }),
      );

      await tester.pumpWidget(_buildTestApp(helper));

      // Empty submit triggers Validator messages without calling the API
      await tester.tap(find.text('Sign in'));
      await tester.pump();
      expect(find.text('Email is required.'), findsOneWidget);
      expect(find.text('Password is required.'), findsOneWidget);
      expect(apiCalls, 0);

      // Whitespace-only password still triggers required error
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter your email address'),
        'user@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter your password'),
        '   ',
      );
      await tester.tap(find.text('Sign in'));
      await tester.pump();
      expect(find.text('Password is required.'), findsOneWidget);
      expect(apiCalls, 0);

      // Weak password stops before calling the API
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter your password'),
        'secret',
      );
      await tester.tap(find.text('Sign in'));
      await tester.pump();
      expect(
        find.text('Password must be at least 8 characters.'),
        findsOneWidget,
      );
      expect(apiCalls, 0);

      // Valid credentials hit the API and display 401 message
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter your password'),
        'Wrong@123',
      );
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();

      expect(apiCalls, 1);
      expect(find.text('Invalid credentials'), findsOneWidget);
    },
  );

  testWidgets(
    'LoginScreen navigates to HomeScreen on sign-in success and signs out',
    (tester) async {
      final helper = ApiBaseHelper(
        baseUrl: 'https://api.example.com/v1',
        client: MockClient((_) async {
          return http.Response(
            jsonEncode({
              'token': 'jwt-tok',
              'user': {'name': 'Asha Patel', 'email': 'user@example.com'},
            }),
            200,
          );
        }),
      );
      await tester.pumpWidget(_buildTestApp(helper));

      expect(find.text('Continue as guest'), findsNothing);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter your email address'),
        'user@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter your password'),
        'Civic@123',
      );
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();

      expect(find.text('Explore'), findsWidgets);

      await tester.tap(find.text('Profile').last);
      await tester.pumpAndSettle();
      expect(find.byTooltip('Sign out'), findsOneWidget);

      await tester.tap(find.byTooltip('Sign out'));
      await tester.pumpAndSettle();

      expect(find.text('Welcome back'), findsOneWidget);
    },
  );

  testWidgets('LoginScreen renders cleanly on mobile and desktop viewports', (
    tester,
  ) async {
    final helper = ApiBaseHelper(baseUrl: 'https://api.example.com/v1');

    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(_buildTestApp(helper));
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Civic Connect · Ahmedabad'), findsNothing);

    await tester.binding.setSurfaceSize(const Size(1280, 800));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Civic Connect · Ahmedabad'), findsOneWidget);

    await tester.binding.setSurfaceSize(null);
  });

  testWidgets(
    'LoginScreen pushes RegisterScreen so back navigation returns to LoginScreen',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(393, 852));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final helper = ApiBaseHelper(baseUrl: 'https://api.example.com/v1');
      await tester.pumpWidget(_buildTestApp(helper));

      await tester.tap(find.text('Create an account'));
      await tester.pumpAndSettle();
      expect(find.text('Create an account'), findsOneWidget);

      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      expect(navigator.canPop(), isTrue);
      await navigator.maybePop();
      await tester.pumpAndSettle();
      expect(find.text('Welcome back'), findsOneWidget);
    },
  );
}
