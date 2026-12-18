import 'dart:convert';

import 'package:civic_connect/res/res_text_styles.dart';
import 'package:civic_connect/utils/api/api_base_helper.dart';
import 'package:civic_connect/utils/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Widget _buildTestApp(ApiBaseHelper apiHelper) {
  return MaterialApp(
    theme: AppTheme.light,
    initialRoute: AppRoutes.login,
    onGenerateRoute: (settings) =>
        AppRoutes.onGenerateRoute(settings, apiHelper: apiHelper),
  );
}

void main() {
  testWidgets(
    'LoginScreen validates empty fields and displays error snackbar on 401',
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

      // Valid inputs submit to repo and show failure message
      await tester.enterText(
        find.widgetWithText(TextFormField, 'name@example.com'),
        'user@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'At least 6 characters'),
        'secret1',
      );
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();

      expect(find.text('Invalid credentials'), findsOneWidget);
    },
  );

  testWidgets(
    'LoginScreen navigates to HomeScreen on Explore demo and signs out',
    (tester) async {
      final helper = ApiBaseHelper(baseUrl: 'https://api.example.com/v1');
      await tester.pumpWidget(_buildTestApp(helper));

      await tester.tap(find.text('Explore demo'));
      await tester.pumpAndSettle();

      expect(find.text('Demo Mode · Surat'), findsOneWidget);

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
