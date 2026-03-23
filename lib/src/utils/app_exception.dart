class AppException implements Exception {
  const AppException(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => message;
}

String appErrorMessage(
  Object error, {
  String fallback = 'Naməlum xəta baş verdi.',
}) {
  if (error is AppException) {
    return error.message;
  }
  return fallback;
}

AppException asAppException(
  Object error, {
  String fallback = 'Naməlum xəta baş verdi.',
}) {
  if (error is AppException) {
    return error;
  }
  return AppException(fallback);
}
