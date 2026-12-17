import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/user_provider.dart';
import '../../utils/app_colors.dart';
import '../../utils/validators.dart';
import '../../viewmodels/auth_view_model.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/loading_button.dart';
import '../../widgets/segment_toggle.dart';
import '../../widgets/show_message.dart';
import '../../widgets/screen_header.dart';
import '../student/student_home_screen.dart';
import '../teacher/teacher_home_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final formKey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final studentIdController = TextEditingController();
  final passwordController = TextEditingController();
  final rePasswordController = TextEditingController();
  int roleIndex = 1;

  String get role => roleIndex == 0 ? 'teacher' : 'student';

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    studentIdController.dispose();
    passwordController.dispose();
    rePasswordController.dispose();
    super.dispose();
  }

  Future<void> onRegisterPressed() async {
    if (!formKey.currentState!.validate()) return;
    final viewModel = context.read<AuthViewModel>();
    final userProvider = context.read<UserProvider>();
    final user = await viewModel.register(
      name: nameController.text.trim(),
      email: emailController.text.trim(),
      password: passwordController.text,
      role: role,
      studentID: studentIdController.text.trim(),
    );
    if (!mounted) return;
    if (user == null) {
      showMessage(context, viewModel.errorMessage ?? 'Something went wrong. Try again.');
      return;
    }
    userProvider.setUser(user);
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => user.role == 'teacher'
            ? const TeacherHomeScreen()
            : const StudentHomeScreen(),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final loading = context.watch<AuthViewModel>().isLoading;
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Form(
            key: formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const ScreenHeader(title: 'Create account'),
                const SizedBox(height: 24),
                SegmentToggle(
                  labels: const ['Teacher', 'Student'],
                  selectedIndex: roleIndex,
                  onChanged: (index) => setState(() => roleIndex = index),
                ),
                const SizedBox(height: 20),
                CustomTextField(
                  label: 'Full name',
                  controller: nameController,
                  capitalization: TextCapitalization.words,
                  validator: Validators.name,
                ),
                const SizedBox(height: 18),
                CustomTextField(
                  label: 'University email',
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  validator: Validators.email,
                ),
                if (role == 'student') ...[
                  const SizedBox(height: 18),
                  CustomTextField(
                    label: 'Student ID',
                    controller: studentIdController,
                    keyboardType: TextInputType.number,
                    validator: Validators.studentId,
                  ),
                ],
                const SizedBox(height: 18),
                CustomTextField(
                  label: 'Password',
                  controller: passwordController,
                  isPassword: true,
                  validator: Validators.password,
                ),
                const SizedBox(height: 18),
                CustomTextField(
                  label: 'Re-enter password',
                  controller: rePasswordController,
                  isPassword: true,
                  validator: (value) =>
                      Validators.rePassword(value, passwordController.text),
                ),
                const SizedBox(height: 28),
                LoadingButton(
                  label: 'Create account',
                  loading: loading,
                  onPressed: onRegisterPressed,
                ),
                const SizedBox(height: 16),
                Center(
                  child: GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        'Already have an account? Log in',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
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
