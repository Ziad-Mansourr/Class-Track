import 'package:class_track/models/location_model.dart';
import 'package:class_track/utils/app_exception.dart';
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

  test('does not write when the session has expired', () async {
    sessions.session = makeSession(expired: true);
    await viewModel.punchIn(makeSession(), student);
    expect(viewModel.errorMessage, 'This session has ended.');
    expect(viewModel.result, isNull);
    expect(attendance.writeCount, 0);
  });

  test('does not write when the session was closed by the teacher', () async {
    sessions.session = makeSession(status: 'closed');
    await viewModel.punchIn(makeSession(), student);
    expect(viewModel.errorMessage, 'This session has ended.');
    expect(attendance.writeCount, 0);
  });

  test('does not write when the student is already present', () async {
    attendance.records['session1_student1'] = makeRecord(status: 'present');
    await viewModel.punchIn(makeSession(), student);
    expect(viewModel.errorMessage, 'You are already marked present.');
    expect(attendance.writeCount, 0);
  });

  test('lets a student with a rejected record try again', () async {
    attendance.records['session1_student1'] = makeRecord(status: 'rejected');
    locations.distance = 5;
    await viewModel.punchIn(makeSession(), student);
    expect(viewModel.result!.status, 'present');
    expect(attendance.records['session1_student1']!.status, 'present');
  });

  test('does not write when the student is not enrolled', () async {
    attendance.enrolled = false;
    await viewModel.punchIn(makeSession(), student);
    expect(viewModel.errorMessage, 'You are not enrolled in this class.');
    expect(attendance.writeCount, 0);
  });

  test('does not write when the location is mocked', () async {
    locations.location = LocationModel(
      latitude: 24.0,
      longitude: 46.0,
      accuracy: 5,
      isMocked: true,
    );
    await viewModel.punchIn(makeSession(), student);
    expect(viewModel.errorMessage, 'Fake location detected. Turn off mock locations.');
    expect(attendance.writeCount, 0);
  });

  test('shows the location message when the GPS fails with a known error', () async {
    locations.failure = AppException('Location service is off. Turn it on and try again.');
    await viewModel.punchIn(makeSession(), student);
    expect(viewModel.errorMessage, 'Location service is off. Turn it on and try again.');
    expect(attendance.writeCount, 0);
  });

  test('shows a generic location message when the GPS fails with an unknown error', () async {
    locations.failure = StateError('platform crash');
    await viewModel.punchIn(makeSession(), student);
    expect(viewModel.errorMessage, 'Could not get your location. Try again.');
    expect(viewModel.isLoading, isFalse);
  });

  test('shows the server message when saving the record is refused', () async {
    attendance.saveFailure =
        AppException('The server could not verify your attendance. Try again.');
    await viewModel.punchIn(makeSession(), student);
    expect(viewModel.errorMessage, 'The server could not verify your attendance. Try again.');
    expect(viewModel.result, isNull);
  });

  test('loadDistance stores the distance to the teacher', () async {
    locations.distance = 42;
    await viewModel.loadDistance(makeSession());
    expect(viewModel.distance, 42);
    expect(viewModel.locationReady, isTrue);
    expect(viewModel.distanceError, isNull);
  });

  test('loadDistance stores the error message when the location fails', () async {
    locations.failure = AppException('Location permission was denied.');
    await viewModel.loadDistance(makeSession());
    expect(viewModel.locationReady, isFalse);
    expect(viewModel.distanceError, 'Location permission was denied.');
  });

  test('reset clears the result and the message', () async {
    await viewModel.punchIn(makeSession(), student);
    viewModel.reset();
    expect(viewModel.result, isNull);
    expect(viewModel.errorMessage, isNull);
  });
}
