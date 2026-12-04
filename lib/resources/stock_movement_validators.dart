int? parseMovementQuantity(String? input) {
  return int.tryParse(input?.trim() ?? '', radix: 10);
}

String? validateMovementQuantity(
  String? input, {
  required String? sourceLocation,
  required int? availableStock,
}) {
  final quantity = parseMovementQuantity(input);
  if (quantity == null || quantity <= 0) {
    return 'Enter a positive whole number.';
  }

  if (sourceLocation != null &&
      availableStock != null &&
      quantity > availableStock) {
    return 'Quantity exceeds the stock at $sourceLocation.';
  }

  return null;
}

String? validateTransferDestination(
  String? destination, {
  required String source,
}) {
  return destination == source ? 'Choose a different destination.' : null;
}
