import 'package:dio/dio.dart';

class UserAgentInterceptor extends Interceptor {
  final String userAgent;

  UserAgentInterceptor({required this.userAgent});

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.headers['User-Agent'] = userAgent;
    handler.next(options);
  }
}
