import 'package:cloud_firestore/cloud_firestore.dart';

class EnrollmentModel {
  final String id;
  final String classID;
  final String studentID;
  final String studentName;
  final String studentNumber;
  final String className;
  final String teacherName;
  final String semester;
  final Timestamp? joinedAt;

  EnrollmentModel({
    required this.id,
    required this.classID,
    required this.studentID,
    required this.studentName,
    required this.studentNumber,
    required this.className,
    required this.teacherName,
    required this.semester,
    this.joinedAt,
  });

  factory EnrollmentModel.fromMap(String id, Map<String, dynamic> map) {
    return EnrollmentModel(
      id: id,
      classID: map['classID'] ?? '',
      studentID: map['studentID'] ?? '',
      studentName: map['studentName'] ?? '',
      studentNumber: map['studentNumber'] ?? '',
      className: map['className'] ?? '',
      teacherName: map['teacherName'] ?? '',
      semester: map['semester'] ?? '',
      joinedAt: map['joinedAt'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'classID': classID,
      'studentID': studentID,
      'studentName': studentName,
      'studentNumber': studentNumber,
      'className': className,
      'teacherName': teacherName,
      'semester': semester,
    };
  }
}
