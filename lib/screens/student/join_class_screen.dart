import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/user_provider.dart';
import '../../utils/validators.dart';
import '../../viewmodels/class_view_model.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/loading_button.dart';
import '../../widgets/screen_header.dart';
import '../../widgets/show_message.dart';

class JoinClassScreen extends StatefulWidget {
  const JoinClassScreen({super.key});

  @override
  State<JoinClassScreen> createState() => _JoinClassScreenState();
}

class _JoinClassScreenState extends State<JoinClassScreen> {
  final formKey = GlobalKey<FormState>();
  final codeController = TextEditingController();

  @override
  void dispose() {
    codeController.dispose();
    super.dispose();
  }

  Future<void> onJoinPressed() async {
    if (!formKey.currentState!.validate()) return;
    final student = context.read<UserProvider>().model;
    final viewModel = context.read<ClassViewModel>();
    final code = codeController.text.trim().toUpperCase();
    final joined = await viewModel.joinClass(code, student);
    if (!mounted) return;
    if (joined) {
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
                  title: 'Join a class',
                  subtitle: 'Ask your teacher for the join code',
                ),
                const SizedBox(height: 24),
                CustomTextField(
                  label: 'Class join code',
                  controller: codeController,
                  hint: 'For example K7M2QX',
                  capitalization: TextCapitalization.characters,
                  validator: (value) =>
                      Validators.required(value, 'Enter the join code'),
                ),
                const SizedBox(height: 28),
                LoadingButton(
                  label: 'Join',
                  loading: loading,
                  onPressed: onJoinPressed,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
