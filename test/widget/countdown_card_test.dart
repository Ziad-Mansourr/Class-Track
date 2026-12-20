import 'package:class_track/widgets/countdown_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget buildCard(DateTime expiry, VoidCallback onFinished) {
  return MaterialApp(
    home: Scaffold(
      body: CountdownCard(
        title: 'Valid for',
        expiryTime: expiry,
        onFinished: onFinished,
        footer: 'Closes soon',
      ),
    ),
  );
}

void main() {
  testWidgets('calls onFinished once when the time is up', (tester) async {
    int calls = 0;
    final expiry = DateTime.now().add(const Duration(seconds: 2));
    await tester.pumpWidget(buildCard(expiry, () => calls++));
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(seconds: 3));
    expect(calls, 1);
    await tester.pumpWidget(const SizedBox());
  });
}
