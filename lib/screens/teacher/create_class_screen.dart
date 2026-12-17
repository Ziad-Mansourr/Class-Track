import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/user_provider.dart';
import '../../utils/validators.dart';
import '../../viewmodels/class_view_model.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/loading_button.dart';
import '../../widgets/screen_header.dart';
import '../../widgets/show_message.dart';

class CreateClassScreen extends StatefulWidget {
  const CreateClassScreen({super.key});

  @override
  State<CreateClassScreen> createState() => _CreateClassScreenState();
}

class _CreateClassScreenState extends State<CreateClassScreen> {
  final formKey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  final semesterController = TextEditingController();

  @override
  void dispose() {
    nameController.dispose();
    semesterController.dispose();
    super.dispose();
  }

  Future<void> onCreatePressed() async {
    if (!formKey.currentState!.validate()) return;
    final teacher = context.read<UserProvider>().model;
    final viewModel = context.read<ClassViewModel>();
    final created = await viewModel.createClass(
      name: nameController.text.trim(),
      semester: semesterController.text.trim(),
      teacher: teacher,
    );
    if (!mounted) return;
    if (created) {
      Navigator.pop(context);
    } else {
      showMessage(context, viewModel.errorMessage ?? 'Something went wrong. Try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final loading = context.watch<ClassViewModel>().isLoading;
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Form(
            key: formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const ScreenHeader(
                  title: 'Create class',
                  subtitle: 'A join code is created for you',
                ),
                const SizedBox(height: 24),
                CustomTextField(
                  label: 'Class name',
                  controller: nameController,
                  hint: 'Mobile Programming',
                  capitalization: TextCapitalization.words,
                  validator: (value) =>
                      Validators.required(value, 'Class name is required'),
                ),
                const SizedBox(height: 18),
                CustomTextField(
                  label: 'Semester',
                  controller: semesterController,
                  hint: 'Fall 2026',
                  capitalization: TextCapitalization.words,
                  validator: (value) =>
                      Validators.required(value, 'Semester is required'),
                ),
                const SizedBox(height: 28),
                LoadingButton(
                  label: 'Create class',
                  loading: loading,
                  onPressed: onCreatePressed,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
