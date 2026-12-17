import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/enrollment_model.dart';
import '../../models/session_model.dart';
import '../../providers/user_provider.dart';
import '../../utils/app_colors.dart';
import '../../utils/date_format.dart';
import '../../repositories/attendance_repository.dart';
import '../../repositories/location_repository.dart';
import '../../repositories/session_repository.dart';
import '../../viewmodels/class_view_model.dart';
import '../../viewmodels/punch_in_view_model.dart';
import '../../viewmodels/quiz_view_model.dart';
import '../../viewmodels/session_view_model.dart';
import '../../widgets/logout_button.dart';
import 'join_class_screen.dart';
import 'punch_in_screen.dart';
import 'quiz_screen.dart';

class StudentHomeScreen extends StatefulWidget {
  const StudentHomeScreen({super.key});

  @override
  State<StudentHomeScreen> createState() => _StudentHomeScreenState();
}

class _StudentHomeScreenState extends State<StudentHomeScreen> {
  late final Stream<List<EnrollmentModel>> enrollmentsStream;

  @override
  void initState() {
    super.initState();
    final uid = context.read<UserProvider>().uid;
    enrollmentsStream = context.read<ClassViewModel>().studentEnrollments(uid);
  }

  void onJoinPressed() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const JoinClassScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserProvider>();
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'My classes',
                          style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${user.name} - ID ${user.studentID}',
                          style: const TextStyle(fontSize: 15, color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                  const LogoutButton(),
                ],
              ),
              Expanded(
                child: StreamBuilder<List<EnrollmentModel>>(
                  stream: enrollmentsStream,
                  builder: (context, snapshot) => _buildBody(snapshot),
                ),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: onJoinPressed,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary, width: 1.5),
                ),
                icon: const Icon(Icons.add),
                label: const Text('Join a class with code'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(AsyncSnapshot<List<EnrollmentModel>> snapshot) {
    if (snapshot.hasError) {
      return const Center(child: Text('Could not load your classes.'));
    }
    if (!snapshot.hasData) {
      return const Center(child: CircularProgressIndicator());
    }
    final enrollments = snapshot.data!;
    final classIds = enrollments.map((e) => e.classID).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (classIds.isNotEmpty) _SessionBanners(classIds: classIds),
        const Text(
          'Enrolled classes',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: enrollments.isEmpty
              ? const Center(
                  child: Text(
                    'You have not joined any class yet.',
                    style: TextStyle(color: AppColors.muted),
                  ),
                )
              : ListView.separated(
                  itemCount: enrollments.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) =>
                      _EnrolledClassCard(item: enrollments[index]),
                ),
        ),
      ],
    );
  }
}

class _SessionBanners extends StatefulWidget {
  final List<String> classIds;

  const _SessionBanners({required this.classIds});

  @override
  State<_SessionBanners> createState() => _SessionBannersState();
}

class _SessionBannersState extends State<_SessionBanners> {
  late Stream<List<SessionModel>> sessionsStream;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    sessionsStream = context.read<SessionViewModel>().openSessions(widget.classIds);
    timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void didUpdateWidget(_SessionBanners oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(oldWidget.classIds, widget.classIds)) {
      sessionsStream = context.read<SessionViewModel>().openSessions(widget.classIds);
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  void onOpenPressed(SessionModel session) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => session.isQuiz
            ? ChangeNotifierProvider(
                create: (context) => QuizViewModel(
                  context.read<SessionRepository>(),
                  context.read<AttendanceRepository>(),
                  context.read<LocationRepository>(),
                ),
                child: QuizScreen(session: session),
              )
            : ChangeNotifierProvider(
                create: (context) => PunchInViewModel(
                  context.read<SessionRepository>(),
                  context.read<AttendanceRepository>(),
                  context.read<LocationRepository>(),
                ),
                child: PunchInScreen(session: session),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<SessionModel>>(
      stream: sessionsStream,
      builder: (context, snapshot) {
        final sessions = (snapshot.data ?? []).where((s) => s.isOpenAt(DateTime.now())).toList();
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: sessions.isEmpty
              ? const SizedBox.shrink(key: ValueKey('no-banner'))
              : Column(
                  key: const ValueKey('banners'),
                  children: [
                    for (final session in sessions)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 20),
                        child: _buildBanner(session),
                      ),
                  ],
                ),
        );
      },
    );
  }

  Widget _buildBanner(SessionModel session) {
    final remaining = session.expiryTime.toDate().difference(DateTime.now());
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              CircleAvatar(radius: 4, backgroundColor: Colors.white),
              SizedBox(width: 8),
              Text(
                'Attendance session active',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.paleBlue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            session.className,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.schedule, size: 20, color: Colors.white),
                  const SizedBox(width: 8),
                  Text(
                    'Valid for ${formatCountdown(remaining)}',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
              ElevatedButton(
                onPressed: () => onOpenPressed(session),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.blueText,
                  minimumSize: const Size(80, 44),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Open', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EnrolledClassCard extends StatelessWidget {
  final EnrollmentModel item;

  const _EnrolledClassCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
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
            item.className,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
          ),
          Text(
            '${item.teacherName} - ${item.semester}',
            style: const TextStyle(fontSize: 14, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}
