enum AppExceptionKind {
  timeout,
  network,
  unauthorized,
  notFound,
  server,
  cancelled,
  unknown,
}

class AppException implements Exception {
  const AppException(this.kind, this.message, {this.statusCode});

  final AppExceptionKind kind;
  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}
