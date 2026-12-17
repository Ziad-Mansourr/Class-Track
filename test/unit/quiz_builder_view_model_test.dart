import 'package:class_track/repositories/quiz_ai_repository.dart';
import 'package:class_track/utils/app_exception.dart';
import 'package:class_track/viewmodels/quiz_builder_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes/fake_repositories.dart';

void main() {
  late FakeQuizAiRepository ai;
  late QuizBuilderViewModel viewModel;

  setUp(() {
    ai = FakeQuizAiRepository();
    viewModel = QuizBuilderViewModel(ai);
  });

  test('generateDraft fills 5 questions and sets the latency', () async {
    final ok = await viewModel.generateDraft('Intro to Flutter');
    expect(ok, isTrue);
    expect(viewModel.draft.length, 5);
    expect(viewModel.lastLatencyMs, isNotNull);
    expect(viewModel.errorMessage, isNull);
    expect(viewModel.isGenerating, isFalse);
  });

  test('generateDraft sets a message when the AI fails', () async {
    ai.failure = AppException('No internet or AI error. You can write the questions yourself.');
    final ok = await viewModel.generateDraft('Intro to Flutter');
    expect(ok, isFalse);
    expect(viewModel.errorMessage, 'No internet or AI error. You can write the questions yourself.');
    expect(viewModel.lastLatencyMs, isNull);
    expect(viewModel.draft, isEmpty);
  });

  test('generateDraft asks for a title and does not call the AI when it is empty', () async {
    final ok = await viewModel.generateDraft('   ');
    expect(ok, isFalse);
    expect(viewModel.errorMessage, 'Enter the lecture title first.');
    expect(ai.calls, 0);
  });

  test('isQuestionComplete is true when text, 4 options and the answer are set', () {
    expect(viewModel.isQuestionComplete('Q?', ['a', 'b', 'c', 'd'], 2), isTrue);
  });

  test('isQuestionComplete is false when an option is empty', () {
    expect(viewModel.isQuestionComplete('Q?', ['a', 'b', ' ', 'd'], 2), isFalse);
  });

  test('isQuestionComplete is false when no correct option is chosen', () {
    expect(viewModel.isQuestionComplete('Q?', ['a', 'b', 'c', 'd'], -1), isFalse);
  });

  group('parseQuestions', () {
    String validJson() {
      final items = List.generate(
        5,
        (i) => '{"question":"Q$i","options":["a","b","c","d"],"correctIndex":${i % 4}}',
      ).join(',');
      return '{"questions":[$items]}';
    }

    test('parses exactly 5 valid questions', () {
      final questions = parseQuestions(validJson());
      expect(questions.length, 5);
      expect(questions[1].correctIndex, 1);
    });

    test('rejects an answer that is not JSON', () {
      expect(() => parseQuestions('not json'), throwsA(isA<AppException>()));
    });

    test('rejects fewer than 5 questions', () {
      const json = '{"questions":[{"question":"Q","options":["a","b","c","d"],"correctIndex":0}]}';
      expect(() => parseQuestions(json), throwsA(isA<AppException>()));
    });

    test('rejects a correct index outside 0 to 3', () {
      final json = validJson().replaceFirst('"correctIndex":0', '"correctIndex":7');
      expect(() => parseQuestions(json), throwsA(isA<AppException>()));
    });

    test('rejects a question with 3 options', () {
      final json = validJson().replaceFirst('["a","b","c","d"]', '["a","b","c"]');
      expect(() => parseQuestions(json), throwsA(isA<AppException>()));
    });
  });
}
