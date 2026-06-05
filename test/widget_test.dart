// Widget test for the distance indicator — the core safety component that
// enforces the 4 cm transfer rule visually.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nfc_token_app/widgets/distance_indicator.dart';

void main() {
  testWidgets('DistanceIndicator shows in-range message when within 4 cm',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: DistanceIndicator(distance: 1.5)),
    ));
    expect(find.text('1.5 cm'), findsOneWidget);
    expect(find.text('In range — hold steady'), findsOneWidget);
  });

  testWidgets('DistanceIndicator warns when devices are too far apart',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: DistanceIndicator(distance: 5.0)),
    ));
    expect(find.text('> 4 cm'), findsOneWidget);
    expect(find.text('Bring devices closer'), findsOneWidget);
  });
}
