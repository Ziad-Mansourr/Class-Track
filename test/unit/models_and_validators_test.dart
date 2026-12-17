import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:class_track/models/record_model.dart';
import 'package:class_track/models/session_model.dart';
import 'package:class_track/utils/validators.dart';
import 'package:class_track/viewmodels/session_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes/fake_repositories.dart';

void main() {
  group('SessionModel', () {
    test('isOpenAt is true before the expiry time', () {
      final session = makeSession();
      expect(session.isOpenAt(DateTime.now()), isTrue);
    });

    test('isOpenAt is false after the expiry time', () {
      final session = makeSession(expired: true);
      expect(session.isOpenAt(DateTime.now()), isFalse);
    });

    test('toMap and fromMap keep every field of a quiz session', () {
      final session = makeSession(mode: 'quiz');
      final copy = SessionModel.fromMap(session.id, session.toMap());
      expect(copy.classID, session.classID);
      expect(copy.mode, 'quiz');
      expect(copy.radius, session.radius);
      expect(copy.latitude, session.latitude);
      expect(copy.expiryTime, session.expiryTime);
      expect(copy.questions.length, 5);
      expect(copy.questions[2].correctIndex, session.questions[2].correctIndex);
    });

    test('toMap leaves out the questions in punch-in mode', () {
      expect(makeSession().toMap().containsKey('questions'), isFalse);
    });
  });

  group('RecordModel', () {
    test('toMap does not contain the timestamp, the repository adds it', () {
      expect(makeRecord(status: 'present').toMap().containsKey('timestamp'), isFalse);
    });

    test('fromMap reads the status and the score', () {
      final record = RecordModel.fromMap('x', {
        'status': 'present',
        'quizScore': 4,
        'quizSubmitted': true,
        'timestamp': Timestamp.fromDate(DateTime(2026, 1, 1)),
      });
      expect(record.isPresent, isTrue);
      expect(record.quizScore, 4);
    });
  });

  group('Validators', () {
    test('email accepts a normal address', () {
      expect(Validators.email('a@b.co'), isNull);
    });

    test('email rejects text without an at sign', () {
      expect(Validators.email('abc'), 'Enter a valid email');
    });

    test('password needs at least 6 characters', () {
      expect(Validators.password('12345'), 'Password must be at least 6 characters');
      expect(Validators.password('123456'), isNull);
    });

    test('rePassword must match the password', () {
      expect(Validators.rePassword('abc', 'abd'), 'Passwords do not match');
      expect(Validators.rePassword('abc', 'abc'), isNull);
    });

    test('name and student ID are required', () {
      expect(Validators.name(' '), 'Name is required');
      expect(Validators.studentId(''), 'Student ID is required');
    });
  });

  group('SessionViewModel counting and rows', () {
    final viewModel = SessionViewModel(
      FakeSessionRepository(),
      FakeAttendanceRepository(),
      FakeLocationRepository(),
    );

    test('counts present, rejected and waiting students', () {
      final records = [makeRecord(status: 'present'), makeRecord(status: 'rejected')];
      expect(viewModel.presentCount(records), 1);
      expect(viewModel.rejectedCount(records), 1);
      expect(viewModel.waitingCount(5, records), 3);
      expect(viewModel.waitingCount(1, records), 0);
    });

    test('lists an enrolled student without a record as absent', () {
      final session = makeSession();
      final students = [
        EnrollmentRow.sara(),
        EnrollmentRow.omar(),
      ];
      final rows = viewModel.buildRows(session, [makeRecord(status: 'present')], students);
      expect(rows.length, 2);
      expect(rows.where((r) => r.status == 'absent').single.name, 'Omar Hassan');
      expect(rows.where((r) => r.status == 'absent').single.meta, 'No attempt');
    });

    test('filterRows keeps only the chosen status', () {
      final session = makeSession();
      final rows = viewModel.buildRows(
        session,
        [makeRecord(status: 'present')],
        [EnrollmentRow.omar()],
      );
      expect(viewModel.filterRows(rows, 'absent').length, 1);
      expect(viewModel.filterRows(rows, 'all').length, 2);
    });

    test('averageScore is a dash when nobody submitted a quiz', () {
      expect(viewModel.averageScore([makeRecord(status: 'present')]), '-');
    });
  });
}
