import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/class_model.dart';
import '../../models/question_model.dart';
import '../../utils/app_colors.dart';
import '../../viewmodels/quiz_builder_view_model.dart';
import '../../viewmodels/session_view_model.dart';
import '../../widgets/loading_button.dart';
import '../../widgets/screen_header.dart';
import '../../widgets/show_message.dart';

class QuizBuilderScreen extends StatefulWidget {
  final ClassModel classModel;
  final double latitude;
  final double longitude;
  final int radius;

  const QuizBuilderScreen({
    super.key,
    required this.classModel,
    required this.latitude,
    required this.longitude,
    required this.radius,
  });

  @override
  State<QuizBuilderScreen> createState() => _QuizBuilderScreenState();
}

class _QuizBuilderScreenState extends State<QuizBuilderScreen> {
  final questionControllers = List.generate(5, (_) => TextEditingController());
  final optionControllers = List.generate(
    5,
    (_) => List.generate(4, (_) => TextEditingController()),
  );
  final titleController = TextEditingController();
  final correctIndexes = List<int>.filled(5, -1);
  int current = 0;

  @override
  void dispose() {
    titleController.dispose();
    for (final controller in questionControllers) {
      controller.dispose();
    }
    for (final options in optionControllers) {
      for (final controller in options) {
        controller.dispose();
      }
    }
    super.dispose();
  }

  bool isComplete(int index) {
    return context.read<QuizBuilderViewModel>().isQuestionComplete(
          questionControllers[index].text,
          optionControllers[index].map((c) => c.text).toList(),
          correctIndexes[index],
        );
  }

  bool get allComplete => List.generate(5, isComplete).every((done) => done);

  int get firstIncomplete {
    for (int i = 0; i < 5; i++) {
      if (!isComplete(i)) return i;
    }
    return 4;
  }

  List<QuestionModel> buildQuestions() {
    return List.generate(5, (i) {
      return QuestionModel(
        question: questionControllers[i].text.trim(),
        options: optionControllers[i].map((c) => c.text.trim()).toList(),
        correctIndex: correctIndexes[i],
      );
    });
  }

  Future<void> onGeneratePressed() async {
    final viewModel = context.read<QuizBuilderViewModel>();
    final generated = await viewModel.generateDraft(titleController.text);
    if (!mounted) return;
    if (!generated) {
      showMessage(context, viewModel.errorMessage ?? 'Something went wrong. Try again.');
      return;
    }
    setState(() {
      for (int i = 0; i < 5; i++) {
        final question = viewModel.draft[i];
        questionControllers[i].text = question.question;
        for (int j = 0; j < 4; j++) {
          optionControllers[i][j].text = question.options[j];
        }
        correctIndexes[i] = question.correctIndex;
      }
    });
  }

  Future<void> onStartQuizPressed() async {
    final viewModel = context.read<SessionViewModel>();
    final session = await viewModel.startSession(
      classModel: widget.classModel,
      mode: 'quiz',
      latitude: widget.latitude,
      longitude: widget.longitude,
      radius: widget.radius,
      questions: buildQuestions(),
    );
    if (!mounted) return;
    if (session == null) {
      showMessage(context, viewModel.errorMessage ?? 'Something went wrong. Try again.');
      return;
    }
    Navigator.pop(context, session);
  }

