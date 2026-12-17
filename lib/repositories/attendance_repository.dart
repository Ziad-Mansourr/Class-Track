import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/record_model.dart';
import '../utils/app_exception.dart';
import '../utils/auth_errors.dart';

abstract class AttendanceRepository {
  Stream<List<RecordModel>> sessionRecordsStream(String sessionId);

  Future<bool> isEnrolled(String classId, String studentUid);

  Future<RecordModel?> getRecord(String sessionId, String studentUid);

  Future<void> saveRecord(RecordModel record);
}

class FirebaseAttendanceRepository implements AttendanceRepository {
  final FirebaseFirestore _db;

  FirebaseAttendanceRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  @override
  Stream<List<RecordModel>> sessionRecordsStream(String sessionId) {
    return _db
        .collection('attendance_records')
        .where('sessionID', isEqualTo: sessionId)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((doc) => RecordModel.fromMap(doc.id, doc.data()))
          .toList();
      list.sort((a, b) {
        final timeA = a.timestamp?.millisecondsSinceEpoch ?? 0;
        final timeB = b.timestamp?.millisecondsSinceEpoch ?? 0;
        return timeA.compareTo(timeB);
      });
      return list;
    });
  }

  @override
  Future<bool> isEnrolled(String classId, String studentUid) async {
    try {
      final doc = await _db
          .collection('enrollments')
          .doc('${classId}_$studentUid')
          .get();
      return doc.exists;
    } on FirebaseException catch (e) {
      throw AppException(firebaseErrorMessage(e));
    }
  }

  @override
  Future<RecordModel?> getRecord(String sessionId, String studentUid) async {
    try {
      final doc = await _db
          .collection('attendance_records')
          .doc('${sessionId}_$studentUid')
          .get();
      if (!doc.exists) return null;
      return RecordModel.fromMap(doc.id, doc.data()!);
    } on FirebaseException catch (e) {
      throw AppException(firebaseErrorMessage(e));
    }
  }

  @override
  Future<void> saveRecord(RecordModel record) async {
    final map = record.toMap();
    map['timestamp'] = FieldValue.serverTimestamp();
    try {
      await _db.collection('attendance_records').doc(record.id).set(map);
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        throw AppException('The server could not verify your attendance. Try again.');
      }
      throw AppException(firebaseErrorMessage(e));
    }
  }
}
