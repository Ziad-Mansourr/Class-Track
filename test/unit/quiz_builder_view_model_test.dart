import 'package:class_track/repositories/quiz_ai_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parseQuestions parses exactly 5 valid questions', () {
    final items = List.generate(
      5,
      (i) => '{"question":"Q$i","options":["a","b","c","d"],"correctIndex":${i % 4}}',
    ).join(',');
    final questions = parseQuestions('{"questions":[$items]}');
    expect(questions.length, 5);
    expect(questions[1].correctIndex, 1);
  });
}
