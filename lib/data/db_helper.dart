import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_sqlcipher/sqflite.dart';

import 'database_schema.dart';

class DBHelper {
  DBHelper._();

  static final shared = DBHelper._();
  static const _databaseName = 'smart_store_lite.db';
  static const _secureStorage = FlutterSecureStorage();

  Future<Database>? _database;

  Future<Database> get database => _database ??= _open();

  Future<Database> _open() async {
    try {
      final filePath = path.join(await getDatabasesPath(), _databaseName);
      final password = await _getOrCreatePassword(filePath);

      return await openDatabase(
        filePath,
        password: password,
        version: DatabaseSchema.version,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, version) async {
          for (final statement in DatabaseSchema.createStatements) {
            await db.execute(statement);
          }
        },
        onUpgrade: (db, oldVersion, newVersion) async {
          if (oldVersion < 3) {
            // Drop child tables before the tables they reference.
            await db.execute('DROP TABLE IF EXISTS stock_movements');
            await db.execute('DROP TABLE IF EXISTS pending_changes');
            await db.execute('DROP TABLE IF EXISTS api_cache');
            await db.execute('DROP TABLE IF EXISTS products');
            await db.execute('DROP TABLE IF EXISTS locations');
            await db.execute('DROP TABLE IF EXISTS users');

            for (final statement in DatabaseSchema.createStatements) {
              await db.execute(statement);
            }
          }
        },
      );
    } catch (_) {
      _database = null;
      rethrow;
    }
  }

  Future<String> _getOrCreatePassword(String filePath) async {
    const storageKey = 'sqlite_password:$_databaseName';
    final existing = await _secureStorage.read(key: storageKey);
    if (existing != null && existing.isNotEmpty) return existing;

    if (await databaseExists(filePath)) {
      throw StateError('The existing inventory database has no saved key.');
    }

    final random = Random.secure();
    final bytes = List<int>.generate(32, (_) => random.nextInt(256));
    final password = base64UrlEncode(bytes);
    await _secureStorage.write(key: storageKey, value: password);
    return password;
  }
}
