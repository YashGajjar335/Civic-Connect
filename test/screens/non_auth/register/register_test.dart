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
              'user': {'name': 'Demo resident', 'email': 'new@example.com'},
            }),
            201,
          );
        }),
      );

      await tester.pumpWidget(_buildTestApp(helper));

      expect(find.text('Create an account'), findsOneWidget);
      expect(
        find.text('Use fictional details for this local demo.'),
        findsOneWidget,
      );

      // Empty submit shows validation errors
      await _scrollAndTap(tester, find.text('Create account'));
      await tester.pump();
      expect(find.text('Name is required.'), findsOneWidget);
      expect(find.text('Email is required.'), findsOneWidget);
      expect(find.text('Password is required.'), findsOneWidget);
      expect(find.text('Aadhaar number is required.'), findsOneWidget);

      // Fill valid values including 12-digit dummy Aadhaar
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Demo resident'),
        'Demo resident',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'name@example.com'),
        'new@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'At least 6 characters'),
        'secret1',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, '999999999999'),
        '999999999999',
      );

      await _scrollAndTap(tester, find.text('Create account'));
      await tester.pumpAndSettle();

      expect(find.text('Welcome, Demo resident'), findsOneWidget);
    },
  );

  testWidgets(
    'RegisterScreen switches back to LoginScreen and supports Explore demo',
    (tester) async {
      final helper = ApiBaseHelper(baseUrl: 'https://api.example.com/v1');
      await tester.pumpWidget(_buildTestApp(helper));

      await _scrollAndTap(tester, find.text('Already registered? Sign in'));
      await tester.pumpAndSettle();
      expect(find.text('Welcome back'), findsOneWidget);

      await _scrollAndTap(tester, find.text('Create an account'));
      await tester.pumpAndSettle();
      expect(find.text('Create an account'), findsOneWidget);

      await _scrollAndTap(tester, find.text('Explore demo'));
      await tester.pumpAndSettle();
      expect(find.text('Demo Mode · Surat'), findsOneWidget);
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
