// TEMPORARY FILE: Debug inventory fixtures.
// Switch the routes and stock inventory loader to DBHelper.shared.database
// before removing this file. Previously seeded SQLite rows persist on the device.

import 'package:flutter/foundation.dart';
import 'package:sqflite_sqlcipher/sqflite.dart';

import 'db_helper.dart';

const demoInventoryUserId = 'starter-staff';

Future<Database> openInventoryDatabase() async {
  final db = await DBHelper.shared.database;
  if (kDebugMode) await _seedEmptyCatalog(db);
  return db;
}

Future<void> _seedEmptyCatalog(Database db) async {
  await db.transaction((tx) async {
    final products = await tx.query('products', columns: ['id'], limit: 1);
    if (products.isNotEmpty) return;

    await tx.insert('users', {
      'id': demoInventoryUserId,
      'role': 'Staff',
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
    final store = await _findOrCreateLocation(tx, 'store1', 'Store', '123 Main St');
    final warehouse = await _findOrCreateLocation(tx, 'warehouse1', 'Warehouse', '456 Oak Ave');
    final openedAt = DateTime.now().millisecondsSinceEpoch;

    final demoProducts = [
      (
        id: 'milk',
        name: 'Milk',
        barcode: '6000000000004',
        price: 2950,
        quantity: 20,
        locationId: store,
      ),
      (
        id: 'rice',
        name: 'Rice',
        barcode: '6000000000011',
        price: 4500,
        quantity: 4,
        locationId: warehouse,
      ),
    ];

    // Temporary opening balances for development, with no pending uploads.
    for (final product in demoProducts) {
      await tx.insert('products', {
        'id': product.id,
        'name': product.name,
        'barcode': product.barcode,
        'price_piastres': product.price,
        'low_stock_threshold': 5,
      });
      await tx.insert('stock_movements', {
        'id': 'starter-opening-${product.id}',
        'product_id': product.id,
        'type': 'stock_in',
        'to_location_id': product.locationId,
        'quantity': product.quantity,
        'user_id': demoInventoryUserId,
        'occurred_at_utc_ms': openedAt,
        'sync_status': 'synced',
      });
    }
  });
}

Future<String> _findOrCreateLocation(
  Transaction tx,
  String id,
  String name,
  String address,
) async {
  final existing = await tx.rawQuery(
    'SELECT id FROM locations WHERE id = ? OR name = ? '
    'ORDER BY CASE WHEN id = ? THEN 0 ELSE 1 END LIMIT 1',
    [id, name, id],
  );
  if (existing.isNotEmpty) return existing.single['id'] as String;

  await tx.insert('locations', {'id': id, 
  'name': name,
  'address': address,
  'server_version': 0,});
  return id;
}
