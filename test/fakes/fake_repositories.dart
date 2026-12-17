import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:class_track/models/class_model.dart';
import 'package:class_track/models/enrollment_model.dart';
import 'package:class_track/models/location_model.dart';
import 'package:class_track/models/question_model.dart';
import 'package:class_track/models/record_model.dart';
import 'package:class_track/models/session_model.dart';
import 'package:class_track/models/user_model.dart';
import 'package:class_track/repositories/attendance_repository.dart';
import 'package:class_track/repositories/auth_repository.dart';
import 'package:class_track/repositories/class_repository.dart';
import 'package:class_track/repositories/location_repository.dart';
import 'package:class_track/repositories/quiz_ai_repository.dart';
import 'package:class_track/repositories/session_repository.dart';

UserModel makeStudent() {
  return UserModel(
    uid: 'student1',
    name: 'Sara Ali',
    email: 'sara@uni.edu',
    role: 'student',
    studentID: '2024001',
  );
}

UserModel makeTeacher() {
  return UserModel(
    uid: 'teacher1',
    name: 'Dr Omar',
    email: 'omar@uni.edu',
    role: 'teacher',
  );
}

List<QuestionModel> makeQuestions() {
  return List.generate(5, (i) {
    return QuestionModel(
      question: 'Question ${i + 1}',
      options: ['A$i', 'B$i', 'C$i', 'D$i'],
      correctIndex: i % 4,
    );
  });
}

SessionModel makeSession({
  String mode = 'punch_in',
  String status = 'active',
  bool expired = false,
  int radius = 50,
}) {
  final now = DateTime.now();
  final expiry = expired
      ? now.subtract(const Duration(hours: 1))
      : now.add(const Duration(hours: 1));
  return SessionModel(
    id: 'session1',
    classID: 'class1',
    className: 'Mobile Programming',
    teacherID: 'teacher1',
    mode: mode,
    latitude: 24.0,
    longitude: 46.0,
    radius: radius,
    startTime: Timestamp.fromDate(expiry.subtract(const Duration(minutes: 2))),
    expiryTime: Timestamp.fromDate(expiry),
    status: status,
    questions: mode == 'quiz' ? makeQuestions() : const [],
  );
}

RecordModel makeRecord({required String status}) {
  return RecordModel(
    id: 'session1_student1',
    sessionID: 'session1',
    classID: 'class1',
    studentID: 'student1',
    studentName: 'Sara Ali',
    latitude: 24.0,
    longitude: 46.0,
    distance: 10,
    status: status,
    locationVerified: status == 'present',
    quizSubmitted: false,
  );
}

class FakeAuthRepository implements AuthRepository {
  UserModel? user;
  Object? failure;
  int signOutCalls = 0;

  @override
  Stream<String?> authStateChanges() => Stream.value(user?.uid);

  @override
  Future<UserModel?> getUser(String uid) async => user;

  @override
  Future<UserModel> register({
    required String name,
    required String email,
    required String password,
    required String role,
    required String studentID,
  }) async {
    if (failure != null) throw failure!;
    return UserModel(uid: 'new1', name: name, email: email, role: role, studentID: studentID);
  }

  @override
  Future<UserModel> login(String email, String password) async {
    if (failure != null) throw failure!;
    return user!;
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
  }
}

class FakeClassRepository implements ClassRepository {
  Object? failure;
  int joinCalls = 0;
  int createCalls = 0;

  @override
  Future<void> createClass({
    required String name,
    required String semester,
    required UserModel teacher,
  }) async {
    if (failure != null) throw failure!;
    createCalls++;
  }

  @override
  Stream<List<ClassModel>> teacherClassesStream(String teacherUid) => Stream.value([]);

  @override
  Future<int> countStudents(String classId) async => 0;

  @override
  Stream<List<EnrollmentModel>> classEnrollmentsStream(String classId) => Stream.value([]);

  @override
  Stream<List<EnrollmentModel>> studentEnrollmentsStream(String studentUid) => Stream.value([]);

  @override
  Future<void> joinClass(String code, UserModel student) async {
    if (failure != null) throw failure!;
    joinCalls++;
  }
}

class FakeSessionRepository implements SessionRepository {
  SessionModel? session;
  Object? failure;
  final List<String> closedIds = [];

  FakeSessionRepository([this.session]);

  @override
  Future<SessionModel> createSession({
    required ClassModel classModel,
    required String mode,
    required double latitude,
    required double longitude,
    required int radius,
    List<QuestionModel> questions = const [],
  }) async {
    if (failure != null) throw failure!;
    return makeSession(mode: mode, radius: radius);
  }

  @override
  Future<SessionModel?> getSession(String sessionId) async {
    if (failure != null) throw failure!;
    return session;
  }

  @override
  Future<void> closeSession(String sessionId) async {
    if (failure != null) throw failure!;
    closedIds.add(sessionId);
  }

  @override
  Stream<List<SessionModel>> classSessionsStream(String classId) => Stream.value([]);

  @override
  Stream<List<SessionModel>> openSessionsStream(List<String> classIds) => Stream.value([]);
}

class FakeAttendanceRepository implements AttendanceRepository {
  bool enrolled = true;
  Object? saveFailure;
  final Map<String, RecordModel> records = {};
  int writeCount = 0;

  @override
  Stream<List<RecordModel>> sessionRecordsStream(String sessionId) {
    return Stream.value(records.values.toList());
  }

  @override
  Future<bool> isEnrolled(String classId, String studentUid) async => enrolled;

  @override
  Future<RecordModel?> getRecord(String sessionId, String studentUid) async {
    return records['${sessionId}_$studentUid'];
  }

  @override
  Future<void> saveRecord(RecordModel record) async {
    if (saveFailure != null) throw saveFailure!;
    writeCount++;
    records[record.id] = record;
  }
}

class FakeLocationRepository implements LocationRepository {
  LocationModel location = LocationModel(latitude: 24.0, longitude: 46.0, accuracy: 5);
  double distance = 10;
  Object? failure;

  @override
  Future<LocationModel> getLocation() async {
    if (failure != null) throw failure!;
    return location;
  }

  @override
  double distanceBetween(double lat1, double lon1, double lat2, double lon2) => distance;
}

class FakeQuizAiRepository implements QuizAiRepository {
  List<QuestionModel>? questions;
  Object? failure;
  int calls = 0;

  @override
  Future<List<QuestionModel>> generateQuestions(String lectureTitle) async {
    calls++;
    if (failure != null) throw failure!;
    return questions ?? makeQuestions();
  }
}

class EnrollmentRow {
  static EnrollmentModel sara() => _make('student1', 'Sara Ali', '2024001');

  static EnrollmentModel omar() => _make('student2', 'Omar Hassan', '2024002');

  static EnrollmentModel _make(String uid, String name, String number) {
    return EnrollmentModel(
      id: 'class1_$uid',
      classID: 'class1',
      studentID: uid,
      studentName: name,
      studentNumber: number,
      className: 'Mobile Programming',
      teacherName: 'Dr Omar',
      semester: 'Fall 2026',
    );
  }
}
