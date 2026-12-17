import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/enrollment_model.dart';
import '../../models/record_model.dart';
import '../../models/session_model.dart';
import '../../utils/app_colors.dart';
import '../../viewmodels/class_view_model.dart';
import '../../viewmodels/session_view_model.dart';
import '../../utils/date_format.dart';
import '../../widgets/screen_header.dart';
import '../../widgets/status_chip.dart';

class SessionResultsScreen extends StatefulWidget {
  final SessionModel session;

  const SessionResultsScreen({super.key, required this.session});

  @override
  State<SessionResultsScreen> createState() => _SessionResultsScreenState();
}

class _SessionResultsScreenState extends State<SessionResultsScreen> {
  late final Stream<List<RecordModel>> recordsStream;
  late final Stream<List<EnrollmentModel>> enrollmentsStream;
  String filter = 'all';

  SessionModel get session => widget.session;

  @override
  void initState() {
    super.initState();
    recordsStream = context.read<SessionViewModel>().sessionRecords(session.id);
    enrollmentsStream = context.read<ClassViewModel>().classEnrollments(session.classID);
  }

  @override
  Widget build(BuildContext context) {
    final modeName = session.isQuiz ? 'Quiz' : 'Punch-in';
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Column(
            children: [
              ScreenHeader(
                title: 'Session results',
                subtitle: '${session.className} - $modeName - Closed',
              ),
              const SizedBox(height: 16),
              Expanded(
                child: StreamBuilder<List<RecordModel>>(
                  stream: recordsStream,
                  builder: (context, recordsSnapshot) => StreamBuilder<List<EnrollmentModel>>(
                    stream: enrollmentsStream,
                    builder: (context, enrollmentsSnapshot) {
                      if (recordsSnapshot.hasError || enrollmentsSnapshot.hasError) {
                        return const Center(child: Text('Could not load the results.'));
                      }
                      if (!recordsSnapshot.hasData || !enrollmentsSnapshot.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      return _buildContent(recordsSnapshot.data!, enrollmentsSnapshot.data!);
                    },
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Back to class'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContent(List<RecordModel> records, List<EnrollmentModel> students) {
    final viewModel = context.read<SessionViewModel>();
    final rows = viewModel.buildRows(session, records, students);
    final shown = viewModel.filterRows(rows, filter);
    final present = rows.where((r) => r.status == 'present').length;
    final rejected = rows.where((r) => r.status == 'rejected').length;
    final absent = rows.where((r) => r.status == 'absent').length;
    final start = session.startTime.toDate();
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.card,
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${formatDate(start)} - ${formatTime(start)}',
                  style: const TextStyle(fontSize: 13, color: AppColors.muted),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _SummaryNumber(value: '$present', label: 'Present', color: AppColors.presentText),
                    _SummaryNumber(value: '$rejected', label: 'Rejected', color: AppColors.rejectedText),
                    _SummaryNumber(value: '$absent', label: 'Absent', color: AppColors.textSoft),
                    if (session.isQuiz)
                      _SummaryNumber(
                        value: viewModel.averageScore(records),
                        label: 'Avg. score',
                        color: AppColors.blueText,
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildFilterChip('All', 'all'),
              _buildFilterChip('Present', 'present'),
              _buildFilterChip('Rejected', 'rejected'),
              _buildFilterChip('Absent', 'absent'),
            ],
          ),
          const SizedBox(height: 16),
          if (shown.isNotEmpty)
            Container(
              decoration: BoxDecoration(
                color: AppColors.card,
                border: Border.all(color: AppColors.border),
                borderRadius: BorderRadius.circular(16),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (int i = 0; i < shown.length; i++)
                    _buildRow(shown[i], isLast: i == shown.length - 1),
                ],
              ),
            ),
          const SizedBox(height: 16),
          Center(
            child: Text(
              'Showing ${shown.length} of ${rows.length} students',
              style: const TextStyle(fontSize: 13, color: AppColors.muted),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String value) {
    final selected = filter == value;
    return Material(
      color: selected ? AppColors.primary : AppColors.card,
      shape: StadiumBorder(
        side: BorderSide(color: selected ? AppColors.primary : AppColors.softBorder),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: () => setState(() => filter = value),
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : AppColors.textSoft,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRow(ResultRow row, {required bool isLast}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
                  row.name,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
                Text(row.meta, style: const TextStyle(fontSize: 13, color: AppColors.muted)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (row.score.isNotEmpty)
                Text(
                  row.score,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: row.status == 'absent' ? AppColors.muted : AppColors.text,
                  ),
                ),
              if (row.score.isNotEmpty) const SizedBox(height: 4),
              StatusChip(status: row.status),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryNumber extends StatelessWidget {
  final String value;
  final String label;
  final Color color;

  const _SummaryNumber({required this.value, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: color),
          ),
          Text(label, style: const TextStyle(fontSize: 13, color: AppColors.muted)),
        ],
      ),
    );
  }
}
