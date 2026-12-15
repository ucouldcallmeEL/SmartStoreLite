import 'dart:convert';
import 'package:sqflite_sqlcipher/sqflite.dart';
import 'package:smart_store_lite/common/dio/app_exception.dart';

class ApiCacheRepository {
  final Future<Database> _db;

  ApiCacheRepository(this._db);

  Future<Map<String, dynamic>?> readResponse(String barcode) async {
    try {
      final db = await _db;
      final rows = await db.query(
        'api_cache',
        columns: ['response_json'],
        where: 'barcode = ?',
        whereArgs: [barcode],
        limit: 1,
      );

      if (rows.isEmpty) return null;

      final decoded = jsonDecode(rows.single['response_json'] as String);
      if (decoded is! Map) {
        throw const FormatException('Cached response is not a JSON object.');
      }
      return Map<String, dynamic>.from(decoded);
    } on FormatException {
      throw const AppException(
        AppExceptionKind.unknown,
        'Saved barcode data is invalid.',
      );
    } on DatabaseException {
      throw const AppException(
        AppExceptionKind.unknown,
        'Could not read saved barcode data.',
      );
    }
  }

  Future<void> saveResponse(
    String barcode,
    Map<String, dynamic> response,
  ) async {
    try {
      final db = await _db;
      await db.insert('api_cache', {
        'barcode': barcode,
        'response_json': jsonEncode(response),
        'fetched_at_utc_ms': DateTime.now().millisecondsSinceEpoch,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    } on DatabaseException {
      throw const AppException(
        AppExceptionKind.unknown,
        'Could not save barcode data locally.',
      );
    }
  }
}
