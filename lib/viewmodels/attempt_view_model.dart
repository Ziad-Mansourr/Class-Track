import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;
import 'package:flutter/foundation.dart';

import '../models/location_model.dart';
import '../models/record_model.dart';
import '../models/session_model.dart';
import '../models/user_model.dart';
import '../repositories/attendance_repository.dart';
import '../repositories/location_repository.dart';
import '../repositories/session_repository.dart';
import '../utils/app_exception.dart';
import '../utils/attendance_rules.dart';

class AttemptViewModel extends ChangeNotifier {
  final SessionRepository _sessions;
  final AttendanceRepository _attendance;
  final LocationRepository _locations;

  AttemptViewModel(this._sessions, this._attendance, this._locations);

  bool isLoading = false;
  String? errorMessage;
  RecordModel? result;
  double? distance;
  bool locationReady = false;
  bool isLoadingDistance = false;
  String? distanceError;
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  void reset() {
    result = null;
    errorMessage = null;
    notifyListeners();
  }

  Future<LocationModel> _readLocation() async {
    try {
      return await _locations.getLocation();
    } on AppException {
      rethrow;
    } catch (e) {
      throw AppException('Could not get your location. Try again.');
    }
  }

  Future<void> loadDistance(SessionModel session) async {
    isLoadingDistance = true;
    distanceError = null;
    notifyListeners();
    try {
      final location = await _readLocation();
      distance = _locations.distanceBetween(
        location.latitude,
        location.longitude,
        session.latitude,
        session.longitude,
      );
      locationReady = true;
    } catch (e) {
      locationReady = false;
      distance = null;
      distanceError = messageFromError(e);
    } finally {
      isLoadingDistance = false;
      notifyListeners();
    }
  }

  @protected
  Future<void> runAttempt(SessionModel session, UserModel student, {int? quizScore}) async {
    isLoading = true;
    errorMessage = null;
    result = null;
    notifyListeners();
    try {
      final freshSession = await _sessions
          .getSession(session.id)
          .timeout(const Duration(seconds: 10));
      if (freshSession == null || !isSessionOpen(freshSession, DateTime.now())) {
        throw AppException('This session has ended.');
      }
      final enrolled = await _attendance
          .isEnrolled(freshSession.classID, student.uid)
          .timeout(const Duration(seconds: 10));
      if (!enrolled) throw AppException('You are not enrolled in this class.');

      final existing = await _attendance
          .getRecord(freshSession.id, student.uid)
          .timeout(const Duration(seconds: 10));
      if (!canAttempt(existing)) throw AppException('You are already marked present.');

      final location = await _readLocation();
      if (location.isMocked) {
        throw AppException('Fake location detected. Turn off mock locations.');
      }
      final measured = _locations.distanceBetween(
        location.latitude,
        location.longitude,
        freshSession.latitude,
        freshSession.longitude,
      );
      final status = decideStatus(measured, freshSession.radius.toDouble());
      final record = RecordModel(
        id: '${freshSession.id}_${student.uid}',
        sessionID: freshSession.id,
        classID: freshSession.classID,
        studentID: student.uid,
        studentName: student.name,
        timestamp: Timestamp.now(),
        latitude: location.latitude,
        longitude: location.longitude,
        distance: measured,
        status: status,
        locationVerified: status == 'present',
        quizSubmitted: freshSession.isQuiz,
        quizScore: quizScore,
      );
      await _attendance.saveRecord(record).timeout(const Duration(seconds: 10));
      distance = measured;
      result = record;
    } catch (e) {
      errorMessage = messageFromError(e);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
