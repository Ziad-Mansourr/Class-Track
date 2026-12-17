import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/user_provider.dart';
import '../screens/auth/login_screen.dart';
import '../viewmodels/auth_view_model.dart';
import 'square_icon_button.dart';

class LogoutButton extends StatelessWidget {
  const LogoutButton({super.key});

  Future<void> onLogoutPressed(BuildContext context) async {
    final userProvider = context.read<UserProvider>();
    final authViewModel = context.read<AuthViewModel>();
    final navigator = Navigator.of(context);
    await authViewModel.signOut();
    userProvider.clear();
    navigator.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return SquareIconButton(
      icon: Icons.logout,
      tooltip: 'Log out',
      onPressed: () => onLogoutPressed(context),
    );
  }
}
