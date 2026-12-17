import 'package:class_track/providers/user_provider.dart';
import 'package:class_track/screens/auth/login_screen.dart';
import 'package:class_track/viewmodels/auth_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../fakes/fake_repositories.dart';

Widget buildScreen(FakeAuthRepository auth) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => UserProvider()),
      ChangeNotifierProvider(create: (_) => AuthViewModel(auth)),
    ],
    child: const MaterialApp(home: LoginScreen()),
  );
}

void main() {
  testWidgets('shows the validation messages for an empty form', (tester) async {
    final auth = FakeAuthRepository();
    await tester.pumpWidget(buildScreen(auth));
    await tester.tap(find.text('Log in'));
    await tester.pump();
    expect(find.text('Enter a valid email'), findsOneWidget);
    expect(find.text('Password must be at least 6 characters'), findsOneWidget);
    expect(auth.signOutCalls, 0);
  });

  testWidgets('shows the role message when the account has another role', (tester) async {
    final auth = FakeAuthRepository()..user = makeStudent();
    await tester.pumpWidget(buildScreen(auth));
    await tester.tap(find.text('Teacher'));
    await tester.pump();
    await tester.enterText(find.byType(TextFormField).first, 'sara@uni.edu');
    await tester.enterText(find.byType(TextFormField).last, 'secret1');
    await tester.tap(find.text('Log in'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('This account is registered as a student.'), findsOneWidget);
    expect(auth.signOutCalls, 1);
  });
}
