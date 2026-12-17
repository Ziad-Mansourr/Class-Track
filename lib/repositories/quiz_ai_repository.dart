import 'dart:async';
import 'dart:convert';

import 'package:firebase_ai/firebase_ai.dart';

import '../models/question_model.dart';
import '../utils/app_exception.dart';

const String quizAiModel = 'gemini-3.5-flash-lite';

abstract class QuizAiRepository {
  Future<List<QuestionModel>> generateQuestions(String lectureTitle);
}

List<QuestionModel> parseQuestions(String jsonText) {
  final invalid = AppException('The AI answer was not valid. Try again.');
  final Object? decoded;
  try {
    decoded = jsonDecode(jsonText);
  } on FormatException {
    throw invalid;
  }
  if (decoded is! Map || decoded['questions'] is! List) throw invalid;
  final items = decoded['questions'] as List;
  if (items.length != 5) throw invalid;

  final questions = <QuestionModel>[];
  for (final item in items) {
    if (item is! Map) throw invalid;
    final text = item['question'];
    final options = item['options'];
    final correct = item['correctIndex'];
    if (text is! String || text.trim().isEmpty) throw invalid;
    if (options is! List || options.length != 4) throw invalid;
    if (options.any((o) => o is! String || o.trim().isEmpty)) throw invalid;
    if (correct is! int || correct < 0 || correct > 3) throw invalid;
    questions.add(QuestionModel(
      question: text.trim(),
      options: options.map((o) => (o as String).trim()).toList(),
      correctIndex: correct,
    ));
  }
  return questions;
}

class FirebaseAiQuizRepository implements QuizAiRepository {
  final GenerativeModel _model;

  FirebaseAiQuizRepository({GenerativeModel? model})
      : _model = model ?? _buildModel();

  static GenerativeModel _buildModel() {
    return FirebaseAI.googleAI().generativeModel(
      model: quizAiModel,
      generationConfig: GenerationConfig(
        responseMimeType: 'application/json',
        responseSchema: Schema.object(
          properties: {
            'questions': Schema.array(
              items: Schema.object(
                properties: {
                  'question': Schema.string(),
                  'options': Schema.array(
                    items: Schema.string(),
                    minItems: 4,
                    maxItems: 4,
                  ),
                  'correctIndex': Schema.integer(minimum: 0, maximum: 3),
                },
              ),
              minItems: 5,
              maxItems: 5,
            ),
          },
        ),
      ),
    );
  }

  @override
  Future<List<QuestionModel>> generateQuestions(String lectureTitle) async {
    final prompt = 'Write exactly 5 multiple-choice questions for university '
        'students about this lecture title: "$lectureTitle". Each question '
        'has exactly 4 short options and one correct option. Give the index '
        'of the correct option (0 to 3) in correctIndex.';
    final String? text;
    try {
      final response = await _model
          .generateContent([Content.text(prompt)])
          .timeout(const Duration(seconds: 20));
      text = response.text;
    } on TimeoutException {
      throw AppException('The AI took too long. You can write the questions yourself.');
    } catch (e) {
      throw AppException('No internet or AI error. You can write the questions yourself.');
    }
    if (text == null) throw AppException('The AI answer was not valid. Try again.');
    return parseQuestions(text);
  }
}
