import 'package:sqflite_sqlcipher/sqflite.dart';
import '../models/report_models.dart';
import 'package:flutter/material.dart' show DateTimeRange;
import '../models/stock_movement_type.dart';

class ReportsRepository {
  ReportsRepository(this._db);
  final DatabaseExecutor _db;

  Future<List<String>> locations() async {
    final rows = await _db.query(
      'locations',
      columns: ['name'],
      orderBy: 'name',
    );
    return rows.map((row) => row['name'] as String).toList();
  }

  Future<List<CategoryValue>> categoryValues({String? location}) async {
    final locationFilter = location == null ? '' : 'WHERE locations.name = ?';
    final rows = await _db.rawQuery(
      '''
      WITH entries AS (
        SELECT product_id, to_location_id AS location_id, quantity AS change
        FROM stock_movements
        WHERE to_location_id IS NOT NULL
          AND sync_status IN ('pending', 'synced')

        UNION ALL

        SELECT product_id, from_location_id AS location_id, -quantity AS change
        FROM stock_movements
        WHERE from_location_id IS NOT NULL
          AND sync_status IN ('pending', 'synced')
      ),
      stock AS (
        SELECT entries.product_id, SUM(entries.change) AS units
        FROM entries
        JOIN locations ON locations.id = entries.location_id
        $locationFilter
        GROUP BY entries.product_id
      )
      SELECT
        COALESCE(products.category, 'Uncategorized') AS category,
        SUM(stock.units * products.price_piastres) AS value_piastres
      FROM stock
      JOIN products ON products.id = stock.product_id
      WHERE stock.units > 0
      GROUP BY category
      ORDER BY value_piastres DESC
      ''',
      [if (location != null) location],
    );

    return rows
        .map(
          (row) => CategoryValue(
            row['category'] as String,
            (row['value_piastres'] as int) / 100,
          ),
        )
        .toList();
  }

  Future<List<ProductMovementStat>> topMovers(
    DateTimeRange range, {
    String? location,
  }) async {
    final locationFilter = location == null ? '' : 'AND locations.name = ?';
    final rows = await _db.rawQuery(
      '''
      SELECT products.name AS product, SUM(stock_movements.quantity) AS quantity_out
      FROM stock_movements
      JOIN products ON products.id = stock_movements.product_id
      JOIN locations ON locations.id = stock_movements.from_location_id
      WHERE stock_movements.type = 'stock_out'
        AND stock_movements.sync_status IN ('pending', 'synced')
        AND stock_movements.occurred_at_utc_ms >= ?
        AND stock_movements.occurred_at_utc_ms < ?
        $locationFilter
      GROUP BY stock_movements.product_id
      ORDER BY quantity_out DESC
      LIMIT 10
      ''',
      [
        _startOfDay(range.start),
        _startOfNextDay(range.end),
        if (location != null) location,
      ],
    );

    return rows
        .map(
          (row) => ProductMovementStat(
            row['product'] as String,
            row['quantity_out'] as int,
          ),
        )
        .toList();
  }

  Future<List<ReportMovement>> movementHistory(
    DateTimeRange range, {
    String? location,
  }) async {
    final locationFilter = location == null
        ? ''
        : 'AND (src.name = ? OR dst.name = ?)';
    final rows = await _db.rawQuery(
      '''
      SELECT
        p.name AS product,
        p.barcode AS barcode,
        m.type AS type,
        m.quantity AS quantity,
        m.occurred_at_utc_ms AS occurred_at,
        src.name AS from_name,
        dst.name AS to_name,
        COALESCE(u.email, m.user_id) AS recorded_by,
        m.sync_status AS sync_status
      FROM stock_movements m
      JOIN products p ON p.id = m.product_id
      LEFT JOIN locations src ON src.id = m.from_location_id
      LEFT JOIN locations dst ON dst.id = m.to_location_id
      LEFT JOIN users u ON u.id = m.user_id
      WHERE m.sync_status IN ('pending', 'synced')
        AND m.occurred_at_utc_ms >= ?
        AND m.occurred_at_utc_ms < ?
        $locationFilter
      ORDER BY m.occurred_at_utc_ms DESC
      ''',
      [
        _startOfDay(range.start),
        _startOfNextDay(range.end),
        if (location != null) ...[location, location],
      ],
    );

    return rows
        .map(
          (row) => ReportMovement(
            product: row['product'] as String,
            barcode: row['barcode'] as String,
            type: StockMovementType.values.firstWhere(
              (type) => type.dbCode == row['type'],
            ),
            quantity: row['quantity'] as int,
            date: DateTime.fromMillisecondsSinceEpoch(
              row['occurred_at'] as int,
            ),
            recordedBy: row['recorded_by'] as String,
            syncStatus: row['sync_status'] as String,
            from: row['from_name'] as String?,
            to: row['to_name'] as String?,
          ),
        )
        .toList();
  }

  int _startOfDay(DateTime date) =>
      DateTime(date.year, date.month, date.day).millisecondsSinceEpoch;

  int _startOfNextDay(DateTime date) =>
      DateTime(date.year, date.month, date.day + 1).millisecondsSinceEpoch;
}
