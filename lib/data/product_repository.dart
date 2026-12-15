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

    await _db.transaction((tx) async {
      final existing = await tx.query(
        'products',
        columns: ['server_version'],
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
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
        'payload_json': jsonEncode(fields),
        'base_version': existing.isEmpty
            ? null
            : existing.single['server_version'] as int,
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

  String _newProductId() {
    final random = Random();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    return 'product-${base64UrlEncode(bytes)}';
  }
}
