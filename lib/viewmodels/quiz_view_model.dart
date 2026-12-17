import '../models/session_model.dart';
import '../models/user_model.dart';
import '../utils/attendance_rules.dart';
import 'attempt_view_model.dart';

class QuizViewModel extends AttemptViewModel {
  QuizViewModel(super.sessions, super.attendance, super.locations);

  Future<void> submitQuiz(
    SessionModel session,
    UserModel student,
    List<int?> answers,
  ) async {
    if (!allAnswered(answers)) {
      errorMessage = 'Answer all 5 questions.';
      notifyListeners();
      return;
    }
    final score = calculateQuizScore(session.questions, answers);
    await runAttempt(session, student, quizScore: score);
  }
}
