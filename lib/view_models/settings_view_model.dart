import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../data/settings_repository.dart';
import '../data/settings_sync_service.dart';

class SettingsViewModel extends ChangeNotifier {
  SettingsViewModel({
    required SettingsRepository repository,
    required SettingsSyncService syncService,
  }) : _repository = repository,
       _syncService = syncService;

  final SettingsRepository _repository;
  final SettingsSyncService _syncService;

  List<Map<String, Object?>> _locations = [];
  List<Map<String, Object?>> _productThresholds = [];

  bool _isLoading = false;
  bool _isSaving = false;
  bool _isSyncing = false;
  bool _disposed = false;
  String? _syncMessage;

  List<Map<String, Object?>> get locations => _locations;
  List<Map<String, Object?>> get productThresholds => _productThresholds;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  bool get isSyncing => _isSyncing;
  String? get syncMessage => _syncMessage;

  Future<void> initialize() async {
    if (_isLoading) return;

    _isLoading = true;
    _notify();

    try {
      await _reloadLocalData();
      await _syncAndReload();
    } finally {
      _isLoading = false;
      _notify();
    }
  }

  Future<void> syncNow() async {
    if (_isSyncing || _isSaving) return;

    _isSyncing = true;
    _notify();

    try {
      await _syncAndReload();
    } finally {
      _isSyncing = false;
      _notify();
    }
  }

  Future<void> saveLocation({
    required String id,
    required String name,
    required String address,
  }) async {
    if (_isSaving) {
      throw StateError('A settings change is already being saved.');
    }

    _isSaving = true;
    _syncMessage = null;
    _notify();

    try {
      await _repository.saveLocation(
        id: id,
        name: name,
        address: address,
      );
      await _syncAndReload();
    } finally {
      _isSaving = false;
      _notify();
    }
  }

  Future<void> setLowStockThreshold({
    required String productId,
    required int threshold,
  }) async {
    if (_isSaving) {
      throw StateError('A settings change is already being saved.');
    }

    _isSaving = true;
    _syncMessage = null;
    _notify();

    try {
      await _repository.setLowStockThreshold(
        productId: productId,
        threshold: threshold,
      );
      await _syncAndReload();
    } finally {
      _isSaving = false;
      _notify();
    }
  }

  Future<void> _syncAndReload() async {
    try {
      final result = await _syncService.sync();
      _syncMessage = result.conflictCount > 0
          ? '${result.conflictCount} settings change(s) need conflict resolution.'
          : result.uploadedCount > 0
          ? 'Settings synced.'
          : null;
    } on FirebaseException catch (error) {
      _syncMessage =
          'Sync failed (${error.code}); local settings are retained.';
    }

    await _reloadLocalData();
  }

  Future<void> _reloadLocalData() async {
    _locations = await _repository.loadLocations();
    _productThresholds = await _repository.loadProductThresholds();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}