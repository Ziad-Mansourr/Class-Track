import 'package:class_track/utils/attendance_rules.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes/fake_repositories.dart';

void main() {
  group('isWithinRadius', () {
    test('is true when the distance is inside the radius', () {
      expect(isWithinRadius(30, 50), isTrue);
    });

    test('is true when the distance is exactly on the radius', () {
      expect(isWithinRadius(50, 50), isTrue);
    });

    test('is false when the distance is outside the radius', () {
      expect(isWithinRadius(50.1, 50), isFalse);
    });
  });

  group('isSessionOpen', () {
    test('is true for an active session before its expiry time', () {
      final session = makeSession();
      expect(isSessionOpen(session, DateTime.now()), isTrue);
    });

    test('is false exactly at the expiry time', () {
      final session = makeSession();
      expect(isSessionOpen(session, session.expiryTime.toDate()), isFalse);
    });

    test('is false for a closed session even before the expiry time', () {
      final session = makeSession(status: 'closed');
      expect(isSessionOpen(session, DateTime.now()), isFalse);
    });
  });

  group('canAttempt', () {
    test('is true when there is no record yet', () {
      expect(canAttempt(null), isTrue);
    });

    test('is false when the student is already present', () {
      expect(canAttempt(makeRecord(status: 'present')), isFalse);
    });

    test('is true when the old record was rejected', () {
      expect(canAttempt(makeRecord(status: 'rejected')), isTrue);
    });
  });

  group('calculateQuizScore', () {
    final questions = makeQuestions();

    test('gives 5 when every answer is correct', () {
      final answers = questions.map<int?>((q) => q.correctIndex).toList();
      expect(calculateQuizScore(questions, answers), 5);
    });

    test('gives 0 when every answer is wrong', () {
      final answers = questions.map<int?>((q) => (q.correctIndex + 1) % 4).toList();
      expect(calculateQuizScore(questions, answers), 0);
    });

    test('counts only the correct answers in a mixed list', () {
      final answers = <int?>[
        questions[0].correctIndex,
        (questions[1].correctIndex + 1) % 4,
        questions[2].correctIndex,
        (questions[3].correctIndex + 1) % 4,
        questions[4].correctIndex,
      ];
      expect(calculateQuizScore(questions, answers), 3);
    });

    test('counts an unanswered question as wrong', () {
      final answers = <int?>[questions[0].correctIndex, null, null, null, null];
      expect(calculateQuizScore(questions, answers), 1);
    });
  });

  group('allAnswered', () {
    test('is true when all 5 questions have an answer', () {
      expect(allAnswered([0, 1, 2, 3, 0]), isTrue);
    });

    test('is false when one answer is missing', () {
      expect(allAnswered([0, 1, null, 3, 0]), isFalse);
    });

    test('is false when the list is shorter than 5', () {
      expect(allAnswered([0, 1, 2]), isFalse);
    });
  });

  group('decideStatus', () {
    test('is present inside the radius', () {
      expect(decideStatus(10, 50), 'present');
    });

    test('is rejected outside the radius', () {
      expect(decideStatus(80, 50), 'rejected');
    });
  });
}