  @override
  Widget build(BuildContext context) {
    final isLast = current == 4;
    final starting = context.watch<SessionViewModel>().isLoading;
    final builder = context.watch<QuizBuilderViewModel>();
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Column(
            children: [
              ScreenHeader(title: 'Quiz questions', subtitle: 'Question ${current + 1} of 5'),
              const SizedBox(height: 20),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSteps(),
                      const SizedBox(height: 20),
                      if (current == 0) ...[
                        _buildAiCard(builder),
                        const SizedBox(height: 20),
                      ],
                      _buildQuestionField(),
                      const SizedBox(height: 20),
                      _buildOptions(),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    flex: 10,
                    child: OutlinedButton(
                      onPressed: current == 0 ? null : () => setState(() => current--),
                      child: const Text('Previous'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 14,
                    child: isLast
                        ? LoadingButton(
                            label: 'Start quiz session',
                            loading: starting,
                            onPressed: allComplete ? onStartQuizPressed : null,
                          )
                        : ElevatedButton(
                            onPressed: isComplete(current) ? () => setState(() => current++) : null,
                            child: const Text('Next question'),
                          ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAiCard(QuizBuilderViewModel builder) {
    final latency = builder.lastLatencyMs;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Lecture title', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          TextField(
            controller: titleController,
            textCapitalization: TextCapitalization.sentences,
            style: const TextStyle(fontSize: 16),
            decoration: const InputDecoration(hintText: 'For example Introduction to Flutter'),
          ),
          const SizedBox(height: 12),
          LoadingButton(
            label: 'Generate 5 draft questions (AI)',
            icon: Icons.auto_awesome,
            loading: builder.isGenerating,
            onPressed: onGeneratePressed,
          ),
          const SizedBox(height: 10),
          const Text(
            'AI draft - read and edit every question before you start.',
            style: TextStyle(fontSize: 13, color: AppColors.muted),
          ),
          if (latency != null) ...[
            const SizedBox(height: 4),
            Text(
              'Generated in ${(latency / 1000).toStringAsFixed(1)} s',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.blueText),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSteps() {
    final reachable = firstIncomplete;
    return Row(
      children: [
        for (int i = 0; i < 5; i++) ...[
          _buildStep(i, enabled: i <= reachable),
          if (i < 4) const SizedBox(width: 8),
        ],
      ],
    );
  }

  Widget _buildStep(int index, {required bool enabled}) {
    final isCurrent = index == current;
    final done = !isCurrent && isComplete(index);
    Color background = AppColors.neutralChip;
    Color borderColor = AppColors.softBorder;
    if (done) {
      background = AppColors.primary;
      borderColor = AppColors.primary;
    } else if (isCurrent) {
      background = AppColors.card;
      borderColor = AppColors.primary;
    }
    return GestureDetector(
      onTap: enabled ? () => setState(() => current = index) : null,
      child: Container(
        width: 44,
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: background,
          shape: BoxShape.circle,
          border: Border.all(color: borderColor, width: isCurrent ? 2 : 1),
        ),
        child: done
            ? const Icon(Icons.check, size: 18, color: Colors.white)
            : Text(
                '${index + 1}',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w600,
                  color: isCurrent ? AppColors.blueText : AppColors.textSoft,
                ),
              ),
      ),
    );
  }

  Widget _buildQuestionField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Question', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        TextField(
          key: ValueKey('question$current'),
          controller: questionControllers[current],
          maxLines: 3,
          textCapitalization: TextCapitalization.sentences,
          onChanged: (_) => setState(() {}),
          style: const TextStyle(fontSize: 16),
        ),
      ],
    );
  }

  Widget _buildOptions() {
    const letters = ['A', 'B', 'C', 'D'];
    return RadioGroup<int>(
      groupValue: correctIndexes[current],
      onChanged: (value) => setState(() => correctIndexes[current] = value ?? -1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Options', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          for (int i = 0; i < 4; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Radio<int>(value: i),
                  const SizedBox(width: 4),
                  Expanded(
                    child: TextField(
                      key: ValueKey('option$current-$i'),
                      controller: optionControllers[current][i],
                      onChanged: (_) => setState(() {}),
                      style: const TextStyle(fontSize: 16),
                      decoration: InputDecoration(
                        hintText: 'Option ${letters[i]}',
                        prefixIcon: Padding(
                          padding: const EdgeInsets.only(left: 14, right: 10),
                          child: Center(
                            widthFactor: 1,
                            child: Text(
                              letters[i],
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.blueText,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const Text(
            'Select the circle next to the correct answer. Only one answer is correct.',
            style: TextStyle(fontSize: 13, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}
