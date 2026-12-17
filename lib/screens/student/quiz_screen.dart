import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/session_model.dart';
import '../../providers/user_provider.dart';
import '../../utils/app_colors.dart';
import '../../utils/date_format.dart';
import '../../viewmodels/quiz_view_model.dart';
import '../../widgets/countdown_card.dart';
import '../../widgets/loading_button.dart';
import '../../widgets/show_message.dart';
import 'attempt_result_screen.dart';

class QuizScreen extends StatefulWidget {
  final SessionModel session;

  const QuizScreen({super.key, required this.session});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  final answers = List<int?>.filled(5, null);
  int current = 0;

  SessionModel get session => widget.session;

  void onTimeUp() {
    final busy = context.read<QuizViewModel>().isLoading;
    final onTop = ModalRoute.of(context)?.isCurrent ?? true;
    if (busy || !onTop) return;
    Navigator.pop(context);
    showMessage(context, 'Time is up.');
  }

  Future<void> onSubmitPressed() async {
    final student = context.read<UserProvider>().model;
    final viewModel = context.read<QuizViewModel>();
    await viewModel.submitQuiz(session, student, answers);
    if (!mounted) return;
    final record = viewModel.result;
    if (record == null) {
      showMessage(context, viewModel.errorMessage ?? 'Something went wrong. Try again.');
      return;
    }
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AttemptResultScreen(session: session, record: record),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<QuizViewModel>().isLoading;
    final question = session.questions[current];
    const letters = ['A', 'B', 'C', 'D'];
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildTitleRow(),
                      const SizedBox(height: 16),
                      CountdownCard(
                        title: 'Time left',
                        expiryTime: session.expiryTime.toDate(),
                        onFinished: onTimeUp,
                        footer: 'Closes at ${formatTime(session.expiryTime.toDate())}',
                      ),
                      const SizedBox(height: 20),
                      _buildProgress(),
                      const SizedBox(height: 20),
                      Text(
                        question.question,
                        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 20),
                      RadioGroup<int>(
                        groupValue: answers[current],
                        onChanged: (value) => setState(() => answers[current] = value),
                        child: Column(
                          children: [
                            for (int i = 0; i < question.options.length; i++)
                              _buildOption(letters[i], question.options[i], i),
                          ],
                        ),
                      ),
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
                    child: current == 4
                        ? LoadingButton(label: 'Submit', loading: busy, onPressed: onSubmitPressed)
                        : ElevatedButton(
                            onPressed: () => setState(() => current++),
                            child: const Text('Next'),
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

  Widget _buildTitleRow() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Attendance quiz',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
        ),
        Text(
          session.className,
          style: const TextStyle(fontSize: 14, color: AppColors.muted),
        ),
      ],
    );
  }

  Widget _buildProgress() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Question ${current + 1} of 5',
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppColors.textSoft,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            for (int i = 0; i < 5; i++)
              Expanded(
                child: Container(
                  height: 6,
                  margin: EdgeInsets.only(left: i == 0 ? 0 : 6),
                  decoration: BoxDecoration(
                    color: i <= current ? AppColors.primary : AppColors.track,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildOption(String letter, String text, int index) {
    final selected = answers[current] == index;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: selected ? AppColors.paleBlue : AppColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: selected ? AppColors.primary : AppColors.inputBorder,
            width: selected ? 2 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => setState(() => answers[current] = index),
          child: Container(
            constraints: const BoxConstraints(minHeight: 60),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Radio<int>(value: index),
                const SizedBox(width: 6),
                Text(
                  letter,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.blueText,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    text,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
