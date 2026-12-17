import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/enrollment_model.dart';
import '../../models/record_model.dart';
import '../../models/session_model.dart';
import '../../utils/app_colors.dart';
import '../../viewmodels/class_view_model.dart';
import '../../viewmodels/session_view_model.dart';
import '../../utils/date_format.dart';
import '../../widgets/countdown_card.dart';
import '../../widgets/show_message.dart';
import '../../widgets/status_chip.dart';
import 'session_results_screen.dart';

class LiveSessionScreen extends StatefulWidget {
  final SessionModel session;

  const LiveSessionScreen({super.key, required this.session});

  @override
  State<LiveSessionScreen> createState() => _LiveSessionScreenState();
}

class _LiveSessionScreenState extends State<LiveSessionScreen> {
  late final Stream<List<RecordModel>> recordsStream;
  late final Stream<List<EnrollmentModel>> enrollmentsStream;
  bool finishing = false;

  SessionModel get session => widget.session;

  @override
  void initState() {
    super.initState();
    recordsStream = context.read<SessionViewModel>().sessionRecords(session.id);
    enrollmentsStream = context.read<ClassViewModel>().classEnrollments(session.classID);
  }

  Future<void> finishSession() async {
    if (finishing) return;
    finishing = true;
    final viewModel = context.read<SessionViewModel>();
    final closed = await viewModel.closeSession(session.id);
    if (!mounted) return;
    if (!closed) showMessage(context, viewModel.errorMessage ?? 'Something went wrong. Try again.');
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => SessionResultsScreen(session: session)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final modeName = session.isQuiz ? 'Quiz' : 'Punch-in';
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
                      _buildTitleRow(modeName),
                      const SizedBox(height: 16),
                      CountdownCard(
                        title: 'Time left',
                        rightText: 'Radius ${session.radius} m',
                        expiryTime: session.expiryTime.toDate(),
                        onFinished: finishSession,
                        footer: 'Closes at ${formatTime(session.expiryTime.toDate())}',
                      ),
                      const SizedBox(height: 16),
                      StreamBuilder<List<RecordModel>>(
                        stream: recordsStream,
                        builder: (context, recordsSnapshot) => StreamBuilder<List<EnrollmentModel>>(
                          stream: enrollmentsStream,
                          builder: (context, enrollmentsSnapshot) => _buildAttempts(
                            recordsSnapshot.data ?? [],
                            enrollmentsSnapshot.data?.length ?? 0,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: finishing ? null : finishSession,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.rejectedText,
                  side: const BorderSide(color: AppColors.rejectedText, width: 1.5),
                ),
                child: const Text('End session now'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTitleRow(String modeName) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Live session',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
              ),
              Text(
                '${session.className} - $modeName',
                style: const TextStyle(fontSize: 14, color: AppColors.muted),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.presentBg,
            borderRadius: BorderRadius.circular(999),
          ),
          child: const Row(
            children: [
              CircleAvatar(radius: 4, backgroundColor: AppColors.presentText),
              SizedBox(width: 6),
              Text(
                'Active',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.presentText,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAttempts(List<RecordModel> records, int enrolledCount) {
    final viewModel = context.read<SessionViewModel>();
    final presentCount = viewModel.presentCount(records);
    final rejectedCount = viewModel.rejectedCount(records);
    final waitingCount = viewModel.waitingCount(enrolledCount, records);
    final latest = records.reversed.take(10).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _Counter(count: presentCount, label: 'Present', color: AppColors.presentText),
            const SizedBox(width: 10),
            _Counter(count: rejectedCount, label: 'Rejected', color: AppColors.rejectedText),
            const SizedBox(width: 10),
            _Counter(count: waitingCount, label: 'Waiting', color: AppColors.textSoft),
          ],
        ),
        const SizedBox(height: 20),
        const Text(
          'Latest attempts',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 10),
        if (latest.isEmpty)
          const Text('No attempts yet.', style: TextStyle(color: AppColors.muted))
        else
          Container(
            decoration: BoxDecoration(
              color: AppColors.card,
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(16),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (int i = 0; i < latest.length; i++)
                  _buildAttemptRow(latest[i], isLast: i == latest.length - 1),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildAttemptRow(RecordModel record, {required bool isLast}) {
    final time = record.timestamp == null ? '--' : formatTime(record.timestamp!.toDate());
    final scoreText = session.isQuiz ? ' - ${record.quizScore ?? 0}/5' : '';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      decoration: BoxDecoration(
        border: isLast ? null : const Border(bottom: BorderSide(color: AppColors.divider)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  record.studentName,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
                Text(
                  '$time - ${record.distance.round()} m$scoreText',
                  style: const TextStyle(fontSize: 13, color: AppColors.muted),
                ),
              ],
            ),
          ),
          StatusChip(status: record.status),
        ],
      ),
    );
  }
}

class _Counter extends StatelessWidget {
  final int count;
  final String label;
  final Color color;

  const _Counter({required this.count, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.card,
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$count',
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: color),
            ),
            Text(label, style: const TextStyle(fontSize: 13, color: AppColors.muted)),
          ],
        ),
      ),
    );
  }
}
