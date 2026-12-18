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
import 'package:pinput/pinput.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _buildTestApp(
  ApiBaseHelper apiHelper, {
  String initialRoute = AppRoutes.register,
}) {
  return ScreenUtilInit(
    key: UniqueKey(),
    designSize: AppConstants.designSize,
    minTextAdapt: true,
    fontSizeResolver: FontSizeResolvers.radius,
    builder: (_, _) => MaterialApp(
      theme: AppTheme.light,
      initialRoute: initialRoute,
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
    'RegisterScreen validates all fields, renders requirement notes without scrolling, and navigates to HomeScreen',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(393, 852));
      addTearDown(() => tester.binding.setSurfaceSize(null));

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

      expect(find.byType(SingleChildScrollView), findsOneWidget);
      expect(find.text('Create an account'), findsOneWidget);
      expect(
        find.text(
          'Create your resident account to report and track civic issues.',
        ),
        findsOneWidget,
      );
      expect(
        find.text(
          'NOTE: Password must be at least 8 characters long and include at least one uppercase letter, one lowercase letter, one number, and one special character.',
        ),
        findsOneWidget,
      );
      expect(
        find.text('NOTE: Confirm password must match the original password.'),
        findsOneWidget,
      );
      expect(
        find.text(
          'NOTE: Required for resident identity verification when submitting civic reports.',
        ),
        findsOneWidget,
      );

      // All 5 Sign Up text input fields share identical height
      final textFormFields = find.byType(TextFormField);
      expect(textFormFields, findsNWidgets(5));
      final firstFieldHeight = tester.getSize(textFormFields.at(0)).height;
      for (var i = 1; i < 5; i++) {
        expect(tester.getSize(textFormFields.at(i)).height, firstFieldHeight);
      }

      // Empty submit shows required validation errors for every field without scrolling
      await tester.tap(find.text('Create account'));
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
        find.widgetWithText(TextFormField, 'Enter your password'),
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

      await tester.tap(find.text('Create account'));
      await tester.pump();
      expect(
        find.text('Password must contain at least one uppercase letter.'),
        findsOneWidget,
      );
      expect(find.text('Passwords do not match.'), findsOneWidget);
      expect(find.text('Aadhaar number must be 12 digits.'), findsOneWidget);

      // Missing special character is rejected
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter your password'),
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
      await tester.tap(find.text('Create account'));
      await tester.pump();
      expect(
        find.text('Password must contain at least one special character.'),
        findsOneWidget,
      );

      // Fill strong matching password and valid 12-digit Aadhaar
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter your password'),
        'Civic@123',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Re-enter your password'),
        'Civic@123',
      );

      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();

      expect(find.text('Verify your email'), findsOneWidget);
      expect(find.byType(Pinput), findsOneWidget);
      expect(
        find.text(
          'Enter the 6-digit verification code sent to asha@example.com.',
        ),
        findsOneWidget,
      );

      await tester.enterText(find.byType(Pinput), '123456');
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();

      expect(find.text('Explore'), findsWidgets);
    },
  );

  testWidgets(
    'RegisterScreen switches back to LoginScreen and has no guest option',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(393, 852));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final helper = ApiBaseHelper(baseUrl: 'https://api.example.com/v1');
      await tester.pumpWidget(_buildTestApp(helper));

      expect(find.text('Continue as guest'), findsNothing);

      await tester.tap(find.text('Already registered? Sign in'));
      await tester.pumpAndSettle();
      expect(find.text('Welcome back'), findsOneWidget);

      await tester.tap(find.text('Create an account'));
      await tester.pumpAndSettle();
      expect(find.text('Create an account'), findsOneWidget);
    },
  );

  testWidgets(
    'RegisterScreen renders cleanly on iPhone 16, open keyboard, landscape, and desktop viewports',
    (tester) async {
      final helper = ApiBaseHelper(baseUrl: 'https://api.example.com/v1');

      await tester.binding.setSurfaceSize(const Size(393, 852));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(_buildTestApp(helper));
      expect(find.text('Create an account'), findsOneWidget);
      expect(find.text('Civic Connect · Surat'), findsNothing);

      // Simulate open soft keyboard (320px bottom inset on iPhone 16)
      tester.view.viewInsets = FakeViewPadding(
        bottom: 320 * tester.view.devicePixelRatio,
      );
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Create account'));
      await tester.pumpAndSettle();
      expect(find.text('Create account'), findsOneWidget);

      // Clear keyboard and verify landscape mobile orientation (852 x 393)
      tester.view.resetViewInsets();
      await tester.binding.setSurfaceSize(const Size(852, 393));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Create account'));
      await tester.pumpAndSettle();
      expect(find.text('Create account'), findsOneWidget);

      // Verify desktop viewport (1280 x 800)
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      await tester.pumpAndSettle();
      expect(find.text('Create an account'), findsOneWidget);
      expect(find.text('Civic Connect · Surat'), findsOneWidget);
    },
  );

  testWidgets(
    'RegisterScreen preserves focus during scroll and dismisses keyboard on outside tap',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(393, 852));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final helper = ApiBaseHelper(baseUrl: 'https://api.example.com/v1');
      await tester.pumpWidget(_buildTestApp(helper));

      await tester.tap(
        find.widgetWithText(TextFormField, 'Enter your full name'),
      );
      await tester.pump();
      expect(FocusManager.instance.primaryFocus, isNotNull);
      expect(FocusManager.instance.primaryFocus!.hasPrimaryFocus, isTrue);

      // Vertical drag when keyboard is open does not unfocus/dismiss keyboard
      tester.view.viewInsets = FakeViewPadding(
        bottom: 320 * tester.view.devicePixelRatio,
      );
      addTearDown(tester.view.resetViewInsets);
      await tester.pump();
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -120),
      );
      await tester.pumpAndSettle();
      expect(FocusManager.instance.primaryFocus?.context, isNotNull);
      expect(FocusManager.instance.primaryFocus is FocusScopeNode, isFalse);

      // Tapping non-input header area dismisses focus cleanly
      await tester.tap(find.text('Create an account'));
      await tester.pump();
      expect(FocusManager.instance.primaryFocus is FocusScopeNode, isTrue);
    },
  );
}
