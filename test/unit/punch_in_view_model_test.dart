import 'package:class_track/viewmodels/punch_in_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes/fake_repositories.dart';

void main() {
  late FakeSessionRepository sessions;
  late FakeAttendanceRepository attendance;
  late FakeLocationRepository locations;
  late PunchInViewModel viewModel;
  final student = makeStudent();

  setUp(() {
    sessions = FakeSessionRepository(makeSession());
    attendance = FakeAttendanceRepository();
    locations = FakeLocationRepository();
    viewModel = PunchInViewModel(sessions, attendance, locations);
  });

  test('saves a present record when the student is inside the radius', () async {
    locations.distance = 10;
    await viewModel.punchIn(makeSession(), student);
    expect(viewModel.errorMessage, isNull);
    expect(viewModel.result!.status, 'present');
    expect(attendance.records['session1_student1']!.status, 'present');
    expect(attendance.records['session1_student1']!.locationVerified, isTrue);
  });

  test('saves a rejected record when the student is outside the radius', () async {
    locations.distance = 120;
    await viewModel.punchIn(makeSession(), student);
    expect(viewModel.result!.status, 'rejected');
    expect(viewModel.result!.locationVerified, isFalse);
    expect(attendance.writeCount, 1);
  });
}
