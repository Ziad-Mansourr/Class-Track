import 'package:class_track/utils/attendance_rules.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes/fake_repositories.dart';

void main() {
  test('isWithinRadius is true when the distance is exactly on the radius', () {
    expect(isWithinRadius(50, 50), isTrue);
  });

  test('isWithinRadius is false when the distance is outside the radius', () {
    expect(isWithinRadius(50.1, 50), isFalse);
  });

  test('isSessionOpen is false exactly at the expiry time', () {
    final session = makeSession();
    expect(isSessionOpen(session, session.expiryTime.toDate()), isFalse);
  });

  test('canAttempt is false when the student is already present', () {
    expect(canAttempt(makeRecord(status: 'present')), isFalse);
  });

  test('canAttempt is true when the old record was rejected', () {
    expect(canAttempt(makeRecord(status: 'rejected')), isTrue);
  });

  test('calculateQuizScore counts only the correct answers in a mixed list', () {
    final questions = makeQuestions();
    final answers = <int?>[
      questions[0].correctIndex,
      (questions[1].correctIndex + 1) % 4,
      questions[2].correctIndex,
      (questions[3].correctIndex + 1) % 4,
      questions[4].correctIndex,
    ];
    expect(calculateQuizScore(questions, answers), 3);
  });
}
