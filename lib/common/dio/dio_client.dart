import 'package:dio/dio.dart';
import 'package:smart_store_lite/common/config/app_environment.dart';
import 'package:smart_store_lite/common/dio/interceptors/error_mapping_interceptor.dart';
import 'package:smart_store_lite/common/dio/interceptors/retry_interceptor.dart';
import 'package:smart_store_lite/common/dio/interceptors/user_agent_interceptor.dart';

class DioClient {
  static final Dio instance = _createInstance();
  static Dio _createInstance() {
    final dio = Dio(
      BaseOptions(
        baseUrl: AppEnvironment.baseUrl,
        connectTimeout: Duration(milliseconds: AppEnvironment.connectTimeoutMs),
        receiveTimeout: Duration(milliseconds: AppEnvironment.receiveTimeoutMs),
        headers: AppEnvironment.defaultHeaders,
      ),
    );

    if (AppEnvironment.isDevelopment) {
      dio.interceptors.add(
        LogInterceptor(
          requestHeader: false,
          requestBody: false,
          responseHeader: false,
          responseBody: false,
        ),
      );
    }
    dio.interceptors.add(
      UserAgentInterceptor(userAgent: AppEnvironment.userAgent),
    );
    dio.interceptors.add(ErrorMappingInterceptor());
    dio.interceptors.add(RetryInterceptor(dio: dio));
    return dio;
  }
}
