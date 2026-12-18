import 'package:civic_connect/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('MyApp launches into LoginScreen', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('Create an account'), findsOneWidget);
    expect(find.text('Continue as guest'), findsNothing);
  });
}
