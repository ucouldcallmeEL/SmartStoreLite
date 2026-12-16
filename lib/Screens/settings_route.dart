import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:smart_store_lite/view_models/settings_view_model.dart';
import 'package:sqflite_sqlcipher/sqflite.dart';

import '../data/demo_inventory.dart';
import '../data/settings_repository.dart';
import '../data/settings_sync_service.dart';
import '../view_models/settings_view_model.dart';
import 'settings_screen.dart';

class SettingsRoute extends StatefulWidget {
  const SettingsRoute({super.key});

  @override
  State<SettingsRoute> createState() => _SettingsRouteState();
}

class _SettingsRouteState extends State<SettingsRoute> {
  late final Future<Database> _database = openInventoryDatabase();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Database>(
      future: _database,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Scaffold(
            body: Center(child: Text('Could not open the local database.')),
          );
        }

        final database = snapshot.data;
        if (database == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        return ChangeNotifierProvider(
          create: (_) => SettingsViewModel(
            repository: SettingsRepository(database),
            syncService: SettingsSyncService(database: database),
          ),
          child: const SettingsScreen(),
        );
      },
    );
  }
}