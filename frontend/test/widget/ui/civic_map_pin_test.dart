import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:civic_connect/res/res_colors.dart';
import 'package:civic_connect/utils/constant.dart';
import 'package:civic_connect/widget/ui/civic_map_pin.dart';

void main() {
  testWidgets('CivicMapPin renders icon and scales cleanly when selected', (
    tester,
  ) async {
    await tester.pumpWidget(
      ScreenUtilInit(
        key: UniqueKey(),
        designSize: AppConstants.designSize,
        minTextAdapt: true,
        fontSizeResolver: FontSizeResolvers.radius,
        builder: (_, _) => const MaterialApp(
          home: Scaffold(
            body: Center(
              child: CivicMapPin(
                color: ResColors.categoryDrainage,
                icon: Icons.waves_rounded,
                isSelected: true,
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.byType(CivicMapPin), findsOneWidget);
    expect(find.byIcon(Icons.waves_rounded), findsOneWidget);
    final animated = tester.widget<AnimatedScale>(find.byType(AnimatedScale));
    expect(animated.scale, 1.16);
  });
}
