import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/class_model.dart';
import '../models/enrollment_model.dart';
import '../models/user_model.dart';
import '../utils/app_exception.dart';
import '../utils/auth_errors.dart';

abstract class ClassRepository {
  Future<void> createClass({
    required String name,
    required String semester,
    required UserModel teacher,
  });

  Stream<List<ClassModel>> teacherClassesStream(String teacherUid);

  Future<int> countStudents(String classId);

  Stream<List<EnrollmentModel>> classEnrollmentsStream(String classId);

  Stream<List<EnrollmentModel>> studentEnrollmentsStream(String studentUid);

  Future<void> joinClass(String code, UserModel student);
}

class FirebaseClassRepository implements ClassRepository {
  final FirebaseFirestore _db;

  FirebaseClassRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  String _randomJoinCode() {
    const letters = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = Random.secure();
    return List.generate(6, (_) => letters[random.nextInt(letters.length)]).join();
  }

  Future<String> _generateUniqueJoinCode() async {
    while (true) {
      final code = _randomJoinCode();
      final found = await _db
          .collection('classes')
          .where('joinCode', isEqualTo: code)
          .limit(1)
          .get();
      if (found.docs.isEmpty) return code;
    }
  }

  @override
  Future<void> createClass({
    required String name,
    required String semester,
    required UserModel teacher,
  }) async {
    try {
      final code = await _generateUniqueJoinCode();
      final newClass = ClassModel(
        id: '',
        name: name,
        teacherID: teacher.uid,
        teacherName: teacher.name,
        semester: semester,
        joinCode: code,
      );
      final map = newClass.toMap();
      map['createdAt'] = FieldValue.serverTimestamp();
      await _db.collection('classes').add(map);
    } on FirebaseException catch (e) {
      throw AppException(firebaseErrorMessage(e));
    }
  }

  @override
  Stream<List<ClassModel>> teacherClassesStream(String teacherUid) {
    return _db
        .collection('classes')
        .where('teacherID', isEqualTo: teacherUid)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((doc) => ClassModel.fromMap(doc.id, doc.data()))
          .toList();
      list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      return list;
    });
  }

  @override
  Future<int> countStudents(String classId) async {
    try {
      final result = await _db
          .collection('enrollments')
          .where('classID', isEqualTo: classId)
          .count()
          .get();
      return result.count ?? 0;
    } on FirebaseException catch (e) {
      throw AppException(firebaseErrorMessage(e));
    }
  }

  @override
  Stream<List<EnrollmentModel>> classEnrollmentsStream(String classId) {
    return _db
        .collection('enrollments')
        .where('classID', isEqualTo: classId)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((doc) => EnrollmentModel.fromMap(doc.id, doc.data()))
          .toList();
      list.sort((a, b) =>
          a.studentName.toLowerCase().compareTo(b.studentName.toLowerCase()));
      return list;
    });
  }

  @override
  Stream<List<EnrollmentModel>> studentEnrollmentsStream(String studentUid) {
    return _db
        .collection('enrollments')
        .where('studentID', isEqualTo: studentUid)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((doc) => EnrollmentModel.fromMap(doc.id, doc.data()))
          .toList();
      list.sort((a, b) =>
          a.className.toLowerCase().compareTo(b.className.toLowerCase()));
      return list;
    });
  }

  @override
  Future<void> joinClass(String code, UserModel student) async {
    try {
      final found = await _db
          .collection('classes')
          .where('joinCode', isEqualTo: code)
          .limit(1)
          .get();
      if (found.docs.isEmpty) throw AppException('Class not found');

      final classDoc = found.docs.first;
      final enrollmentRef =
          _db.collection('enrollments').doc('${classDoc.id}_${student.uid}');
      final existing = await enrollmentRef.get();
      if (existing.exists) throw AppException('You already joined this class');

      final classData = ClassModel.fromMap(classDoc.id, classDoc.data());
      final enrollment = EnrollmentModel(
        id: enrollmentRef.id,
        classID: classData.id,
        studentID: student.uid,
        studentName: student.name,
        studentNumber: student.studentID,
        className: classData.name,
        teacherName: classData.teacherName,
        semester: classData.semester,
      );
      final map = enrollment.toMap();
      map['joinedAt'] = FieldValue.serverTimestamp();
      await enrollmentRef.set(map);
    } on FirebaseException catch (e) {
      throw AppException(firebaseErrorMessage(e));
    }
  }
}
