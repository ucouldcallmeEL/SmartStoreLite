import 'demo_inventory.dart';
import 'stock_movement_repository.dart';

typedef StockInventory = ({
  StockMovementRepository repository,
  Map<String, String> products,
  Map<String, String> locations,
  String? userId,
});

Future<StockInventory> loadStockInventory({String? userId}) async {
  // TEMPORARY: Read DBHelper.shared.database directly once real products are available.
  final db = await openInventoryDatabase();
  final products = await db.query(
    'products',
    columns: ['id', 'name'],
    orderBy: 'name',
  );
  final locations = await db.query(
    'locations',
    columns: ['id', 'name'],
    orderBy: 'name',
  );
  final localUser = userId == null
      ? null
      : await db.query(
          'users',
          columns: ['id'],
          where: 'id = ?',
          whereArgs: [userId],
          limit: 1,
        );

  return (
    repository: StockMovementRepository(db),
    products: {
      for (final row in products) row['id'] as String: row['name'] as String,
    },
    locations: {
      for (final row in locations) row['id'] as String: row['name'] as String,
    },
    userId: localUser?.isNotEmpty == true ? userId : null,
  );
}
