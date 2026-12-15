enum StockMovementType {
  stockIn('Stock in', 'stock_in'),
  stockOut('Stock out', 'stock_out'),
  adjustment('Adjustment', 'adjustment'),
  transfer('Transfer', 'transfer');

  const StockMovementType(this.label, this.dbCode);

  final String label;
  final String dbCode;
}
