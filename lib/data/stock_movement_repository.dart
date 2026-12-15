import 'package:sqflite_sqlcipher/sqflite.dart';
import 'dart:convert';

class StockMovementRecord {
  const StockMovementRecord({
    required this.id,
    required this.productId,
    required this.type,
    required this.fromLocationId,
    required this.toLocationId,
    required this.quantity,
    required this.userId,
    required this.occurredAtUtc,
    required this.syncStatus,
  });

  final String id;
  final String productId;
  final String type;
  final String? fromLocationId;
  final String? toLocationId;
  final int quantity;
  final String userId;
  final DateTime occurredAtUtc;
  final String syncStatus;

  factory StockMovementRecord.fromRow(Map<String, Object?> row) {
    return StockMovementRecord(
      id: row['id'] as String,
      productId: row['product_id'] as String,
      type: row['type'] as String,
      fromLocationId: row['from_location_id'] as String?,
      toLocationId: row['to_location_id'] as String?,
      quantity: row['quantity'] as int,
      userId: row['user_id'] as String,
      occurredAtUtc: DateTime.fromMillisecondsSinceEpoch(
        row['occurred_at_utc_ms'] as int,
        isUtc: true,
      ),
      syncStatus: row['sync_status'] as String,
    );
  }
}

class StockMovementWriteException implements Exception {
  const StockMovementWriteException(this.message);

  final String message;

  @override
  String toString() => message;
}

class StockMovementRepository {
  StockMovementRepository(this._db);

  final Database _db;

  Future<List<StockMovementRecord>> historyForProduct(String productId) async {
    final rows = await _db.query(
      'stock_movements',
      where: 'product_id = ?',
      whereArgs: [productId],
      orderBy: 'occurred_at_utc_ms DESC, id DESC',
    );

    return rows.map(StockMovementRecord.fromRow).toList();
  }

  Future<int> stockAt({
    required String productId,
    required String locationId,
  }) {
    return _stockAt(_db, productId: productId, locationId: locationId);
  }


  Future<int> _stockAt(
    DatabaseExecutor executor,{
    required String productId,
    required String locationId,
  }) async {
    final rows = await executor.rawQuery(
      '''
      SELECT COALESCE(SUM(delta), 0) AS balance
      FROM (
        SELECT quantity AS delta
        FROM stock_movements
        WHERE product_id = ? AND to_location_id = ?
          AND sync_status IN ('pending', 'synced')

        UNION ALL

        SELECT -quantity AS delta
        FROM stock_movements
        WHERE product_id = ? AND from_location_id = ?
          AND sync_status IN ('pending', 'synced')
      )
      ''',
      [productId, locationId, productId, locationId],
    );

    return rows.single['balance'] as int;
  }

  Future<StockMovementRecord> recordMovement({
  required String id,
  required String productId,
  required String type,
  String? fromLocationId,
  String? toLocationId,
  required int quantity,
  required String userId,
  required DateTime occurredAt,
  }) async {
  _validateMovement(
    type: type,
    fromLocationId: fromLocationId,
    toLocationId: toLocationId,
    quantity: quantity,
  );

  final values = <String, Object?>{
    'id': id,
    'product_id': productId,
    'type': type,
    'from_location_id': fromLocationId,
    'to_location_id': toLocationId,
    'quantity': quantity,
    'user_id': userId,
    'occurred_at_utc_ms': occurredAt.millisecondsSinceEpoch,
  };

  return _db.transaction((transaction) async {
    final existing = await transaction.query(
      'stock_movements',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (existing.isNotEmpty) {
      final saved = existing.single;
      final matches = values.entries.every(
        (entry) => saved[entry.key] == entry.value,
      );

      if (!matches) {
        throw const StockMovementWriteException(
          'This movement ID already belongs to a different movement.',
        );
      }

      return StockMovementRecord.fromRow(saved);
    }

    if (fromLocationId != null) {
      final available = await _stockAt(
        transaction,
        productId: productId,
        locationId: fromLocationId,
      );

      if (quantity > available) {
        throw StockMovementWriteException(
          'Only $available units are available at the source.',
        );
      }
    }

    final row = <String, Object?>{...values, 'sync_status': 'pending'};
    await transaction.insert('stock_movements', row);
    await transaction.insert('pending_changes', {
      'id': 'stock_movement:$id',
      'entity_type': 'stock_movement',
      'entity_id': id,
      'operation': 'upsert',
      'payload_json': jsonEncode(values),
      'queued_at_utc_ms': DateTime.now().millisecondsSinceEpoch,
    });

    return StockMovementRecord.fromRow(row);
  });
}

  void _validateMovement({
    required String type,
    required String? fromLocationId,
    required String? toLocationId,
    required int quantity,
  }) {
    if (quantity <= 0) {
      throw const StockMovementWriteException(
        'Enter a positive whole-number quantity.',
      );
    }

    final hasSource = fromLocationId != null;
    final hasDestination = toLocationId != null;
    final validLocations = switch (type) {
      'stock_in' => !hasSource && hasDestination,
      'stock_out' => hasSource && !hasDestination,
      'adjustment' => hasSource != hasDestination,
      'transfer' => hasSource && hasDestination && fromLocationId != toLocationId,
      _ => throw const StockMovementWriteException('Unknown movement type.'),
    };

    if (!validLocations) {
      throw StockMovementWriteException(
        type == 'transfer'
            ? 'Choose two different locations for the transfer.'
            : 'Check the locations selected for this movement.',
      );
    }
  }

}