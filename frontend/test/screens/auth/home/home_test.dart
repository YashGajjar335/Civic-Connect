import 'package:civic_connect/res/res_text_styles.dart';
import 'package:civic_connect/services/local_session_store.dart';
import 'package:civic_connect/screens/non_auth/login/repo/login_repo.dart';
import 'package:civic_connect/utils/api/api_base_helper.dart';
import 'package:civic_connect/utils/app_routes.dart';
import 'package:civic_connect/utils/constant.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _buildDashboardApp() {
  return ScreenUtilInit(
    key: UniqueKey(),
    designSize: AppConstants.designSize,
    minTextAdapt: true,
    fontSizeResolver: FontSizeResolvers.radius,
    builder: (_, _) => MaterialApp(
      theme: AppTheme.light,
      onGenerateInitialRoutes: (_) => [
        AppRoutes.onGenerateRoute(
          const RouteSettings(
            name: AppRoutes.home,
            arguments: LoginSession(
              email: 'asha@example.com',
              name: 'Asha Patel',
              token: 'mock-tok',
            ),
          ),
          apiHelper: ApiBaseHelper(),
        ),
      ],
      onGenerateRoute: AppRoutes.onGenerateRoute,
    ),
  );
}

void main() {
  setUp(() async {
    await LocalSessionStore.instance.saveSession(
      const LoginSession(
        email: 'asha@example.com',
        name: 'Asha Patel',
        token: 'mock-tok',
      ),
    );
  });

  tearDown(() => LocalSessionStore.instance.clearSession());

  testWidgets(
    'Dashboard switches between Explore, Saved, Alerts, Profile and opens Report via central FAB',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(393, 852));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(_buildDashboardApp());
      await tester.pumpAndSettle();

      expect(find.text('Explore'), findsWidgets);
      expect(find.text('Saved'), findsWidgets);
      expect(find.text('Alerts'), findsWidgets);
      expect(find.text('Profile'), findsWidgets);
      expect(find.byIcon(Icons.add), findsOneWidget);

      await tester.tap(find.text('Saved').last);
      await tester.pumpAndSettle();
      expect(find.text('Saved'), findsWidgets);

      await tester.tap(find.text('Alerts').last);
      await tester.pumpAndSettle();
      expect(find.text('Alerts'), findsWidgets);

      await tester.tap(find.text('Profile').last);
      await tester.pumpAndSettle();
      expect(find.byTooltip('Sign out'), findsOneWidget);

      await tester.tap(find.byTooltip('Report'));
      await tester.pumpAndSettle();
      expect(find.text('Report'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byTooltip('Sign out'), findsOneWidget);
    },
  );

  testWidgets('Dashboard renders cleanly in landscape and desktop viewports', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(852, 393));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_buildDashboardApp());
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.add), findsOneWidget);

    await tester.binding.setSurfaceSize(const Size(1280, 800));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.add), findsOneWidget);
  });
}
