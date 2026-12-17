import 'package:flutter/foundation.dart';

import '../models/class_model.dart';
import '../models/enrollment_model.dart';
import '../models/user_model.dart';
import '../repositories/class_repository.dart';
import '../utils/app_exception.dart';

class ClassViewModel extends ChangeNotifier {
  final ClassRepository _classes;

  ClassViewModel(this._classes);

  bool isLoading = false;
  String? errorMessage;

  Stream<List<ClassModel>> teacherClasses(String teacherUid) {
    return _classes.teacherClassesStream(teacherUid);
  }

  Stream<List<EnrollmentModel>> classEnrollments(String classId) {
    return _classes.classEnrollmentsStream(classId);
  }

  Stream<List<EnrollmentModel>> studentEnrollments(String studentUid) {
    return _classes.studentEnrollmentsStream(studentUid);
  }

  Future<int> countStudents(String classId) async {
    try {
      return await _classes
          .countStudents(classId)
          .timeout(const Duration(seconds: 10));
    } catch (e) {
      return 0;
    }
  }

  Future<bool> createClass({
    required String name,
    required String semester,
    required UserModel teacher,
  }) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      await _classes
          .createClass(name: name, semester: semester, teacher: teacher)
          .timeout(const Duration(seconds: 10));
      return true;
    } catch (e) {
      errorMessage = messageFromError(e);
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> joinClass(String code, UserModel student) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      await _classes.joinClass(code, student).timeout(const Duration(seconds: 10));
      return true;
    } catch (e) {
      errorMessage = messageFromError(e);
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
