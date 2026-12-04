import 'package:flutter/material.dart';

import 'Screens/ProductsScreen.dart';
import 'Screens/stock_movements_screen.dart';
import 'resources/sample_stock_data.dart';
import 'settings_screen.dart';


abstract final class AppRoutes {
  static const products = '/products';
  static const stockMovements = '/stock-movements';
  static const settings = '/settings';

  static final pages = <String,WidgetBuilder>{
    products: (_) => const Productsscreen(),
    stockMovements: (_) => StockMovementsScreen(
      products: sampleStockProducts,
      locations: sampleStockLocations,
      initialMovements: createSampleStockMovements(),
    ),
    settings: (_) => const SettingsScreen(), 
  };
}
