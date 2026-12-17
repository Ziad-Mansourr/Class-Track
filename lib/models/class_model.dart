import 'package:cloud_firestore/cloud_firestore.dart';

class ClassModel {
  final String id;
  final String name;
  final String teacherID;
  final String teacherName;
  final String semester;
  final String joinCode;
  final Timestamp? createdAt;

  ClassModel({
    required this.id,
    required this.name,
    required this.teacherID,
    required this.teacherName,
    required this.semester,
    required this.joinCode,
    this.createdAt,
  });

  factory ClassModel.fromMap(String id, Map<String, dynamic> map) {
    return ClassModel(
      id: id,
      name: map['name'] ?? '',
      teacherID: map['teacherID'] ?? '',
      teacherName: map['teacherName'] ?? '',
      semester: map['semester'] ?? '',
      joinCode: map['joinCode'] ?? '',
      createdAt: map['createdAt'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'teacherID': teacherID,
      'teacherName': teacherName,
      'semester': semester,
      'joinCode': joinCode,
    };
  }
}
