import 'package:class_track/viewmodels/quiz_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes/fake_repositories.dart';

void main() {
  late FakeAttendanceRepository attendance;
  late FakeLocationRepository locations;
  late QuizViewModel viewModel;
  final student = makeStudent();

  setUp(() {
    attendance = FakeAttendanceRepository();
    locations = FakeLocationRepository();
    final session = makeSession(mode: 'quiz');
    viewModel = QuizViewModel(FakeSessionRepository(session), attendance, locations);
  });

  test('asks for all 5 answers and writes nothing when one is missing', () async {
    final session = makeSession(mode: 'quiz');
    await viewModel.submitQuiz(session, student, [0, 1, null, 3, 0]);
    expect(viewModel.errorMessage, 'Answer all 5 questions.');
    expect(viewModel.result, isNull);
    expect(attendance.writeCount, 0);
  });

  test('saves the quiz score in the record', () async {
    final session = makeSession(mode: 'quiz');
    final answers = <int?>[
      session.questions[0].correctIndex,
      session.questions[1].correctIndex,
      session.questions[2].correctIndex,
      (session.questions[3].correctIndex + 1) % 4,
      (session.questions[4].correctIndex + 1) % 4,
    ];
    await viewModel.submitQuiz(session, student, answers);
    final saved = attendance.records['session1_student1']!;
    expect(saved.quizScore, 3);
    expect(saved.quizSubmitted, isTrue);
    expect(saved.status, 'present');
  });

  test('keeps the score when the student is outside the radius', () async {
    locations.distance = 500;
    final session = makeSession(mode: 'quiz');
    final answers = session.questions.map<int?>((q) => q.correctIndex).toList();
    await viewModel.submitQuiz(session, student, answers);
    expect(viewModel.result!.status, 'rejected');
    expect(viewModel.result!.quizScore, 5);
  });
}
