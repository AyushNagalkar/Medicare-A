import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temp/main.dart';
import 'package:temp/theme_manager.dart';

void main() {
  testWidgets('MediCare app starts', (WidgetTester tester) async {
    // Create and load the theme manager
    final themeManager = ThemeManager();
    await themeManager.loadTheme();

    // Build our app and trigger a frame.
    await tester.pumpWidget(MyApp(themeManager: themeManager));

    // Verify that the app widget is present
    expect(find.byType(MyApp), findsOneWidget);
  });
}