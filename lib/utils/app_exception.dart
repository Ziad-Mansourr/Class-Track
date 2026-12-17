import 'dart:async';

class AppException implements Exception {
  final String message;

  AppException(this.message);
}

String messageFromError(Object error) {
  if (error is AppException) return error.message;
  if (error is TimeoutException) return 'No internet connection. Try again.';
  return 'Something went wrong. Try again.';
}
