
// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget

// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:vita_nova/main.dart';

void main() {
  testWidgets('Renders HomeScreen correctly', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const VitaNovaApp());

    // Verify that the AppBar title is rendered.
    expect(find.text('VITA-NOVA'), findsOneWidget);

    // Verify that the main welcome text is present.
    expect(find.text('Bienvenido a VITA-NOVA'), findsOneWidget);

    // Verify the search bar is present
    expect(find.byType(TextField), findsOneWidget);
  });
}
