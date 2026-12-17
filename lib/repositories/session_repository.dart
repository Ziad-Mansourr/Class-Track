import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/class_model.dart';
import '../models/question_model.dart';
import '../models/session_model.dart';
import '../utils/app_exception.dart';
import '../utils/auth_errors.dart';

abstract class SessionRepository {
  Future<SessionModel> createSession({
    required ClassModel classModel,
    required String mode,
    required double latitude,
    required double longitude,
    required int radius,
    List<QuestionModel> questions = const [],
  });

  Future<SessionModel?> getSession(String sessionId);

  Future<void> closeSession(String sessionId);

  Stream<List<SessionModel>> classSessionsStream(String classId);

  Stream<List<SessionModel>> openSessionsStream(List<String> classIds);
}

class FirebaseSessionRepository implements SessionRepository {
  final FirebaseFirestore _db;

  FirebaseSessionRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  @override
  Future<SessionModel> createSession({
    required ClassModel classModel,
    required String mode,
    required double latitude,
    required double longitude,
    required int radius,
    List<QuestionModel> questions = const [],
  }) async {
    try {
      final ref = _db.collection('attendance_sessions').doc();
      final start = Timestamp.now();
      final expiry = Timestamp(start.seconds + 120, start.nanoseconds);
      final session = SessionModel(
        id: ref.id,
        classID: classModel.id,
        className: classModel.name,
        teacherID: classModel.teacherID,
        mode: mode,
        latitude: latitude,
        longitude: longitude,
        radius: radius,
        startTime: start,
        expiryTime: expiry,
        status: 'active',
        questions: questions,
      );
      await ref.set(session.toMap());
      return session;
    } on FirebaseException catch (e) {
      throw AppException(firebaseErrorMessage(e));
    }
  }

  @override
  Future<SessionModel?> getSession(String sessionId) async {
    try {
      final doc = await _db.collection('attendance_sessions').doc(sessionId).get();
      if (!doc.exists) return null;
      return SessionModel.fromMap(doc.id, doc.data()!);
    } on FirebaseException catch (e) {
      throw AppException(firebaseErrorMessage(e));
    }
  }

  @override
  Future<void> closeSession(String sessionId) async {
    try {
      await _db
          .collection('attendance_sessions')
          .doc(sessionId)
          .update({'status': 'closed'});
    } on FirebaseException catch (e) {
      throw AppException(firebaseErrorMessage(e));
    }
  }

  @override
  Stream<List<SessionModel>> classSessionsStream(String classId) {
    return _db
        .collection('attendance_sessions')
        .where('classID', isEqualTo: classId)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((doc) => SessionModel.fromMap(doc.id, doc.data()))
          .toList();
      list.sort((a, b) => b.startTime.compareTo(a.startTime));
      return list;
    });
  }

  @override
  Stream<List<SessionModel>> openSessionsStream(List<String> classIds) {
    return _db
        .collection('attendance_sessions')
        .where('classID', whereIn: classIds.take(30).toList())
        .where('status', isEqualTo: 'active')
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((doc) => SessionModel.fromMap(doc.id, doc.data()))
          .where((session) => session.isOpenAt(DateTime.now()))
          .toList();
      list.sort((a, b) => b.startTime.compareTo(a.startTime));
      return list;
    });
  }
}
