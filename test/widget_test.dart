import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:califnco_water_app/main.dart';

void main() {
  testWidgets('App boots up successfully smoke test', (
    WidgetTester tester,
  ) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(
      const CalifncoApp(),
    ); // Ensure your main app widget is named CalifncoApp or MyApp

    // Since your app likely starts with a Splash Screen or Login Page,
    // we just verify that the app builds without throwing an exception.
    // If you have a specific text on the splash screen, you can test for it.

    // Let it settle (wait for animations/timers)
    await tester.pumpAndSettle();

    // Verify that the app didn't crash and rendered something
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
