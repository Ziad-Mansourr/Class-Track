import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/user_model.dart';
import '../utils/app_exception.dart';
import '../utils/auth_errors.dart';

abstract class AuthRepository {
  Stream<String?> authStateChanges();

  Future<UserModel?> getUser(String uid);

  Future<UserModel> register({
    required String name,
    required String email,
    required String password,
    required String role,
    required String studentID,
  });

  Future<UserModel> login(String email, String password);

  Future<void> signOut();
}

class FirebaseAuthRepository implements AuthRepository {
  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  FirebaseAuthRepository({FirebaseAuth? auth, FirebaseFirestore? firestore})
      : _auth = auth ?? FirebaseAuth.instance,
        _db = firestore ?? FirebaseFirestore.instance;

  @override
  Stream<String?> authStateChanges() {
    return _auth.authStateChanges().map((user) => user?.uid);
  }

  @override
  Future<UserModel?> getUser(String uid) async {
    try {
      final doc = await _db.collection('users').doc(uid).get();
      if (!doc.exists) return null;
      return UserModel.fromMap(doc.id, doc.data()!);
    } on FirebaseException catch (e) {
      throw AppException(firebaseErrorMessage(e));
    }
  }

  @override
  Future<UserModel> register({
    required String name,
    required String email,
    required String password,
    required String role,
    required String studentID,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      final user = UserModel(
        uid: credential.user!.uid,
        name: name,
        email: email,
        role: role,
        studentID: studentID,
      );
      try {
        await _db.collection('users').doc(user.uid).set(user.toMap());
      } catch (e) {
        await credential.user!.delete();
        rethrow;
      }
      return user;
    } on FirebaseAuthException catch (e) {
      throw AppException(authErrorMessage(e));
    } on FirebaseException catch (e) {
      throw AppException(firebaseErrorMessage(e));
    }
  }

  @override
  Future<UserModel> login(String email, String password) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      final user = await getUser(credential.user!.uid);
      if (user == null) {
        await _auth.signOut();
        throw AppException('Account data not found.');
      }
      return user;
    } on FirebaseAuthException catch (e) {
      throw AppException(authErrorMessage(e));
    } on FirebaseException catch (e) {
      throw AppException(firebaseErrorMessage(e));
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();
}
