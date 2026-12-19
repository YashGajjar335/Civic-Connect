import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:civic_connect/res/res_text_styles.dart';
import 'package:civic_connect/screens/auth/explore/models/explore_models.dart';
import 'package:civic_connect/screens/auth/saved/repo/saved_repo.dart';
import 'package:civic_connect/screens/auth/saved/saved.dart';
import 'package:civic_connect/utils/api/api_base_helper.dart';
import 'package:civic_connect/utils/constant.dart';

Widget _wrapSavedApp(SavedRepo repo) {
  return ScreenUtilInit(
    key: UniqueKey(),
    designSize: AppConstants.designSize,
    minTextAdapt: true,
    fontSizeResolver: FontSizeResolvers.radius,
    builder: (_, _) => MaterialApp(
      theme: AppTheme.light,
      home: SavedScreen(repo: repo),
    ),
  );
}

void main() {
  testWidgets(
    'SavedScreen renders title, alert locations, add/remove place, and followed issues',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(393, 852));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final repo = TestSaved();
      await tester.pumpWidget(_wrapSavedApp(repo));
      await tester.pumpAndSettle();

      expect(find.text('Saved'), findsOneWidget);
      expect(find.text('Alert locations'), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Following · 2'), findsOneWidget);
      expect(find.text('Overflowing garbage bin'), findsOneWidget);
      expect(find.text('Streetlight out'), findsOneWidget);

      await tester.tap(find.text('Add place'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).last, 'Va');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Vastrapur, Ahmedabad').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save alert location'));
      await tester.pumpAndSettle();
      expect(find.text('Work'), findsOneWidget);

      await tester.tap(find.byTooltip('Remove place').last);
      await tester.pumpAndSettle();
      expect(find.text('Work'), findsNothing);

      await tester.tap(find.byTooltip('Remove bookmark').first);
      await tester.pumpAndSettle();
      expect(find.text('Following · 1'), findsOneWidget);
    },
  );
}

class TestSaved extends SavedRepo {
  TestSaved() : super(ApiBaseHelper());
  final places = [
    const SavedAlertPlace(id: '1', label: 'Home', areaSubtitle: 'Test'),
  ];
  @override
  Future<List<SavedAlertPlace>> fetchAlertPlaces() async => List.of(places);
  @override
  Future<List<SavedAlertPlace>> addAlertPlace(SavedAlertPlace place) async {
    expect(place.latitude, 23.0387);
    places.add(place);
    return fetchAlertPlaces();
  }

  @override
  Future<List<SavedAlertPlace>> removeAlertPlace(String id) async {
    places.removeWhere((p) => p.id == id);
    return fetchAlertPlaces();
  }

  @override
  Future<void> unfollow(String id) async {}
  @override
  Future<List<ExploreIssue>> fetchFollowedIssues() async => [
    for (final title in ['Overflowing garbage bin', 'Streetlight out'])
      ExploreIssue.fromJson({'title': title, 'id': title, 'isSaved': true}),
  ];
}
