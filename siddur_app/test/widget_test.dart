import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siddur_app/main.dart';

void main() {
  testWidgets('SiddurHomePage renders wedding souvenir, prayers, and study tools without login gate',
      (WidgetTester tester) async {
    isFirebaseAvailable = false;

    await tester.pumpWidget(const MyApp());
    await tester.pump();

    expect(find.text('סידור תהלת ה׳'), findsOneWidget);
    expect(find.text('לכבוד 40 שנה ה׳ טבת דידן נצח'), findsOneWidget);
    expect(find.text('שחרית'), findsOneWidget);
    expect(find.text('מנחה'), findsOneWidget);
    expect(find.text('ערבית'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('תניא יומי'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('תניא יומי'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('מפתח הסידור המלא'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('מפתח הסידור המלא'), findsOneWidget);
  });
}
