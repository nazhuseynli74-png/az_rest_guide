// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:az_rest_guide/main.dart';

void main() {
  testWidgets('City list renders with at least one entry', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: CityListPage()));
    await tester.pumpAndSettle();

    expect(find.text('Bakı'), findsOneWidget);
    expect(find.text('Gəncə'), findsOneWidget);
  });
}
