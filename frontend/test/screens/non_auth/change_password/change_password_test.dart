import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:civic_connect/res/res_text_styles.dart';
import 'package:civic_connect/screens/non_auth/change_password/change_password_sheet.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:civic_connect/utils/api/api_base_helper.dart';
import 'package:civic_connect/utils/constant.dart';

void main() {
  testWidgets(
    'ChangePasswordSheet validates passwords and returns true on success',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(393, 852));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      bool? sheetResult;

      await tester.pumpWidget(
        ScreenUtilInit(
          key: UniqueKey(),
          designSize: AppConstants.designSize,
          minTextAdapt: true,
          fontSizeResolver: FontSizeResolvers.radius,
          builder: (_, _) => MaterialApp(
            theme: AppTheme.light,
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () async {
                      sheetResult = await showChangePasswordSheet(
                        context: context,
                        apiHelper: ApiBaseHelper(
                          client: MockClient((request) async {
                            expect(
                              request.url.path,
                              '/api/auth/change-password',
                            );
                            return http.Response('{}', 200);
                          }),
                        ),
                      );
                    },
                    child: const Text('Open reset sheet'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open reset sheet'));
      await tester.pumpAndSettle();

      expect(find.byType(ChangePasswordSheet), findsOneWidget);
      expect(find.text('Set a new password'), findsOneWidget);

      await tester.ensureVisible(find.text('Update password'));
      await tester.tap(find.text('Update password'));
      await tester.pump();
      expect(find.text('Password is required.'), findsOneWidget);
      expect(find.text('Confirm password is required.'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter current password'),
        'OldPass@123',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter new password'),
        'NewPass@123',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Re-enter new password'),
        'Mismatch@123',
      );
      await tester.ensureVisible(find.text('Update password'));
      await tester.tap(find.text('Update password'));
      await tester.pump();
      expect(find.text('Passwords do not match.'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Re-enter new password'),
        'NewPass@123',
      );
      await tester.ensureVisible(find.text('Update password'));
      await tester.tap(find.text('Update password'));
      await tester.pumpAndSettle();

      expect(find.byType(ChangePasswordSheet), findsNothing);
      expect(sheetResult, isTrue);
    },
  );
}
