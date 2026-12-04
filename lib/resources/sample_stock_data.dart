// Temporary Phase 1 sample data. Delete this file once real inventory data is connected.

import 'package:smart_store_lite/Screens/stock_movements_screen.dart';

const _milk = 'Milk';
const _rice = 'Rice';
const _store = 'Store';
const _warehouse = 'Warehouse';

const sampleStockProducts = [_milk, _rice];
const sampleStockLocations = [_store, _warehouse];

List<StockMovement> createSampleStockMovements() {
  final yesterday = DateTime.now().subtract(const Duration(days: 1));

  return [
    StockMovement(
      product: _milk,
      type: StockMovementType.stockIn,
      quantity: 20,
      to: _store,
      date: yesterday,
    ),
    StockMovement(
      product: _rice,
      type: StockMovementType.stockIn,
      quantity: 35,
      to: _warehouse,
      date: yesterday,
    ),
  ];
}
