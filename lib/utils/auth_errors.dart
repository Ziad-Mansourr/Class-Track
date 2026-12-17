import 'package:firebase_auth/firebase_auth.dart';

String authErrorMessage(FirebaseAuthException error) {
  switch (error.code) {
    case 'invalid-credential':
    case 'wrong-password':
      return 'Wrong email or password.';
    case 'user-not-found':
      return 'No account with this email.';
    case 'email-already-in-use':
      return 'This email is already registered.';
    case 'weak-password':
      return 'Password is too weak.';
    case 'invalid-email':
      return 'Invalid email.';
    case 'network-request-failed':
      return 'No internet connection.';
    case 'too-many-requests':
      return 'Too many attempts. Try again later.';
    default:
      return 'Something went wrong. Try again.';
  }
}

String firebaseErrorMessage(FirebaseException error) {
  if (error.code == 'permission-denied') {
    return 'You are not allowed to do this.';
  }
  if (error.code == 'unavailable') {
    return 'No internet connection.';
  }
  return 'Something went wrong. Try again.';
}
