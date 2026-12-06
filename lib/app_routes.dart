import 'package:flutter/material.dart';

import 'Screens/products_screen.dart';
import 'Screens/report_screen.dart';
import 'Screens/dashboard_Screen.dart';
import 'Screens/stock_movements_screen.dart';
import 'resources/sample_stock_data.dart';
import 'Screens/settings_Screen.dart';

abstract final class AppRoutes {
  static const dashboard = '/dashboard';
  static const products = '/products';
  static const stockMovements = '/stock-movements';
  static const settings = '/settings';
  static const reports = '/reports';

  static final pages = <String, WidgetBuilder>{
    dashboard: (_) => const DashboardScreen(
      stockValue: 'EGP 12,450.00',
      lowStockCount: 4,
      todaysMovementCount: 3,
      syncStatus: DashboardSyncStatus.changesWaiting,
    ),
    products: (_) => const Productsscreen(),
    stockMovements: (_) => StockMovementsScreen(
      products: sampleStockProducts,
      locations: sampleStockLocations,
      initialMovements: createSampleStockMovements(),
    ),
    settings: (_) => const SettingsScreen(),
    reports: (_) => const ReportScreen(),
  };
}
