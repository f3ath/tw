import 'package:flutter_test/flutter_test.dart';

Future<void> expectBackBlocked(WidgetTester tester, Finder form) async {
  await tester.pageBack();
  await tester.pumpAndSettle();
  expect(form, findsOneWidget);
}
