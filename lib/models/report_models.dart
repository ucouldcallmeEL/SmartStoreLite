import 'stock_movement_type.dart';

class CategoryValue {
  const CategoryValue(this.category, this.value);
  final String category;
  final double value;
}

class ProductMovementStat {
  const ProductMovementStat(this.product, this.quantityOut);
  final String product;
  final int quantityOut;
}


class ReportMovement {
  const ReportMovement({
    required this.product,
    required this.barcode,
    required this.type,
    required this.quantity,
    required this.date,
    required this.recordedBy,
    required this.syncStatus,
    this.from,
    this.to,
  });

  final String product;
  final String barcode;
  final StockMovementType type;
  final int quantity;
  final DateTime date;
  final String recordedBy;
  final String syncStatus;
  final String? from;
  final String? to;

  String get locationLabel {
    if (from != null && to != null) return '$from → $to';
    if (from != null) return 'From $from';
    if (to != null) return 'To $to';
    return '';
  }
}