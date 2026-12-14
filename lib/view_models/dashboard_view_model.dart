import 'package:flutter/foundation.dart';

import '../data/dashboard_repository.dart';

class DashboardViewModel extends ChangeNotifier {
  DashboardViewModel(this._repository);

  final Future<DashboardRepository> _repository;
  late Future<DashboardSummary> _summary = _loadSummary();

  Future<DashboardSummary> get summary => _summary;

  Future<DashboardSummary> _loadSummary() async {
    final repository = await _repository;
    return repository.loadSummary();
  }

  void refresh() {
    _summary = _loadSummary();
    notifyListeners();
  }
}
