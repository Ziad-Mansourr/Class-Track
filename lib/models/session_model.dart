import 'package:cloud_firestore/cloud_firestore.dart';

import 'question_model.dart';

class SessionModel {
  final String id;
  final String classID;
  final String className;
  final String teacherID;
  final String mode;
  final double latitude;
  final double longitude;
  final int radius;
  final Timestamp startTime;
  final Timestamp expiryTime;
  final String status;
  final List<QuestionModel> questions;

  SessionModel({
    required this.id,
    required this.classID,
    required this.className,
    required this.teacherID,
    required this.mode,
    required this.latitude,
    required this.longitude,
    required this.radius,
    required this.startTime,
    required this.expiryTime,
    required this.status,
    this.questions = const [],
  });

  factory SessionModel.fromMap(String id, Map<String, dynamic> map) {
    final questionList = (map['questions'] ?? []) as List;
    return SessionModel(
      id: id,
      classID: map['classID'] ?? '',
      className: map['className'] ?? '',
      teacherID: map['teacherID'] ?? '',
      mode: map['mode'] ?? 'punch_in',
      latitude: (map['latitude'] ?? 0).toDouble(),
      longitude: (map['longitude'] ?? 0).toDouble(),
      radius: (map['radius'] ?? 50).toInt(),
      startTime: map['startTime'],
      expiryTime: map['expiryTime'],
      status: map['status'] ?? 'closed',
      questions: questionList
          .map((item) => QuestionModel.fromMap(Map<String, dynamic>.from(item)))
          .toList(),
    );
  }

  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'classID': classID,
      'className': className,
      'teacherID': teacherID,
      'mode': mode,
      'latitude': latitude,
      'longitude': longitude,
      'radius': radius,
      'startTime': startTime,
      'expiryTime': expiryTime,
      'status': status,
    };
    if (mode == 'quiz') {
      map['questions'] = questions.map((q) => q.toMap()).toList();
    }
    return map;
  }

  bool get isQuiz => mode == 'quiz';

  bool isOpenAt(DateTime now) {
    return status == 'active' && now.isBefore(expiryTime.toDate());
  }
}
