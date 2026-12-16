import 'package:flutter/material.dart';

import '../data/reports_repository.dart';
import '../models/report_models.dart';

class ReportsViewModel extends ChangeNotifier {
  ReportsViewModel(this._repository);

  final Future<ReportsRepository> _repository;

  DateTimeRange _range = DateTimeRange(
    start: DateTime.now().subtract(const Duration(days: 30)),
    end: DateTime.now(),
  );
  String? _location;

  late final Future<List<String>> _locations = _loadLocations();
  late Future<List<CategoryValue>> _categoryValues = _loadCategoryValues();
  late Future<List<ProductMovementStat>> _topMovers = _loadTopMovers();
  late Future<List<ReportMovement>> _history = _loadHistory();

  DateTimeRange get range => _range;
  String? get location => _location;
  Future<List<String>> get locations => _locations;
  Future<List<CategoryValue>> get categoryValues => _categoryValues;
  Future<List<ProductMovementStat>> get topMovers => _topMovers;
  Future<List<ReportMovement>> get history => _history;

  void setRange(DateTimeRange range) {
    _range = range;
    _topMovers = _loadTopMovers();
    _history = _loadHistory();
    notifyListeners();
  }

  void setLocation(String? location) {
    _location = location;
    _categoryValues = _loadCategoryValues();
    _topMovers = _loadTopMovers();
    _history = _loadHistory();
    notifyListeners();
  }

  Future<List<String>> _loadLocations() async {
    final repository = await _repository;
    return repository.locations();
  }

  Future<List<CategoryValue>> _loadCategoryValues() async {
    final repository = await _repository;
    return repository.categoryValues(location: _location);
  }

  Future<List<ProductMovementStat>> _loadTopMovers() async {
    final repository = await _repository;
    return repository.topMovers(_range, location: _location);
  }

  Future<List<ReportMovement>> _loadHistory() async {
    final repository = await _repository;
    return repository.movementHistory(_range, location: _location);
  }

  /// Builds the CSV for exactly the movements the history card shows.
  Future<String> buildCsv() async {
    final movements = await _history;
    final buffer = StringBuffer();

    // Byte-order mark so Excel reads the file as UTF-8 (Arabic names).
    buffer.write('﻿');
    buffer.writeln(
      _csvRow([
        'Date',
        'Time',
        'Product',
        'Barcode',
        'Type',
        'Quantity',
        'From',
        'To',
        'Recorded by',
        'Sync status',
      ]),
    );

    for (final m in movements) {
      buffer.writeln(
        _csvRow([
          _formatDate(m.date),
          _formatTime(m.date),
          m.product,
          m.barcode,
          m.type.label,
          '${m.quantity}',
          m.from ?? '',
          m.to ?? '',
          m.recordedBy,
          m.syncStatus,
        ]),
      );
    }

    return buffer.toString();
  }

  String get csvFileName {
    final place =
        _location?.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_') ??
        'all_locations';
    return 'movements_${_formatDate(_range.start)}_to_'
        '${_formatDate(_range.end)}_$place.csv';
  }

  String _csvRow(List<String> fields) => fields.map(_csvField).join(',');

  String _csvField(String value) {
    // Cells starting with these are run as formulas by spreadsheet apps.
    final safe = value.startsWith(RegExp(r'[=+\-@]')) ? "'$value" : value;
    if (safe.contains(RegExp(r'[",\n\r]'))) {
      return '"${safe.replaceAll('"', '""')}"';
    }
    return safe;
  }

  String _twoDigits(int n) => n.toString().padLeft(2, '0');

  String _formatDate(DateTime d) =>
      '${d.year}-${_twoDigits(d.month)}-${_twoDigits(d.day)}';

  String _formatTime(DateTime d) =>
      '${_twoDigits(d.hour)}:${_twoDigits(d.minute)}';
}
