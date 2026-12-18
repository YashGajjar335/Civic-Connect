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
  testWidgets(
    'LoginScreen validates empty/weak fields and displays error snackbar on 401',
    (tester) async {
      final helper = ApiBaseHelper(
        baseUrl: 'https://api.example.com/v1',
        client: MockClient((_) async {
          return http.Response(
            jsonEncode({'message': 'Invalid credentials'}),
            401,
          );
        }),
      );

      await tester.pumpWidget(_buildTestApp(helper));

      // Empty submit triggers Validator messages
      await tester.tap(find.text('Sign in'));
      await tester.pump();
      expect(find.text('Email is required.'), findsOneWidget);
      expect(find.text('Password is required.'), findsOneWidget);

      // Weak password fails strict password policy
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter your email address'),
        'user@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter your password'),
        'weakpass1',
      );
      await tester.tap(find.text('Sign in'));
      await tester.pump();
      expect(
        find.text('Password must contain at least one uppercase letter.'),
        findsOneWidget,
      );

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter your password'),
        'Weakpass!',
      );
      await tester.tap(find.text('Sign in'));
      await tester.pump();
      expect(
        find.text('Password must contain at least one number.'),
        findsOneWidget,
      );

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter your password'),
        'Weakpass1',
      );
      await tester.tap(find.text('Sign in'));
      await tester.pump();
      expect(
        find.text('Password must contain at least one special character.'),
        findsOneWidget,
      );

      // Valid inputs submit to repo and show failure message
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter your password'),
        'Civic@123',
      );
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();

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

      expect(find.text('Welcome, Asha Patel'), findsOneWidget);

      await tester.tap(find.text('Sign out'));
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
    expect(find.text('Civic Connect · Surat'), findsNothing);

    await tester.binding.setSurfaceSize(const Size(1280, 800));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Civic Connect · Surat'), findsOneWidget);

    await tester.binding.setSurfaceSize(null);
  });
}
