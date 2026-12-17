import 'package:flutter/foundation.dart';

import '../models/question_model.dart';
import '../repositories/quiz_ai_repository.dart';
import '../utils/app_exception.dart';

class QuizBuilderViewModel extends ChangeNotifier {
  final QuizAiRepository _ai;

  QuizBuilderViewModel(this._ai);

  bool isGenerating = false;
  String? errorMessage;
  int? lastLatencyMs;
  List<QuestionModel> draft = [];
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  bool isQuestionComplete(String question, List<String> options, int correctIndex) {
    if (question.trim().isEmpty) return false;
    if (correctIndex < 0 || correctIndex > 3) return false;
    return options.every((option) => option.trim().isNotEmpty);
  }

  Future<bool> generateDraft(String lectureTitle) async {
    final title = lectureTitle.trim();
    if (title.isEmpty) {
      errorMessage = 'Enter the lecture title first.';
      notifyListeners();
      return false;
    }
    isGenerating = true;
    errorMessage = null;
    notifyListeners();
    final watch = Stopwatch()..start();
    try {
      draft = await _ai.generateQuestions(title);
      lastLatencyMs = watch.elapsedMilliseconds;
      return true;
    } catch (e) {
      lastLatencyMs = null;
      errorMessage = messageFromError(e);
      return false;
    } finally {
      isGenerating = false;
      notifyListeners();
    }
  }
}
