import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/user_provider.dart';
import '../../utils/app_colors.dart';
import '../../utils/validators.dart';
import '../../viewmodels/auth_view_model.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/loading_button.dart';
import '../../widgets/segment_toggle.dart';
import '../../widgets/show_message.dart';
import '../student/student_home_screen.dart';
import '../teacher/teacher_home_screen.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final formKey = GlobalKey<FormState>();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  int roleIndex = 1;

  String get role => roleIndex == 0 ? 'teacher' : 'student';

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> onLoginPressed() async {
    if (!formKey.currentState!.validate()) return;
    final viewModel = context.read<AuthViewModel>();
    final userProvider = context.read<UserProvider>();
    final user = await viewModel.login(
      emailController.text.trim(),
      passwordController.text,
      role,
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

  void onCreateAccountPressed() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const RegisterScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loading = context.watch<AuthViewModel>().isLoading;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
            child: Form(
              key: formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AppLogo(),
                  const SizedBox(height: 20),
                  const Text(
                    'Welcome back',
                    style: TextStyle(fontSize: 32, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Log in to take attendance or punch in to class.',
                    style: TextStyle(fontSize: 16, color: AppColors.muted),
                  ),
                  const SizedBox(height: 28),
                  SegmentToggle(
                    labels: const ['Teacher', 'Student'],
                    selectedIndex: roleIndex,
                    onChanged: (index) => setState(() => roleIndex = index),
                  ),
                  const SizedBox(height: 28),
                  CustomTextField(
                    label: 'University email',
                    controller: emailController,
                    keyboardType: TextInputType.emailAddress,
                    validator: Validators.email,
                  ),
                  const SizedBox(height: 18),
                  CustomTextField(
                    label: 'Password',
                    controller: passwordController,
                    isPassword: true,
                    validator: Validators.password,
                  ),
                  const SizedBox(height: 28),
                  LoadingButton(
                    label: 'Log in',
                    loading: loading,
                    onPressed: onLoginPressed,
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'New to ClassTrack? ',
                        style: TextStyle(fontSize: 15, color: AppColors.muted),
                      ),
                      GestureDetector(
                        onTap: onCreateAccountPressed,
                        child: const Padding(
                          padding: EdgeInsets.symmetric(vertical: 12),
                          child: Text(
                            'Create account',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
