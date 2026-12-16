import 'dart:convert';

import 'package:sqflite_sqlcipher/sqflite.dart';

class SettingsRepository {
  SettingsRepository(this._db);

  final Database _db;

  Future<List<Map<String, Object?>>> loadLocations() {
    return _db.query('locations', orderBy: 'name');
  }

  Future<List<Map<String, Object?>>> loadProductThresholds() {
    return _db.query(
      'products',
      columns: ['id', 'name', 'low_stock_threshold'],
      orderBy: 'name',
    );
  }

  Future<void> saveLocation({
    required String id,
    required String name,
    required String address,
  }) async {
    final cleanId = id.trim();
    final cleanName = name.trim();
    final cleanAddress = address.trim();

    if (cleanId.isEmpty) {
      throw ArgumentError.value(id, 'id', 'Must not be empty.');
    }
    if (cleanName.isEmpty) {
      throw ArgumentError.value(name, 'name', 'Must not be empty.');
    }
    if (cleanAddress.isEmpty) {
      throw ArgumentError.value(address, 'address', 'Must not be empty.');
    }

    await _db.transaction((tx) async {
      final rows = await tx.query(
        'locations',
        where: 'id = ?',
        whereArgs: [cleanId],
        limit: 1,
      );

      final serverVersion = rows.isEmpty
          ? 0
          : rows.single['server_version'] as int;

      if (rows.isNotEmpty &&
          rows.single['name'] == cleanName &&
          rows.single['address'] == cleanAddress) {
        return;
      }

      if (rows.isEmpty) {
        await tx.insert('locations', {
          'id': cleanId,
          'name': cleanName,
          'address': cleanAddress,
          'server_version': 0,
        });
      } else {
        await tx.update(
          'locations',
          {
            'name': cleanName,
            'address': cleanAddress,
          },
          where: 'id = ?',
          whereArgs: [cleanId],
        );
      }

      await _queueChange(
        tx,
        entityType: 'location',
        entityId: cleanId,
        serverVersion: serverVersion,
        payload: {
          'name': cleanName,
          'address': cleanAddress,
        },
      );
    });
  }

  Future<void> setLowStockThreshold({
    required String productId,
    required int threshold,
  }) async {
    if (threshold < 0) {
      throw ArgumentError.value(
        threshold,
        'threshold',
        'Must be zero or greater.',
      );
    }

    await _db.transaction((tx) async {
      final rows = await tx.query(
        'products',
        columns: ['low_stock_threshold', 'server_version'],
        where: 'id = ?',
        whereArgs: [productId],
        limit: 1,
      );

      if (rows.isEmpty) {
        throw StateError('Cannot set a threshold for an unknown product.');
      }

      final product = rows.single;
      if (product['low_stock_threshold'] == threshold) {
        return;
      }

      await tx.update(
        'products',
        {'low_stock_threshold': threshold},
        where: 'id = ?',
        whereArgs: [productId],
      );

      await _queueChange(
        tx,
        entityType: 'product',
        entityId: productId,
        serverVersion: product['server_version'] as int,
        payload: {'lowStockThreshold': threshold},
      );
    });
  }

  Future<void> _queueChange(
    Transaction tx, {
    required String entityType,
    required String entityId,
    required int serverVersion,
    required Map<String, Object?> payload,
  }) async {
    final changeId = '$entityType:$entityId';

    final existing = await tx.query(
      'pending_changes',
      where: 'id = ?',
      whereArgs: [changeId],
      limit: 1,
    );

    final existingBaseVersion = existing.isEmpty
        ? null
        : existing.single['base_version'] as int?;

    final baseVersion = existingBaseVersion ?? serverVersion;
    final previousStatus = existing.isEmpty
        ? null
        : existing.single['status'] as String?;

    final values = <String, Object?>{
      'entity_type': entityType,
      'entity_id': entityId,
      'operation': 'upsert',
      'payload_json': jsonEncode(payload),
      'base_version': baseVersion,
      'queued_at_utc_ms': DateTime.now().toUtc().millisecondsSinceEpoch,
      'status': previousStatus == 'conflict' ? 'conflict' : 'pending',
    };

    if (existing.isEmpty) {
      await tx.insert('pending_changes', {
        'id': changeId,
        ...values,
      });
    } else {
      await tx.update(
        'pending_changes',
        values,
        where: 'id = ?',
        whereArgs: [changeId],
      );
    }
  }
}