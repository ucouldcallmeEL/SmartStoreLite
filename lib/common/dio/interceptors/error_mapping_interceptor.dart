import 'package:dio/dio.dart';
import 'package:smart_store_lite/common/dio/app_exception.dart';

class ErrorMappingInterceptor extends Interceptor {
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (err.error is AppException) {
      handler.next(err);
      return;
    }
    final appError = mapDioError(err);

    handler.reject(
      DioException(
        requestOptions: err.requestOptions,
        response: err.response,
        type: err.type,
        error: appError,
        message: appError.message,
        stackTrace: err.stackTrace,
      ),
      true,
    );
  }

  static AppException mapDioError(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const AppException(
          AppExceptionKind.timeout,
          'The request timed out. Please try again.',
        );

      case DioExceptionType.connectionError:
        return const AppException(
          AppExceptionKind.network,
          'Could not connect. Check your internet connection.',
        );

      case DioExceptionType.badResponse:
        final statusCode = error.response?.statusCode;

        if (statusCode == 401 || statusCode == 403) {
          return AppException(
            AppExceptionKind.unauthorized,
            'You are not authorized to make this request.',
            statusCode: statusCode,
          );
        }

        if (statusCode == 404) {
          return AppException(
            AppExceptionKind.notFound,
            'The requested resource was not found.',
            statusCode: statusCode,
          );
        }

        if (statusCode != null && statusCode >= 500) {
          return AppException(
            AppExceptionKind.server,
            'The service is temporarily unavailable. Please try again.',
            statusCode: statusCode,
          );
        }

        return AppException(
          AppExceptionKind.unknown,
          'The request failed. Please try again.',
          statusCode: statusCode,
        );

      case DioExceptionType.cancel:
        return const AppException(
          AppExceptionKind.cancelled,
          'The request was cancelled.',
        );

      case DioExceptionType.badCertificate:
      case DioExceptionType.unknown:
        return const AppException(
          AppExceptionKind.unknown,
          'An unexpected network error occurred.',
        );
    }
  }
}
