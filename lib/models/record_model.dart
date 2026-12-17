import 'package:cloud_firestore/cloud_firestore.dart';

class RecordModel {
  final String id;
  final String sessionID;
  final String classID;
  final String studentID;
  final String studentName;
  final Timestamp? timestamp;
  final double latitude;
  final double longitude;
  final double distance;
  final String status;
  final bool locationVerified;
  final bool quizSubmitted;
  final int? quizScore;

  RecordModel({
    required this.id,
    required this.sessionID,
    required this.classID,
    required this.studentID,
    required this.studentName,
    this.timestamp,
    required this.latitude,
    required this.longitude,
    required this.distance,
    required this.status,
    required this.locationVerified,
    required this.quizSubmitted,
    this.quizScore,
  });

  factory RecordModel.fromMap(String id, Map<String, dynamic> map) {
    return RecordModel(
      id: id,
      sessionID: map['sessionID'] ?? '',
      classID: map['classID'] ?? '',
      studentID: map['studentID'] ?? '',
      studentName: map['studentName'] ?? '',
      timestamp: map['timestamp'],
      latitude: (map['latitude'] ?? 0).toDouble(),
      longitude: (map['longitude'] ?? 0).toDouble(),
      distance: (map['distance'] ?? 0).toDouble(),
      status: map['status'] ?? 'rejected',
      locationVerified: map['locationVerified'] ?? false,
      quizSubmitted: map['quizSubmitted'] ?? false,
      quizScore: map['quizScore'],
    );
  }

  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'sessionID': sessionID,
      'classID': classID,
      'studentID': studentID,
      'studentName': studentName,
      'latitude': latitude,
      'longitude': longitude,
      'distance': distance,
      'status': status,
      'locationVerified': locationVerified,
      'quizSubmitted': quizSubmitted,
    };
    if (quizSubmitted) map['quizScore'] = quizScore;
    return map;
  }

  bool get isPresent => status == 'present';
}
