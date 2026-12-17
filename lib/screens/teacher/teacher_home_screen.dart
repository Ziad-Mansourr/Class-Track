import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/class_model.dart';
import '../../providers/user_provider.dart';
import '../../utils/app_colors.dart';
import '../../viewmodels/class_view_model.dart';
import '../../widgets/logout_button.dart';
import 'class_details_screen.dart';
import 'create_class_screen.dart';

class TeacherHomeScreen extends StatefulWidget {
  const TeacherHomeScreen({super.key});

  @override
  State<TeacherHomeScreen> createState() => _TeacherHomeScreenState();
}

class _TeacherHomeScreenState extends State<TeacherHomeScreen> {
  late final Stream<List<ClassModel>> classesStream;

  @override
  void initState() {
    super.initState();
    final uid = context.read<UserProvider>().uid;
    classesStream = context.read<ClassViewModel>().teacherClasses(uid);
  }

  void onCreateClassPressed() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CreateClassScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserProvider>();
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
          child: Column(
            children: [
              Expanded(
                child: StreamBuilder<List<ClassModel>>(
                  stream: classesStream,
                  builder: (context, snapshot) {
                    final classes = snapshot.data ?? [];
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _Header(name: user.name, classCount: classes.length),
                        const SizedBox(height: 24),
                        Expanded(child: _buildList(snapshot, classes)),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: onCreateClassPressed,
                icon: const Icon(Icons.add),
                label: const Text('Create class'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildList(
    AsyncSnapshot<List<ClassModel>> snapshot,
    List<ClassModel> classes,
  ) {
    if (snapshot.hasError) {
      return const Center(child: Text('Could not load your classes.'));
    }
    if (!snapshot.hasData) {
      return const Center(child: CircularProgressIndicator());
    }
    if (classes.isEmpty) {
      return const Center(
        child: Text(
          'No classes yet. Tap Create class to add your first one.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.muted),
        ),
      );
    }
    return ListView.separated(
      itemCount: classes.length,
      separatorBuilder: (_, _) => const SizedBox(height: 14),
      itemBuilder: (context, index) {
        return _ClassCard(key: ValueKey(classes[index].id), classModel: classes[index]);
      },
    );
  }
}

class _Header extends StatelessWidget {
  final String name;
  final int classCount;

  const _Header({required this.name, required this.classCount});

  @override
  Widget build(BuildContext context) {
    final word = classCount == 1 ? 'class' : 'classes';
    return Row(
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
                '$name - $classCount $word',
                style: const TextStyle(fontSize: 15, color: AppColors.muted),
              ),
            ],
          ),
        ),
        const LogoutButton(),
      ],
    );
  }
}

class _ClassCard extends StatefulWidget {
  final ClassModel classModel;

  const _ClassCard({super.key, required this.classModel});

  @override
  State<_ClassCard> createState() => _ClassCardState();
}

class _ClassCardState extends State<_ClassCard> {
  int studentCount = 0;

  @override
  void initState() {
    super.initState();
    loadStudentCount();
  }

  Future<void> loadStudentCount() async {
    final count = await context.read<ClassViewModel>().countStudents(widget.classModel.id);
    if (mounted) setState(() => studentCount = count);
  }

  Future<void> onCardPressed() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ClassDetailsScreen(classModel: widget.classModel),
      ),
    );
    if (mounted) loadStudentCount();
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.classModel;
    final word = studentCount == 1 ? 'student' : 'students';
    return Material(
      color: AppColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onCardPressed,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.name,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 2),
              Text(
                item.semester,
                style: const TextStyle(fontSize: 14, color: AppColors.muted),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.group_outlined, size: 18, color: AppColors.muted),
                      const SizedBox(width: 8),
                      Text(
                        '$studentCount $word',
                        style: const TextStyle(fontSize: 14, color: AppColors.textSoft),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.lightBlue,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      item.joinCode,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.6,
                        color: AppColors.blueText,
                      ),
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
}
