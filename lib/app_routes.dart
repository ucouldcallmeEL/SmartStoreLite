import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'Screens/auth_screen.dart';
import 'Screens/dashboard_screen.dart';
import 'Screens/products_screen.dart';
import 'Screens/profile_screen.dart';
import 'Screens/report_screen.dart';
import 'Screens/settings_screen.dart';
import 'Screens/splash_screen.dart';
import 'Screens/stock_movements_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'data/dashboard_repository.dart';
import 'data/demo_inventory.dart';
import 'data/stock_inventory.dart';
import 'view_models/dashboard_view_model.dart';
import 'view_models/stock_movements_view_model.dart';
import 'data/reports_repository.dart';
import 'view_models/reports_view_model.dart';

final GoRouter appRouter = GoRouter(
  redirect: (context, state) async {
    final path = state.uri.path;
    final isDashboard = path == '/dashboard' || path.startsWith('/dashboard/');
    final isSignIn = path == '/sign-in';

    if (!isDashboard && !isSignIn) return null;

    final user = await FirebaseAuth.instance.authStateChanges().first;

    if (user == null && isDashboard) return '/sign-in';
    if (user != null && isSignIn) return '/dashboard';
    return null;
  },
  routes: [
    GoRoute(path: '/', builder: (context, state) => const SplashScreen()),
    GoRoute(path: '/sign-in', builder: (context, state) => const AuthScreen()),
    GoRoute(
      path: '/dashboard',
      builder: (context, state) => ChangeNotifierProvider(
        create: (_) => DashboardViewModel(
          // TEMPORARY: Use DBHelper.shared.database once the demo seed is retired.
          openInventoryDatabase().then(DashboardRepository.new),
        ),
        child: const DashboardScreen(syncStatus: DashboardSyncStatus.online),
      ),
      routes: [
        GoRoute(
          path: 'products',
          builder: (context, state) => const Productsscreen(),
        ),
        GoRoute(
          path: 'stock-movements',
          builder: (context, state) => const _StockMovementsRoute(),
        ),
        GoRoute(
          path: 'reports',
          builder: (context, state) => ChangeNotifierProvider(
            create: (_) => ReportsViewModel(
              openInventoryDatabase().then(ReportsRepository.new),
            ),
            child: const ReportScreen(),
          ),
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

class _StockMovementsRoute extends StatefulWidget {
  const _StockMovementsRoute();

  @override
  State<_StockMovementsRoute> createState() => _StockMovementsRouteState();
}

class _StockMovementsRouteState extends State<_StockMovementsRoute> {
  // TEMPORARY: Select a local SQLite user ID for debug movement writes.
  static const _localUserId = String.fromEnvironment(
    'INVENTORY_USER_ID',
    defaultValue: demoInventoryUserId,
  );
  final _inventory = loadStockInventory(
    userId: kDebugMode && _localUserId.isNotEmpty ? _localUserId : null,
  );

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<StockInventory>(
      future: _inventory,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Scaffold(
            body: Center(child: Text('Could not load stock inventory.')),
          );
        }
        final data = snapshot.data;
        if (data == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return ChangeNotifierProvider(
          create: (_) => StockMovementsViewModel(
            repository: data.repository,
            userId: data.userId,
            products: data.products,
            locations: data.locations,
          ),
          child: const StockMovementsScreen(),
        );
      },
    );
  }
}
