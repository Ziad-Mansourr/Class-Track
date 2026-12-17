import 'package:class_track/providers/user_provider.dart';
import 'package:class_track/screens/student/join_class_screen.dart';
import 'package:class_track/utils/app_exception.dart';
import 'package:class_track/viewmodels/class_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../fakes/fake_repositories.dart';

Widget buildScreen(FakeClassRepository classes) {
  final userProvider = UserProvider()..setUser(makeStudent());
  return MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: userProvider),
      ChangeNotifierProvider(create: (_) => ClassViewModel(classes)),
    ],
    child: const MaterialApp(home: JoinClassScreen()),
  );
}

void main() {
  testWidgets('shows Class not found when the code does not exist', (tester) async {
    final classes = FakeClassRepository()..failure = AppException('Class not found');
    await tester.pumpWidget(buildScreen(classes));
    await tester.enterText(find.byType(TextFormField), 'zzzzzz');
    await tester.tap(find.text('Join'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Class not found'), findsOneWidget);
  });

  testWidgets('asks for the code when the field is empty', (tester) async {
    final classes = FakeClassRepository();
    await tester.pumpWidget(buildScreen(classes));
    await tester.tap(find.text('Join'));
    await tester.pump();
    expect(find.text('Enter the join code'), findsOneWidget);
    expect(classes.joinCalls, 0);
  });
}
