import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../models/class_model.dart';
import '../../models/enrollment_model.dart';
import '../../models/session_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/date_format.dart';
import '../../viewmodels/class_view_model.dart';
import '../../viewmodels/session_view_model.dart';
import '../../widgets/loading_button.dart';
import '../../widgets/screen_header.dart';
import '../../widgets/segment_toggle.dart';
import '../../widgets/show_message.dart';
import 'live_session_screen.dart';
import 'session_results_screen.dart';
import 'start_session_screen.dart';

class ClassDetailsScreen extends StatefulWidget {
  final ClassModel classModel;

  const ClassDetailsScreen({super.key, required this.classModel});

  @override
  State<ClassDetailsScreen> createState() => _ClassDetailsScreenState();
}

class _ClassDetailsScreenState extends State<ClassDetailsScreen> {
  late final Stream<List<EnrollmentModel>> studentsStream;
  late final Stream<List<SessionModel>> sessionsStream;
  int tabIndex = 0;

  ClassModel get classModel => widget.classModel;

  @override
  void initState() {
    super.initState();
    studentsStream = context.read<ClassViewModel>().classEnrollments(classModel.id);
    sessionsStream = context.read<SessionViewModel>().classSessions(classModel.id);
  }

  Future<void> onCopyPressed() async {
    await Clipboard.setData(ClipboardData(text: classModel.joinCode));
    if (mounted) showMessage(context, 'Join code copied');
  }

  void onStartPressed() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => StartSessionScreen(classModel: classModel)),
    );
  }

  void onSessionPressed(SessionModel session) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => session.isOpenAt(DateTime.now())
            ? LiveSessionScreen(session: session)
            : SessionResultsScreen(session: session),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ScreenHeader(title: classModel.name, subtitle: classModel.semester),
              const SizedBox(height: 20),
              _JoinCodeCard(code: classModel.joinCode, onCopy: onCopyPressed),
              const SizedBox(height: 20),
              LoadingButton(
                label: 'Start attendance',
                icon: Icons.location_on_outlined,
                height: 56,
                onPressed: onStartPressed,
              ),
              const SizedBox(height: 20),
              StreamBuilder<List<EnrollmentModel>>(
                stream: studentsStream,
                builder: (context, studentsSnapshot) => StreamBuilder<List<SessionModel>>(
                  stream: sessionsStream,
                  builder: (context, sessionsSnapshot) =>
                      _buildTabs(studentsSnapshot, sessionsSnapshot),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabs(
    AsyncSnapshot<List<EnrollmentModel>> studentsSnapshot,
    AsyncSnapshot<List<SessionModel>> sessionsSnapshot,
  ) {
    final students = studentsSnapshot.data ?? [];
    final sessions = sessionsSnapshot.data ?? [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentToggle(
          labels: ['Students (${students.length})', 'Sessions (${sessions.length})'],
          selectedIndex: tabIndex,
          onChanged: (index) => setState(() => tabIndex = index),
        ),
        const SizedBox(height: 20),
        if (tabIndex == 0)
          _buildStudents(studentsSnapshot, students)
        else
          _buildSessions(sessionsSnapshot, sessions),
      ],
    );
  }

  Widget _buildStudents(
    AsyncSnapshot<List<EnrollmentModel>> snapshot,
    List<EnrollmentModel> students,
  ) {
    if (snapshot.hasError) return const Text('Could not load the students.');
    if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
    if (students.isEmpty) {
      return const Text(
        'No students yet. Share the join code with your class.',
        style: TextStyle(color: AppColors.muted),
      );
    }
    return _ListCard(
      children: [
        for (int i = 0; i < students.length; i++)
          _StudentRow(student: students[i], isLast: i == students.length - 1),
      ],
    );
  }

  Widget _buildSessions(
    AsyncSnapshot<List<SessionModel>> snapshot,
    List<SessionModel> sessions,
  ) {
    if (snapshot.hasError) return const Text('Could not load the sessions.');
    if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
    if (sessions.isEmpty) {
      return const Text(
        'No sessions yet. Tap Start attendance to begin one.',
        style: TextStyle(color: AppColors.muted),
      );
    }
    return _ListCard(
      children: [
        for (int i = 0; i < sessions.length; i++)
          _SessionRow(
            session: sessions[i],
            isLast: i == sessions.length - 1,
            onTap: () => onSessionPressed(sessions[i]),
          ),
      ],
    );
  }
}

class _JoinCodeCard extends StatelessWidget {
  final String code;
  final VoidCallback onCopy;

  const _JoinCodeCard({required this.code, required this.onCopy});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Class join code',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.muted),
                ),
                const SizedBox(height: 4),
                Text(
                  code,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.5,
                    color: AppColors.blueText,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Students enter this code to join.',
                  style: TextStyle(fontSize: 13, color: AppColors.muted),
                ),
              ],
            ),
          ),
          Material(
            color: AppColors.lightBlue,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: onCopy,
              child: const SizedBox(
                width: 44,
                height: 44,
                child: Tooltip(
                  message: 'Copy join code',
                  child: Icon(Icons.copy, size: 20, color: AppColors.blueText),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ListCard extends StatelessWidget {
  final List<Widget> children;

  const _ListCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(16),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}

class _StudentRow extends StatelessWidget {
  final EnrollmentModel student;
  final bool isLast;

  const _StudentRow({required this.student, required this.isLast});

  String initials(String name) {
    final parts = name.trim().split(' ').where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        border: isLast ? null : const Border(bottom: BorderSide(color: AppColors.divider)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: AppColors.lightBlue,
            child: Text(
              initials(student.studentName),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.blueText,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                student.studentName,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
              Text(
                'ID ${student.studentNumber}',
                style: const TextStyle(fontSize: 13, color: AppColors.muted),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SessionRow extends StatelessWidget {
  final SessionModel session;
  final bool isLast;
  final VoidCallback onTap;

  const _SessionRow({required this.session, required this.isLast, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final start = session.startTime.toDate();
    final open = session.isOpenAt(DateTime.now());
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          border: isLast ? null : const Border(bottom: BorderSide(color: AppColors.divider)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${formatDate(start)} - ${formatTime(start)}',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                  Text(
                    session.isQuiz ? 'Quiz' : 'Punch-in',
                    style: const TextStyle(fontSize: 13, color: AppColors.muted),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: open ? AppColors.presentBg : AppColors.neutralChip,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                open ? 'Open' : 'Closed',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: open ? AppColors.presentText : AppColors.textSoft,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
