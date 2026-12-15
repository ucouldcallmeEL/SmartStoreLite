import 'package:dio/dio.dart';
import 'package:smart_store_lite/common/dio/dio_client.dart';
import '../../common/dio/app_exception.dart';
import '../api_cache_repository.dart';
import '../models/api_product.dart';

class OpenFoodFactsApi {
  final Dio _dio;
  final ApiCacheRepository? _cache;

  OpenFoodFactsApi({Dio? dio, ApiCacheRepository? cache})
    : _dio = dio ?? DioClient.instance,
      _cache = cache;

  Future<ApiProduct?> fetchByBarcode(String barcode) async {
    barcode = barcode.trim();
    if (barcode.isEmpty) {
      throw ArgumentError.value(barcode, 'barcode', 'Must not be empty.');
    }

    try {
      final response = await _dio.get<dynamic>(
        'product/$barcode',
        queryParameters: const {
          'fields': 'product_name,brands,image_url,categories',
        },
      );

      final body = response.data;
      final product = _parseResponse(body, barcode);

      if (product != null && _cache != null && body is Map<String, dynamic>) {
        await _cache.saveResponse(barcode, body);
      }

      return product;
    } on DioException catch (error) {
      final mappedError = error.error;
      if (mappedError is! AppException) rethrow;

      if (_cache != null && _canUseCache(mappedError)) {
        final cached = await _cache.readResponse(barcode);
        if (cached != null) {
          return _parseResponse(cached, barcode);
        }
      }
      throw mappedError;
    }
  }

  bool _canUseCache(AppException error) {
    return switch (error.kind) {
      AppExceptionKind.network ||
      AppExceptionKind.timeout ||
      AppExceptionKind.server => true,
      _ => false,
    };
  }

  ApiProduct? _parseResponse(Object? body, String barcode) {
    if (body is! Map<String, dynamic> || body['status'] is! int) {
      throw const AppException(
        AppExceptionKind.unknown,
        'The product api returned an unexpected response.',
      );
    }

    final status = body['status'] as int;
    if (status == 0) return null;

    if (status != 1) {
      throw const AppException(
        AppExceptionKind.unknown,
        'The product api returned an unexpected response.',
      );
    }

    final rawProduct = body['product'];
    if (rawProduct is! Map<String, dynamic>) {
      throw const AppException(
        AppExceptionKind.unknown,
        'The product api returned incomplete product data.',
      );
    }

    return ApiProduct.fromJson(rawProduct, barcode: barcode);
  }
}
