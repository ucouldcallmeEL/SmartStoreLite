import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/widgets.dart';

import '../demo_inventory.dart';
import '../product_sync_service.dart';
import 'stock_movement_sync_service.dart';

class SyncWorker extends ChangeNotifier {
  SyncWorker._();

  static final shared = SyncWorker._();

  Future<void>? _inFlight;
  Timer? _debounce;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  StreamSubscription<User?>? _authSubscription;
  AppLifecycleListener? _lifecycleListener;

  Object? lastError;
  int lastConflicts = 0;
  DateTime? lastSyncedAt;

  bool get isSyncing => _inFlight != null;

  void start() {
    if (_connectivitySubscription != null) return;

    _connectivitySubscription = Connectivity().onConnectivityChanged.listen((
      results,
    ) {
      if (results.any((result) => result != ConnectivityResult.none)) {
        syncNow();
      }
    });

    _authSubscription = FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user != null) syncNow();
    });

    _lifecycleListener = AppLifecycleListener(onResume: syncNow);
  }

  void requestSync() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 2), syncNow);
  }

  Future<void> syncNow() {
    final running = _inFlight;
    if (running != null) return running;

    final task = _run();
    _inFlight = task;
    notifyListeners();

    return task.whenComplete(() {
      _inFlight = null;
      notifyListeners();
    });
  }

  Future<void> _run() async {
    if (FirebaseAuth.instance.currentUser == null) return;

    try {
      final db = await openInventoryDatabase();
      final products = await ProductSyncService(db).sync();
      final movements = await StockMovementSyncService(db).sync();

      lastConflicts = products.conflicts + movements.conflicts;
      lastSyncedAt = DateTime.now();
      lastError = null;
      debugPrint(
        'Sync done: products ${products.uploaded} up / '
        '${products.downloaded} down, movements ${movements.uploaded} up / '
        '${movements.downloaded} down, conflicts $lastConflicts',
      );
    } catch (error) {
      lastError = error;
      debugPrint('Sync failed: $error');
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _connectivitySubscription?.cancel();
    _authSubscription?.cancel();
    _lifecycleListener?.dispose();
    super.dispose();
  }
}
