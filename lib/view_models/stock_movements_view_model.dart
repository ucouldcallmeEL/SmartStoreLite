import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../data/stock_movement_repository.dart';
import '../data/sync/sync_worker.dart';
import '../models/stock_movement_type.dart';

typedef _MovementDraft = ({
  String productId,
  String type,
  String? from,
  String? to,
  int quantity,
});

class StockMovementsViewModel extends ChangeNotifier {
  StockMovementsViewModel({
    required StockMovementRepository repository,
    required String? userId,
    required this.products,
    required this.locations,
  }) : _repository = repository,
       _userId = userId {
    if (hasInventory) _refreshHistory();
  }

  final StockMovementRepository _repository;
  final String? _userId;
  final Map<String, String> products;
  final Map<String, String> locations;

  late String _productId = products.keys.first;
  late String _locationId = locations.keys.first;
  late String _transferDestinationId = locations.keys.last;
  StockMovementType _type = StockMovementType.stockIn;
  bool _increaseStock = true;
  bool _isSaving = false;
  bool _disposed = false;
  ({_MovementDraft draft, String id, DateTime time})? _submission;
  late Future<List<StockMovementRecord>> _history;
  Future<int>? _availableStock;

  bool get hasInventory => products.isNotEmpty && locations.isNotEmpty;
  String get productId => _productId;
  String get locationId => _locationId;
  String get transferDestinationId => _transferDestinationId;
  StockMovementType get type => _type;
  bool get increaseStock => _increaseStock;
  bool get isSaving => _isSaving;
  Future<List<StockMovementRecord>> get history => _history;
  Future<int>? get availableStock => _availableStock;

  String? get sourceLocationId => switch (_type) {
    StockMovementType.stockIn => null,
    StockMovementType.adjustment when _increaseStock => null,
    _ => _locationId,
  };

  String? get _destinationLocationId => switch (_type) {
    StockMovementType.stockOut => null,
    StockMovementType.adjustment when !_increaseStock => null,
    StockMovementType.transfer => _transferDestinationId,
    _ => _locationId,
  };

  void selectProduct(String id) {
    if (_isSaving || _productId == id) return;
    _productId = id;
    _refreshHistory();
    _refreshAvailableStock();
    notifyListeners();
  }

  void selectType(StockMovementType type) {
    if (_isSaving || _type == type) return;
    _type = type;
    _refreshAvailableStock();
    notifyListeners();
  }

  void selectAdjustmentDirection(bool increase) {
    if (_isSaving || _increaseStock == increase) return;
    _increaseStock = increase;
    _refreshAvailableStock();
    notifyListeners();
  }

  void selectLocation(String id) {
    if (_isSaving || _locationId == id) return;
    _locationId = id;
    _refreshAvailableStock();
    notifyListeners();
  }

  void selectTransferDestination(String id) {
    if (_isSaving || _transferDestinationId == id) return;
    _transferDestinationId = id;
    notifyListeners();
  }

  void _refreshHistory() {
    _history = _repository.historyForProduct(_productId);
  }

  void _refreshAvailableStock() {
    final source = sourceLocationId;
    _availableStock = source == null
        ? null
        : _repository.stockAt(productId: _productId, locationId: source);
  }

  /// Returns an error message when saving fails, or null on success.
  Future<String?> recordMovement(int quantity) async {
    if (_isSaving) return 'A movement is already being saved.';
    if (!hasInventory) return 'Add a product and a location first.';
    final userId = _userId;
    if (userId == null) return 'Sign in before recording a stock movement.';

    final draft = (
      productId: _productId,
      type: _type.dbCode,
      from: sourceLocationId,
      to: _destinationLocationId,
      quantity: quantity,
    );

    final previous = _submission;
    final submission = previous != null && previous.draft == draft
        ? previous
        : (draft: draft, id: _newMovementId(), time: DateTime.now().toUtc());
    _submission = submission;
    _isSaving = true;
    notifyListeners();

    try {
      await _repository.recordMovement(
        id: submission.id,
        productId: draft.productId,
        type: draft.type,
        fromLocationId: draft.from,
        toLocationId: draft.to,
        quantity: draft.quantity,
        userId: userId,
        occurredAt: submission.time,
      );
      SyncWorker.shared.requestSync();
      if (!_disposed) {
        _submission = null;
        _refreshHistory();
      }
      return null;
    } on StockMovementWriteException catch (error) {
      return error.message;
    } catch (_) {
      return 'Could not save the movement. Try again.';
    } finally {
      if (!_disposed) {
        _isSaving = false;
        _refreshAvailableStock();
        notifyListeners();
      }
    }
  }

  String _newMovementId() {
    final random = Random.secure();
    return base64UrlEncode(List<int>.generate(16, (_) => random.nextInt(256)));
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
