import '../models/question_model.dart';
import '../models/record_model.dart';
import '../models/session_model.dart';

bool isWithinRadius(double distance, double radius) {
  return distance <= radius;
}

bool isSessionOpen(SessionModel session, DateTime now) {
  return session.isOpenAt(now);
}

bool canAttempt(RecordModel? existing) {
  return existing == null || !existing.isPresent;
}

int calculateQuizScore(List<QuestionModel> questions, List<int?> answers) {
  int score = 0;
  for (int i = 0; i < questions.length; i++) {
    if (i < answers.length && answers[i] == questions[i].correctIndex) score++;
  }
  return score;
}

bool allAnswered(List<int?> answers) {
  return answers.length == 5 && !answers.contains(null);
}

String decideStatus(double distance, double radius) {
  return isWithinRadius(distance, radius) ? 'present' : 'rejected';
}
