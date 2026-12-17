import 'package:flutter/material.dart';

import '../models/user_model.dart';

class UserProvider extends ChangeNotifier {
  String uid = '';
  String name = '';
  String email = '';
  String role = '';
  String studentID = '';

  void setUser(UserModel user) {
    uid = user.uid;
    name = user.name;
    email = user.email;
    role = user.role;
    studentID = user.studentID;
    notifyListeners();
  }

  UserModel get model {
    return UserModel(
      uid: uid,
      name: name,
      email: email,
      role: role,
      studentID: studentID,
    );
  }

  void clear() {
    uid = '';
    name = '';
    email = '';
    role = '';
    studentID = '';
    notifyListeners();
  }
}
