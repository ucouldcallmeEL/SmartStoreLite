import 'package:go_router/go_router.dart';

import 'Screens/auth_screen.dart';
import 'Screens/dashboard_screen.dart';
import 'Screens/products_screen.dart';
import 'Screens/profile_screen.dart';
import 'Screens/report_screen.dart';
import 'Screens/settings_screen.dart';
import 'Screens/splash_screen.dart';
import 'Screens/stock_movements_screen.dart';
import 'resources/sample_stock_data.dart';

final GoRouter appRouter = GoRouter(
  routes: [
    GoRoute(path: '/', builder: (context, state) => const SplashScreen()),
    GoRoute(path: '/sign-in', builder: (context, state) => const AuthScreen()),
    GoRoute(
      path: '/dashboard',
      builder: (context, state) => const DashboardScreen(
        stockValue: 'EGP 12,450.00',
        lowStockCount: 4,
        todaysMovementCount: 3,
        syncStatus: DashboardSyncStatus.online,
      ),
      routes: [
        GoRoute(
          path: 'products',
          builder: (context, state) => const Productsscreen(),
        ),
        GoRoute(
          path: 'stock-movements',
          builder: (context, state) => StockMovementsScreen(
            products: sampleStockProducts,
            locations: sampleStockLocations,
            initialMovements: createSampleStockMovements(),
          ),
        ),
        GoRoute(
          path: 'reports',
          builder: (context, state) => const ReportScreen(),
        ),
        GoRoute(
          path: 'settings',
          builder: (context, state) => const SettingsScreen(),
          routes: [
            GoRoute(
              path: 'profile',
              builder: (context, state) => const ProfileScreen(),
            ),
          ],
        ),
      ],
    ),
  ],
);
