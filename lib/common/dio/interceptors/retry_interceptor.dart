import 'package:dio/dio.dart';

class RetryInterceptor extends Interceptor {
  final Dio dio;
  final int maxRetries;
  final Duration retryDelay;

  RetryInterceptor({
    required this.dio,
    this.maxRetries = 2,
    this.retryDelay = const Duration(milliseconds: 300),
  });

  static const _retryCountKey = 'retry_count';

  @override
  void onError(DioException error, ErrorInterceptorHandler handler) async {
    final request = error.requestOptions;
    final retryCount = request.extra[_retryCountKey] as int? ?? 0;

    if (!_shouldRetry(error, retryCount)) {
      handler.next(error);
      return;
    }

    await Future.delayed(
      Duration(milliseconds: retryDelay.inMilliseconds * (1 << retryCount)),
    );

    request.extra[_retryCountKey] = retryCount + 1;

    try {
      final response = await dio.fetch<dynamic>(request);
      handler.resolve(response);
    } on DioException catch (retryError) {
      handler.next(retryError);
    }
  }

  bool _shouldRetry(DioException error, int retryCount) {
    if (retryCount >= maxRetries ||
        error.requestOptions.method.toUpperCase() != 'GET' ||
        error.requestOptions.cancelToken?.isCancelled == true) {
      return false;
    }

    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.connectionError:
        return true;

      case DioExceptionType.badResponse:
        final statusCode = error.response?.statusCode;
        return statusCode != null && statusCode >= 500 && statusCode < 600;

      case DioExceptionType.badCertificate:
      case DioExceptionType.cancel:
      case DioExceptionType.transformTimeout:
      case DioExceptionType.unknown:
        return false;
    }
  }
}
