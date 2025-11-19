import '../failures/failure.dart';

Failure handleException(dynamic exception) {
  if (exception is Failure) {
    return exception;
  }

  final errorMessage = exception.toString().replaceAll('Exception: ', '');

  if (errorMessage.contains('SocketException') ||
      errorMessage.contains('Network') ||
      errorMessage.contains('Connection')) {
    return NetworkFailure(errorMessage);
  }

  if (errorMessage.contains('Permission') || errorMessage.contains('denied')) {
    return PermissionFailure(errorMessage);
  }

  if (errorMessage.contains('Cache') || errorMessage.contains('Storage')) {
    return CacheFailure(errorMessage);
  }

  return UnknownFailure(errorMessage);
}

