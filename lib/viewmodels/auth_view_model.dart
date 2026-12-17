import 'package:flutter/foundation.dart';

import '../models/user_model.dart';
import '../repositories/auth_repository.dart';
import '../utils/app_exception.dart';

class AuthViewModel extends ChangeNotifier {
  final AuthRepository _auth;

  AuthViewModel(this._auth);

  bool isLoading = false;
  String? errorMessage;

  Stream<String?> authStateChanges() => _auth.authStateChanges();

  Future<UserModel?> loadUser(String uid) async {
    try {
      final user = await _auth.getUser(uid).timeout(const Duration(seconds: 10));
      if (user == null) await _auth.signOut();
      return user;
    } catch (e) {
      errorMessage = messageFromError(e);
      return null;
    }
  }

  Future<UserModel?> login(String email, String password, String selectedRole) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      final user = await _auth
          .login(email, password)
          .timeout(const Duration(seconds: 10));
      if (user.role != selectedRole) {
        await _auth.signOut();
        errorMessage = 'This account is registered as a ${user.role}.';
        return null;
      }
      return user;
    } catch (e) {
      errorMessage = messageFromError(e);
      return null;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<UserModel?> register({
    required String name,
    required String email,
    required String password,
    required String role,
    required String studentID,
  }) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      return await _auth
          .register(
            name: name,
            email: email,
            password: password,
            role: role,
            studentID: studentID,
          )
          .timeout(const Duration(seconds: 10));
    } catch (e) {
      errorMessage = messageFromError(e);
      return null;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    errorMessage = null;
    try {
      await _auth.signOut().timeout(const Duration(seconds: 10));
    } catch (e) {
      errorMessage = messageFromError(e);
    }
  }
}
