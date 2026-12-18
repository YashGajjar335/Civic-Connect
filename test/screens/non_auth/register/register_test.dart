import 'dart:convert';

import 'package:civic_connect/res/res_text_styles.dart';
import 'package:civic_connect/utils/api/api_base_helper.dart';
import 'package:civic_connect/utils/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Widget _buildTestApp(
  ApiBaseHelper apiHelper, {
  String initialRoute = AppRoutes.register,
}) {
  return MaterialApp(
    theme: AppTheme.light,
    initialRoute: initialRoute,
    onGenerateRoute: (settings) =>
        AppRoutes.onGenerateRoute(settings, apiHelper: apiHelper),
  );
}

Future<void> _scrollAndTap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
}

void main() {
  testWidgets(
    'RegisterScreen validates all fields and navigates to HomeScreen on success',
    (tester) async {
      final helper = ApiBaseHelper(
        baseUrl: 'https://api.example.com/v1',
        client: MockClient((_) async {
          return http.Response(
            jsonEncode({
              'token': 'reg-tok',
              'user': {'name': 'Asha Patel', 'email': 'asha@example.com'},
            }),
            201,
          );
        }),
      );

      await tester.pumpWidget(_buildTestApp(helper));

      expect(find.text('Create an account'), findsOneWidget);
      expect(
        find.text(
          'Create your resident account to report and track civic issues.',
        ),
        findsOneWidget,
      );

      // Empty submit shows required validation errors for every field
      await _scrollAndTap(tester, find.text('Create account'));
      await tester.pump();
      expect(find.text('Full name is required.'), findsOneWidget);
      expect(find.text('Email is required.'), findsOneWidget);
      expect(find.text('Password is required.'), findsOneWidget);
      expect(find.text('Confirm password is required.'), findsOneWidget);
      expect(find.text('Aadhaar number is required.'), findsOneWidget);

      // Weak password and short Aadhaar trigger specific validation messages
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter your full name'),
        'Asha Patel',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter your email address'),
        'asha@example.com',
      );
      await tester.enterText(
        find.widgetWithText(
          TextFormField,
          '8+ chars with A-Z, a-z, 0-9 & symbol',
        ),
        'weakpass',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Re-enter your password'),
        'different',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter 12-digit Aadhaar number'),
        '12345',
      );

      await _scrollAndTap(tester, find.text('Create account'));
      await tester.pump();
      expect(
        find.text('Password must contain at least one uppercase letter.'),
        findsOneWidget,
      );
      expect(find.text('Passwords do not match.'), findsOneWidget);
      expect(find.text('Aadhaar number must be 12 digits.'), findsOneWidget);

      // Missing special character is rejected
      await tester.enterText(
        find.widgetWithText(
          TextFormField,
          '8+ chars with A-Z, a-z, 0-9 & symbol',
        ),
        'Password1',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Re-enter your password'),
        'Password1',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter 12-digit Aadhaar number'),
        '234567890123',
      );
      await _scrollAndTap(tester, find.text('Create account'));
      await tester.pump();
      expect(
        find.text('Password must contain at least one special character.'),
        findsOneWidget,
      );

      // Fill strong matching password and valid 12-digit Aadhaar
      await tester.enterText(
        find.widgetWithText(
          TextFormField,
          '8+ chars with A-Z, a-z, 0-9 & symbol',
        ),
        'Civic@123',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Re-enter your password'),
        'Civic@123',
      );

      await _scrollAndTap(tester, find.text('Create account'));
      await tester.pumpAndSettle();

      expect(find.text('Welcome, Asha Patel'), findsOneWidget);
    },
  );

  testWidgets(
    'RegisterScreen switches back to LoginScreen and has no guest option',
    (tester) async {
      final helper = ApiBaseHelper(baseUrl: 'https://api.example.com/v1');
      await tester.pumpWidget(_buildTestApp(helper));

      expect(find.text('Continue as guest'), findsNothing);

      await _scrollAndTap(tester, find.text('Already registered? Sign in'));
      await tester.pumpAndSettle();
      expect(find.text('Welcome back'), findsOneWidget);

      await _scrollAndTap(tester, find.text('Create an account'));
      await tester.pumpAndSettle();
      expect(find.text('Create an account'), findsOneWidget);
    },
  );

  testWidgets(
    'RegisterScreen renders cleanly on mobile and desktop viewports',
    (tester) async {
      final helper = ApiBaseHelper(baseUrl: 'https://api.example.com/v1');

      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.pumpWidget(_buildTestApp(helper));
      expect(find.text('Create an account'), findsOneWidget);
      expect(find.text('Civic Connect · Surat'), findsNothing);

      await tester.binding.setSurfaceSize(const Size(1280, 800));
      await tester.pumpAndSettle();
      expect(find.text('Create an account'), findsOneWidget);
      expect(find.text('Civic Connect · Surat'), findsOneWidget);

      await tester.binding.setSurfaceSize(null);
    },
  );
}
