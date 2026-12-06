import 'package:flutter/material.dart';
import 'package:smart_store_lite/Screens/stock_movements_screen.dart';
import 'package:smart_store_lite/models/report_models.dart';
import 'package:smart_store_lite/resources/products.dart';

final List<StockMovement> sampleReportMovements = () {
  final now = DateTime.now();
  DateTime daysAgo(int d) => now.subtract(Duration(days: d));
  return [
    StockMovement(
      product: 'Whole Milk (1 L)',
      type: StockMovementType.stockOut,
      quantity: 14,
      from: 'Store',
      date: daysAgo(1),
    ),
    StockMovement(
      product: 'Sparkling Water (1.5 L)',
      type: StockMovementType.stockOut,
      quantity: 20,
      from: 'Store',
      date: daysAgo(2),
    ),
    StockMovement(
      product: 'Potato Chips',
      type: StockMovementType.stockOut,
      quantity: 9,
      from: 'Store',
      date: daysAgo(3),
    ),
    StockMovement(
      product: 'Red Apples (1 kg)',
      type: StockMovementType.stockIn,
      quantity: 30,
      to: 'Warehouse',
      date: daysAgo(4),
    ),
    StockMovement(
      product: 'Red Apples (1 kg)',
      type: StockMovementType.transfer,
      quantity: 10,
      from: 'Warehouse',
      to: 'Store',
      date: daysAgo(5),
    ),
    StockMovement(
      product: 'Whole Grain Bread',
      type: StockMovementType.stockOut,
      quantity: 6,
      from: 'Store',
      date: daysAgo(6),
    ),
    StockMovement(
      product: 'Whole Milk (1 L)',
      type: StockMovementType.stockOut,
      quantity: 8,
      from: 'Store',
      date: daysAgo(10),
    ),
    StockMovement(
      product: 'Penne Pasta (500 g)',
      type: StockMovementType.stockOut,
      quantity: 5,
      from: 'Warehouse',
      date: daysAgo(15),
    ),
    StockMovement(
      product: 'Bananas (1 kg)',
      type: StockMovementType.adjustment,
      quantity: 3,
      from: 'Store',
      date: daysAgo(20),
    ),
    StockMovement(
      product: 'Cheddar Cheese (200 g)',
      type: StockMovementType.stockOut,
      quantity: 4,
      from: 'Store',
      date: daysAgo(40),
    ), // outside default 30-day range
  ];
}();

List<CategoryValue> sampleCategoryValues({String? location}) {
  final totals = <String, double>{};
  for (final p in Products.products) {
    final qty = location == null
        ? p.stock.values.fold(0, (a, b) => a + b)
        : p.stock[location] ?? 0;
    totals.update(
      p.category,
      (v) => v + qty * p.price,
      ifAbsent: () => qty * p.price,
    );
  }
  return [
    for (final e in totals.entries)
      if (e.value > 0) CategoryValue(e.key, e.value),
  ];
}

List<StockMovement> sampleMovementHistory(
  DateTimeRange range, {
  String? location,
}) {
  final end = range.end.add(
    const Duration(days: 1),
  ); // include the whole last day
  return sampleReportMovements
      .where((m) => !m.date.isBefore(range.start) && m.date.isBefore(end))
      .where((m) => location == null || m.from == location || m.to == location)
      .toList()
    ..sort((a, b) => b.date.compareTo(a.date));
}

List<ProductMovementStat> sampleTopMovers(
  DateTimeRange range, {
  String? location,
}) {
  final totals = <String, int>{};
  for (final m in sampleMovementHistory(range, location: location)) {
    if (m.type != StockMovementType.stockOut) continue;
    totals.update(m.product, (v) => v + m.quantity, ifAbsent: () => m.quantity);
  }
  final stats = [
    for (final e in totals.entries) ProductMovementStat(e.key, e.value),
  ]..sort((a, b) => b.quantityOut.compareTo(a.quantityOut));
  return stats.take(10).toList();
}
