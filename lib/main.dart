import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'Screens/dashboard_screen.dart';
import 'app_routes.dart';
import 'theme/app_theme.dart';
import 'theme/theme_provider.dart';

void main() {
  runApp(
    ChangeNotifierProvider(
      create: (_) => ThemeProvider()..loadTheme(),
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeProvider.themeMode,
      home: const DashboardScreen(
        stockValue: 'EGP 12,450.00',
        lowStockCount: 4,
        todaysMovementCount: 3,
        syncStatus: DashboardSyncStatus.changesWaiting,
      ),
      routes: AppRoutes.pages,
    );
  }
}
