import 'package:class_track/providers/user_provider.dart';
import 'package:class_track/screens/student/punch_in_screen.dart';
import 'package:class_track/viewmodels/punch_in_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../fakes/fake_repositories.dart';

Widget buildScreen(FakeLocationRepository locations) {
  final session = makeSession();
  final userProvider = UserProvider()..setUser(makeStudent());
  return MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: userProvider),
      ChangeNotifierProvider(
        create: (_) => PunchInViewModel(
          FakeSessionRepository(session),
          FakeAttendanceRepository(),
          locations,
        ),
      ),
    ],
    child: MaterialApp(home: PunchInScreen(session: session)),
  );
}

void usePhoneScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  testWidgets('shows the distance to the teacher before the tap', (tester) async {
    usePhoneScreen(tester);
    final locations = FakeLocationRepository()..distance = 23;
    await tester.pumpWidget(buildScreen(locations));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Distance to teacher: 23 m'), findsOneWidget);
    expect(find.text('Granted'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('shows Outside allowed area after tapping when the student is too far', (tester) async {
    usePhoneScreen(tester);
    final locations = FakeLocationRepository()..distance = 400;
    await tester.pumpWidget(buildScreen(locations));
    await tester.pump();
    await tester.tap(find.text('PUNCH IN'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Outside allowed area'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpWidget(const SizedBox());
  });

}
