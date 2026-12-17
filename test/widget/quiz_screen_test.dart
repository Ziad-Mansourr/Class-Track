import 'package:class_track/providers/user_provider.dart';
import 'package:class_track/screens/student/quiz_screen.dart';
import 'package:class_track/viewmodels/quiz_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../fakes/fake_repositories.dart';

Widget buildScreen(FakeAttendanceRepository attendance) {
  final session = makeSession(mode: 'quiz');
  final userProvider = UserProvider()..setUser(makeStudent());
  return MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: userProvider),
      ChangeNotifierProvider(
        create: (_) => QuizViewModel(
          FakeSessionRepository(session),
          attendance,
          FakeLocationRepository(),
        ),
      ),
    ],
    child: MaterialApp(home: QuizScreen(session: session)),
  );
}

void main() {
  testWidgets('cannot submit before all 5 questions are answered', (tester) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final attendance = FakeAttendanceRepository();
    await tester.pumpWidget(buildScreen(attendance));
    for (int i = 0; i < 4; i++) {
      await tester.tap(find.text('Next'));
      await tester.pump();
    }
    expect(find.text('Question 5 of 5'), findsOneWidget);
    await tester.tap(find.text('Submit'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Answer all 5 questions.'), findsOneWidget);
    expect(attendance.writeCount, 0);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('shows the first question and the countdown', (tester) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(buildScreen(FakeAttendanceRepository()));
    expect(find.text('Question 1'), findsOneWidget);
    expect(find.text('Question 1 of 5'), findsOneWidget);
    expect(find.text('Time left'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
