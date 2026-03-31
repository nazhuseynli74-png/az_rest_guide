import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:az_rest_guide/src/features/discovery/presentation/city_list_page.dart';
import 'package:az_rest_guide/src/features/discovery/presentation/city_list_widgets.dart';

void main() {
  testWidgets('City list renders with at least one entry', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: CityListPage(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(CityListPage), findsOneWidget);
    expect(find.byType(DiscoveryCityCard), findsWidgets);
  });
}
