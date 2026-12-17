import 'package:flutter/foundation.dart';

import '../models/class_model.dart';
import '../models/enrollment_model.dart';
import '../models/location_model.dart';
import '../models/question_model.dart';
import '../models/record_model.dart';
import '../models/session_model.dart';
import '../repositories/attendance_repository.dart';
import '../repositories/location_repository.dart';
import '../repositories/session_repository.dart';
import '../utils/app_exception.dart';
import '../utils/date_format.dart';

class ResultRow {
  final String name;
  final String status;
  final String meta;
  final String score;

  ResultRow({
    required this.name,
    required this.status,
    required this.meta,
    required this.score,
  });
}

class SessionViewModel extends ChangeNotifier {
  final SessionRepository _sessions;
  final AttendanceRepository _attendance;
  final LocationRepository _locations;

  SessionViewModel(this._sessions, this._attendance, this._locations);

  bool isLoading = false;
  String? errorMessage;
  LocationModel? location;
  String? locationError;
  bool isCapturing = false;

  Future<void> captureLocation() async {
    isCapturing = true;
    location = null;
    locationError = null;
    notifyListeners();
    try {
      location = await _locations.getLocation();
    } catch (e) {
      locationError = e is AppException ? e.message : 'Could not read your location.';
    } finally {
      isCapturing = false;
      notifyListeners();
    }
  }

  Future<SessionModel?> startSession({
    required ClassModel classModel,
    required String mode,
    required double latitude,
    required double longitude,
    required int radius,
    List<QuestionModel> questions = const [],
  }) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      return await _sessions
          .createSession(
            classModel: classModel,
            mode: mode,
            latitude: latitude,
            longitude: longitude,
            radius: radius,
            questions: questions,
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

  Future<bool> closeSession(String sessionId) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      await _sessions.closeSession(sessionId).timeout(const Duration(seconds: 10));
      return true;
    } catch (e) {
      errorMessage = messageFromError(e);
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Stream<List<SessionModel>> classSessions(String classId) {
    return _sessions.classSessionsStream(classId);
  }

  Stream<List<SessionModel>> openSessions(List<String> classIds) {
    return _sessions.openSessionsStream(classIds);
  }

  Stream<List<RecordModel>> sessionRecords(String sessionId) {
    return _attendance.sessionRecordsStream(sessionId);
  }

  int presentCount(List<RecordModel> records) {
    return records.where((r) => r.isPresent).length;
  }

  int rejectedCount(List<RecordModel> records) {
    return records.length - presentCount(records);
  }

  int waitingCount(int enrolledCount, List<RecordModel> records) {
    return enrolledCount > records.length ? enrolledCount - records.length : 0;
  }

  String averageScore(List<RecordModel> records) {
    final scores = records.where((r) => r.quizSubmitted).map((r) => r.quizScore ?? 0).toList();
    if (scores.isEmpty) return '-';
    final sum = scores.reduce((a, b) => a + b);
    return (sum / scores.length).toStringAsFixed(1);
  }

  List<ResultRow> buildRows(
    SessionModel session,
    List<RecordModel> records,
    List<EnrollmentModel> students,
  ) {
    final rows = <ResultRow>[];
    for (final record in records) {
      final distance = '${record.distance.round()} m';
      final time = record.timestamp == null ? '--' : formatTime(record.timestamp!.toDate());
      final action = session.isQuiz ? 'Submitted' : 'Punched in';
      rows.add(ResultRow(
        name: record.studentName,
        status: record.status,
        meta: record.isPresent ? '$distance - $action $time' : '$distance - Outside radius',
        score: session.isQuiz ? '${record.quizScore ?? 0}/5' : '',
      ));
    }
    final attendedIds = records.map((r) => r.studentID).toSet();
    for (final student in students) {
      if (attendedIds.contains(student.studentID)) continue;
      rows.add(ResultRow(
        name: student.studentName,
        status: 'absent',
        meta: session.isQuiz ? 'Not submitted' : 'No attempt',
        score: session.isQuiz ? '—' : '',
      ));
    }
    return rows;
  }

  List<ResultRow> filterRows(List<ResultRow> rows, String filter) {
    if (filter == 'all') return rows;
    return rows.where((r) => r.status == filter).toList();
  }
}
