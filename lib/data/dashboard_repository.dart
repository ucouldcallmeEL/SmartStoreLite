import 'package:sqflite_sqlcipher/sqflite.dart';

class DashboardSummary {
  const DashboardSummary({
    required this.stockValuePiastres,
    required this.lowStockCount,
    required this.todaysMovementCount,
  });

  final int stockValuePiastres;
  final int lowStockCount;
  final int todaysMovementCount;
}

class DashboardRepository {
  DashboardRepository(this._db);

  final DatabaseExecutor _db;

  Future<DashboardSummary> loadSummary({DateTime? now}) async {
    final localNow = (now ?? DateTime.now()).toLocal();
    final startOfToday = DateTime(localNow.year, localNow.month, localNow.day);
    final startOfTomorrow = DateTime(
      localNow.year,
      localNow.month,
      localNow.day + 1,
    );

    final rows = await _db.rawQuery(
      '''
      WITH balances AS (
        SELECT product_id,
          SUM(
            CASE WHEN to_location_id IS NOT NULL THEN quantity ELSE 0 END
            - CASE WHEN from_location_id IS NOT NULL THEN quantity ELSE 0 END
          ) AS units
        FROM stock_movements
        WHERE sync_status IN ('pending', 'synced')
        GROUP BY product_id
      ),
      inventory AS (
        SELECT products.price_piastres, products.low_stock_threshold,
          COALESCE(balances.units, 0) AS units
        FROM products
        LEFT JOIN balances ON balances.product_id = products.id
      )
      SELECT
        COALESCE(SUM(units * price_piastres), 0) AS stock_value_piastres,
        COUNT(CASE WHEN units < low_stock_threshold THEN 1 END) AS low_stock_count,
        (
          SELECT COUNT(*) FROM stock_movements
          WHERE occurred_at_utc_ms >= ? AND occurred_at_utc_ms < ?
        ) AS movements_today
      FROM inventory
      ''',
      [
        startOfToday.millisecondsSinceEpoch,
        startOfTomorrow.millisecondsSinceEpoch,
      ],
    );

    final row = rows.single;
    return DashboardSummary(
      stockValuePiastres: row['stock_value_piastres'] as int,
      lowStockCount: row['low_stock_count'] as int,
      todaysMovementCount: row['movements_today'] as int,
    );
  }
}
