import 'package:civic_connect/utils/constant.dart';
import 'package:civic_connect/widget/view/common_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'CommonButton renders variants, handles taps, and shows loading',
    (tester) async {
      var tapCount = 0;

      await tester.pumpWidget(
        ScreenUtilInit(
          key: UniqueKey(),
          designSize: AppConstants.designSize,
          minTextAdapt: true,
          fontSizeResolver: FontSizeResolvers.radius,
          builder: (_, _) => MaterialApp(
            home: Scaffold(
              body: Column(
                children: [
                  CommonButton(label: 'Sign in', onPressed: () => tapCount++),
                  CommonButton(
                    label: 'Create an account',
                    variant: CommonButtonVariant.soft,
                    onPressed: () => tapCount++,
                  ),
                  CommonButton(
                    label: 'Explore demo',
                    variant: CommonButtonVariant.link,
                    trailingIcon: const Icon(Icons.arrow_forward, size: 16),
                    onPressed: () => tapCount++,
                  ),
                  CommonButton(
                    label: 'Loading',
                    isLoading: true,
                    onPressed: () => tapCount++,
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Sign in'));
      await tester.tap(find.text('Create an account'));
      await tester.tap(find.text('Explore demo'));
      await tester.pump();

      expect(tapCount, 3);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Loading'), findsNothing);
    },
  );
}
