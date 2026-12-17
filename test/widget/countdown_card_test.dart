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
  testWidgets('shows the time left as mm:ss', (tester) async {
    final expiry = DateTime.now().add(const Duration(seconds: 125));
    await tester.pumpWidget(buildCard(expiry, () {}));
    expect(find.textContaining('02:0'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('does not call onFinished while time is left', (tester) async {
    int calls = 0;
    final expiry = DateTime.now().add(const Duration(seconds: 30));
    await tester.pumpWidget(buildCard(expiry, () => calls++));
    await tester.pump(const Duration(seconds: 5));
    expect(calls, 0);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('calls onFinished once when the time is up', (tester) async {
    int calls = 0;
    final expiry = DateTime.now().add(const Duration(seconds: 2));
    await tester.pumpWidget(buildCard(expiry, () => calls++));
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(seconds: 3));
    expect(calls, 1);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('shows 00:00 and calls onFinished when the session already ended', (tester) async {
    int calls = 0;
    final expiry = DateTime.now().subtract(const Duration(seconds: 10));
    await tester.pumpWidget(buildCard(expiry, () => calls++));
    await tester.pump();
    expect(find.text('00:00'), findsOneWidget);
    expect(calls, 1);
    await tester.pumpWidget(const SizedBox());
  });
}
