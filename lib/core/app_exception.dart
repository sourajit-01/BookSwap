import 'package:firebase_core/firebase_core.dart';

/// An error whose message is safe and friendly to show to the user.
class AppException implements Exception {
  const AppException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Turns any thrown object into a short message for a SnackBar / error view.
String errorMessage(Object? error) {
  if (error is AppException) return error.message;

  if (error is FirebaseException) {
    switch (error.code) {
      case 'permission-denied':
      case 'unauthorized':
        return 'You do not have permission to do that.';
      case 'unavailable':
      case 'network-request-failed':
        return 'Network problem. Check your connection and try again.';
      default:
        return error.message ?? 'Something went wrong (${error.code}).';
    }
  }

  return 'Something went wrong. Please try again.';
}
