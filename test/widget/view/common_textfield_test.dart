import 'package:civic_connect/utils/constant.dart';
import 'package:civic_connect/utils/validators/validator.dart';
import 'package:civic_connect/widget/view/common_textfield.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'CommonTextField renders label, hint, icons, and validates input',
    (tester) async {
      final formKey = GlobalKey<FormState>();
      final controller = TextEditingController();
      final focusNode = FocusNode();

      await tester.pumpWidget(
        ScreenUtilInit(
          key: UniqueKey(),
          designSize: AppConstants.designSize,
          minTextAdapt: true,
          fontSizeResolver: FontSizeResolvers.radius,
          builder: (_, _) => MaterialApp(
            home: Scaffold(
              body: Form(
                key: formKey,
                child: CommonTextField(
                  controller: controller,
                  focusNode: focusNode,
                  label: 'Email',
                  hint: 'you@example.com',
                  prefixIcon: const Icon(Icons.email_outlined),
                  keyboardType: TextInputType.emailAddress,
                  validator: Validator.isEmail,
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Email'), findsOneWidget);
      expect(find.text('you@example.com'), findsOneWidget);
      expect(find.byIcon(Icons.email_outlined), findsOneWidget);

      expect(formKey.currentState!.validate(), isFalse);
      await tester.pump();
      expect(find.text('Email is required.'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField), 'user@example.com');
      expect(formKey.currentState!.validate(), isTrue);

      controller.dispose();
      focusNode.dispose();
    },
  );

  testWidgets(
    'CommonTextField toggles password visibility and respects readOnly/formatters',
    (tester) async {
      final controller = TextEditingController();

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
                  CommonTextField(
                    controller: controller,
                    label: 'Password',
                    isPassword: true,
                  ),
                  CommonTextField(
                    label: 'Code',
                    readOnly: true,
                    initialValue: '1234',
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);
      await tester.tap(find.byIcon(Icons.visibility_off_outlined));
      await tester.pump();
      expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);

      expect(find.text('1234'), findsOneWidget);
      controller.dispose();
    },
  );

  testWidgets(
    'CommonTextField renders title, NOTE prefix only when provided, and keeps uniform input height',
    (tester) async {
      await tester.pumpWidget(
        ScreenUtilInit(
          key: UniqueKey(),
          designSize: AppConstants.designSize,
          minTextAdapt: true,
          fontSizeResolver: FontSizeResolvers.radius,
          builder: (_, _) => const MaterialApp(
            home: Scaffold(
              body: Column(
                children: [
                  CommonTextField(title: 'Full name', hint: 'Enter name'),
                  CommonTextField(
                    title: 'Password',
                    hint: 'Enter password',
                    note: 'Minimum 8 characters required.',
                    isPassword: true,
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      expect(find.text('Full name'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
      expect(find.text('NOTE: Minimum 8 characters required.'), findsOneWidget);
      expect(find.textContaining('NOTE:'), findsOneWidget);

      final fields = find.byType(TextFormField);
      final nameHeight = tester.getSize(fields.at(0)).height;
      final passwordHeight = tester.getSize(fields.at(1)).height;
      expect(passwordHeight, nameHeight);
    },
  );
}
