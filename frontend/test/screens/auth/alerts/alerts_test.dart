import 'package:civic_connect/screens/auth/explore/models/explore_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:civic_connect/res/res_text_styles.dart';
import 'package:civic_connect/screens/auth/alerts/alerts.dart';
import 'package:civic_connect/screens/auth/alerts/repo/alerts_repo.dart';
import 'package:civic_connect/utils/api/api_base_helper.dart';
import 'package:civic_connect/utils/constant.dart';

Widget _wrapAlertsApp(AlertsRepo repo) {
  return ScreenUtilInit(
    key: UniqueKey(),
    designSize: AppConstants.designSize,
    minTextAdapt: true,
    fontSizeResolver: FontSizeResolvers.radius,
    builder: (_, _) => MaterialApp(
      theme: AppTheme.light,
      home: AlertsScreen(repo: repo),
    ),
  );
}

void main() {
  testWidgets(
    'AlertsScreen displays unread count, filters unread items, and marks alerts read',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(393, 852));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final repo = TestAlerts();
      await tester.pumpWidget(_wrapAlertsApp(repo));
      await tester.pumpAndSettle();

      expect(find.text('Alerts'), findsOneWidget);
      expect(find.text('2 unread'), findsOneWidget);
      expect(find.text('New pothole nearby'), findsOneWidget);
      expect(find.text('Bin cleanup in progress'), findsOneWidget);
      expect(find.text('Can you check the new lamp?'), findsOneWidget);
      expect(find.text('Tap an alert to view the issue.'), findsOneWidget);

      await tester.tap(find.text('New pothole nearby'));
      await tester.pumpAndSettle();
      expect(find.text('1 unread'), findsOneWidget);

      await tester.tap(find.byTooltip('Show unread only'));
      await tester.pumpAndSettle();
      expect(find.text('Bin cleanup in progress'), findsNothing);
      expect(find.text('Can you check the new lamp?'), findsOneWidget);

      await tester.tap(find.byTooltip('Show all alerts'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Mark all read'));
      await tester.pumpAndSettle();
      expect(find.text('All caught up'), findsOneWidget);
    },
  );
}

class TestAlerts extends AlertsRepo {
  TestAlerts() : super(ApiBaseHelper());
  @override
  Future<List<CivicAlertItem>> fetchAlerts() async => [
    for (final title in [
      'New pothole nearby',
      'Bin cleanup in progress',
      'Can you check the new lamp?',
    ])
      CivicAlertItem(
        id: title,
        title: title,
        isRead: title.startsWith('Bin'),
        locationLabel: 'Home',
        metaLabel: 'Today',
        category: IssueCategory.garbage,
      ),
  ];
  @override
  Future<void> read(String id) async {}
  @override
  Future<void> readAll() async {}
}
