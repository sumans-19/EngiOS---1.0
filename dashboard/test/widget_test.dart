
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dashboard/main.dart';

void main() {
  testWidgets('EngiOS application starts successfully',
      (WidgetTester tester) async {
    await tester.pumpWidget(const EngiOSApp());

    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
