import 'dart:convert';
import 'dart:math';

import 'package:sqflite_sqlcipher/sqflite.dart';
import 'stock_movement_repository.dart';
import 'models/product.dart';

class ProductRepository {
  final Database _db;

  ProductRepository(this._db);

  Future<List<Product>> getAllProductsWithStock() async {
    final productRows = await _db.query(
      'products',
      orderBy: 'name COLLATE NOCASE',
    );
    final locationRows = await _db.query('locations');
    final movements = StockMovementRepository(_db);
    final products = <Product>[];

    for (final row in productRows) {
      final productId = row['id'] as String;
      final stock = <String, int>{};

      for (final location in locationRows) {
        final locationId = location['id'] as String;
        final locationName = location['name'] as String;

        stock[locationName] = await movements.stockAt(
          productId: productId,
          locationId: locationId,
        );
      }

      products.add(Product.fromMap(row, stock: stock));
    }

    return products;
  }

  Future<Product> saveProduct(Product product) async {
    final id = product.id ?? _newProductId();
    final fields = product.toMap();
    fields['id'] = id;
    final operationId = _newSyncOperationId();

    await _db.transaction((tx) async {
      final existing = await tx.query(
        'products',
        columns: ['server_version', 'low_stock_threshold'],
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );

      final serverVersion = existing.isEmpty
          ? 0
          : existing.single['server_version'] as int;

      fields['low_stock_threshold'] = existing.isEmpty
          ? 0
          : existing.single['low_stock_threshold'] as int;

      if (existing.isEmpty) {
        await tx.insert('products', fields);
      } else {
        await tx.update('products', fields, where: 'id = ?', whereArgs: [id]);
      }

      await tx.insert('pending_changes', {
        'id': 'product:$id',
        'entity_type': 'product',
        'entity_id': id,
        'operation': 'upsert',
        'payload_json': jsonEncode({
          ...fields,
          '_sync_operation_id': operationId,
        }),
        'base_version': serverVersion == 0 ? null : serverVersion,
        'queued_at_utc_ms': DateTime.now().millisecondsSinceEpoch,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    });

    final locations = await _db.query(
      'locations',
      columns: ['id', 'name'],
      orderBy: 'name',
    );
    final movements = StockMovementRepository(_db);
    final stock = <String, int>{};

    for (final location in locations) {
      final locationId = location['id'] as String;
      final locationName = location['name'] as String;

      stock[locationName] = await movements.stockAt(
        productId: id,
        locationId: locationId,
      );
    }

    return Product.fromMap(fields, stock: stock);
  }

  String _newProductId() => 'product-${_newRandomToken()}';

  String _newSyncOperationId() => _newRandomToken();

  String _newRandomToken() {
    final random = Random();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    return base64UrlEncode(bytes).replaceAll('=', '');
  }

  Future<List<String>> getCategories() async {
    final rows = await _db.rawQuery('''
    SELECT DISTINCT TRIM(category) AS category
    FROM products
    WHERE category IS NOT NULL AND TRIM(category) <> ''
    ORDER BY category COLLATE NOCASE
  ''');
    return rows.map((row) => row['category'] as String).toList()..sort();
  }

  Future<List<String>> getLocations() async {
    final rows = await _db.query(
      'locations',
      columns: ['name'],
      orderBy: 'name COLLATE NOCASE',
    );

    return rows.map((row) => row['name'] as String).toList()..sort();
  }
}
