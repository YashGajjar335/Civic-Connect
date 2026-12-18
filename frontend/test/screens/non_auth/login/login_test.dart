import 'dart:convert';

import 'package:civic_connect/res/res_text_styles.dart';
import 'package:civic_connect/screens/non_auth/change_password/change_password_sheet.dart';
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
    'LoginScreen requires non-empty email/password and displays error snackbar on 401',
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

      // Any non-empty password passes sign-in validation without complexity rules
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter your password'),
        'secret',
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

      expect(find.text('Explore'), findsWidgets);

      await tester.tap(find.text('Profile').last);
      await tester.pumpAndSettle();
      expect(find.byTooltip('Sign out'), findsOneWidget);

      await tester.tap(find.byTooltip('Sign out'));
      await tester.pumpAndSettle();

      expect(find.text('Welcome back'), findsOneWidget);
    },
  );

  testWidgets(
    'LoginScreen Forgot password bottom sheet opens OTP bottom sheet and ChangePassword bottom sheet',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(393, 852));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final helper = ApiBaseHelper(baseUrl: 'https://api.example.com/v1');
      await tester.pumpWidget(_buildTestApp(helper));

      await tester.tap(find.text('Forgot password?'));
      await tester.pumpAndSettle();
      expect(find.text('Forgot password'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter your email address').last,
        'asha@example.com',
      );
      await tester.tap(find.text('Send OTP'));
      await tester.pumpAndSettle();

      // OTP Verification opens as a bottom sheet with Pinput
      expect(find.text('Verify your email'), findsOneWidget);
      expect(find.byType(Pinput), findsOneWidget);
      expect(
        find.text(
          'Enter the 6-digit verification code sent to asha@example.com.',
        ),
        findsOneWidget,
      );

      await tester.enterText(find.byType(Pinput), '123456');
      await tester.pumpAndSettle();

      // Set new password opens as a bottom sheet over LoginScreen
      expect(find.byType(ChangePasswordSheet), findsOneWidget);
      expect(find.text('Set a new password'), findsOneWidget);
      expect(find.text('Welcome back'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter new password'),
        'NewPass@123',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Re-enter new password'),
        'NewPass@123',
      );
      await tester.tap(find.text('Update password'));
      await tester.pumpAndSettle();

      expect(find.byType(ChangePasswordSheet), findsNothing);
      expect(
        find.text('Password updated successfully. Please sign in.'),
        findsOneWidget,
      );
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
