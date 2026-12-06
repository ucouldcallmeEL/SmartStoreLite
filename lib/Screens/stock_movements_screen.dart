import 'package:flutter/material.dart';

import 'package:smart_store_lite/resources/stock_movement_validators.dart';
import 'package:smart_store_lite/theme/app_spacing.dart';

enum StockMovementType {
  stockIn('Stock in'),
  stockOut('Stock out'),
  adjustment('Adjustment'),
  transfer('Transfer');

  const StockMovementType(this.label);

  final String label;
}

class StockMovement {
  const StockMovement({
    required this.product,
    required this.type,
    required this.quantity,
    required this.date,
    this.from,
    this.to,
  });

  final String product;
  final StockMovementType type;
  final int quantity;
  final DateTime date;
  final String? from;
  final String? to;

  String get locationLabel {
    if (from != null && to != null) return '$from → $to';
    if (from != null) return 'From $from';
    if (to != null) return 'To $to';
    return '';
  }
}

class StockMovementsScreen extends StatefulWidget {
  const StockMovementsScreen({
    super.key,
    required this.products,
    required this.locations,
    required this.initialMovements,
  });

  final List<String> products;
  final List<String> locations;
  final List<StockMovement> initialMovements;

  @override
  State<StockMovementsScreen> createState() => _StockMovementsScreenState();
}

class _StockMovementsScreenState extends State<StockMovementsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _quantityController = TextEditingController();
  final _quantityFocus = FocusNode();
  late final _movements = [...widget.initialMovements];

  late String _product = widget.products.first;
  StockMovementType _type = StockMovementType.stockIn;
  late String _location = widget.locations.first;
  late String _transferDestination = widget.locations.last;
  bool _increaseStock = true;

  String? get _source {
    if (_type == StockMovementType.stockIn ||
        (_type == StockMovementType.adjustment && _increaseStock)) {
      return null;
    }
    return _location;
  }

  String? get _destination {
    if (_type == StockMovementType.stockOut ||
        (_type == StockMovementType.adjustment && !_increaseStock)) {
      return null;
    }
    if (_type == StockMovementType.transfer) return _transferDestination;
    return _location;
  }

  int _stockAt(String location) {
    var stock = 0;
    for (final movement in _movements) {
      if (movement.product != _product) continue;
      if (movement.to == location) stock += movement.quantity;
      if (movement.from == location) stock -= movement.quantity;
    }
    return stock;
  }

  void _recordMovement() {
    if (!_formKey.currentState!.validate()) return;

    final movement = StockMovement(
      product: _product,
      type: _type,
      quantity: parseMovementQuantity(_quantityController.text)!,
      date: DateTime.now(),
      from: _source,
      to: _destination,
    );

    setState(() => _movements.insert(0, movement));
    _quantityController.clear();
    _quantityFocus.unfocus();
  }

  @override
  void dispose() {
    _quantityController.dispose();
    _quantityFocus.dispose();
    super.dispose();
  }

  DropdownButtonFormField<T> _dropdown<T>({
    required String label,
    required T selection,
    required List<T> choices,
    required String Function(T) display,
    required void Function(T) onSelected,
    String? Function(T?)? validator,
  }) {
    return DropdownButtonFormField<T>(
      key: ValueKey(label),
      initialValue: selection,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      items: [
        for (final choice in choices)
          DropdownMenuItem(value: choice, child: Text(display(choice))),
      ],
      onChanged: (choice) {
        if (choice != null) setState(() => onSelected(choice));
      },
      validator: validator,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final gap = theme.extension<AppSpacing>()!.medium;
    final history = _movements.where(
      (movement) => movement.product == _product,
    );
    final source = _source;
    final availableStock = source == null ? null : _stockAt(source);

    return Scaffold(
      appBar: AppBar(title: const Text('Stock Movements'), elevation: 10.0),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.all(gap),
          children: [
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _dropdown(
                    label: 'Product',
                    selection: _product,
                    choices: widget.products,
                    display: (product) => product,
                    onSelected: (product) => _product = product,
                  ),
                  SizedBox(height: gap),
                  _dropdown(
                    label: 'Movement type',
                    selection: _type,
                    choices: StockMovementType.values,
                    display: (type) => type.label,
                    onSelected: (type) => _type = type,
                  ),
                  if (_type == StockMovementType.adjustment) ...[
                    SizedBox(height: gap),
                    _dropdown(
                      label: 'Adjustment direction',
                      selection: _increaseStock,
                      choices: const [true, false],
                      display: (increase) => increase ? 'Increase' : 'Decrease',
                      onSelected: (increase) => _increaseStock = increase,
                    ),
                  ],
                  SizedBox(height: gap),
                  _dropdown(
                    label: _type == StockMovementType.transfer
                        ? 'Source location'
                        : 'Location',
                    selection: _location,
                    choices: widget.locations,
                    display: (location) => location,
                    onSelected: (location) => _location = location,
                  ),
                  if (_type == StockMovementType.transfer) ...[
                    SizedBox(height: gap),
                    _dropdown(
                      label: 'Destination location',
                      selection: _transferDestination,
                      choices: widget.locations,
                      display: (location) => location,
                      onSelected: (location) => _transferDestination = location,
                      validator: (location) => validateTransferDestination(
                        location,
                        source: _location,
                      ),
                    ),
                  ],
                  SizedBox(height: gap),
                  TextFormField(
                    controller: _quantityController,
                    focusNode: _quantityFocus,
                    decoration: InputDecoration(
                      labelText: 'Quantity',
                      helperText: source == null
                          ? null
                          : 'Available at $source: $availableStock',
                      border: const OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                    validator: (input) => validateMovementQuantity(
                      input,
                      sourceLocation: source,
                      availableStock: availableStock,
                    ),
                  ),
                  SizedBox(height: gap),
                  ElevatedButton(
                    onPressed: _recordMovement,
                    child: const Text('Record movement'),
                  ),
                ],
              ),
            ),
            SizedBox(height: gap),
            Text('Movement history', style: theme.textTheme.titleLarge),
            if (history.isEmpty) const Text('No movements for this product.'),
            for (final movement in history)
              ListTile(
                title: Text('${movement.type.label} · ${movement.quantity}'),
                subtitle: Text(
                  '${movement.locationLabel} · '
                  '${movement.date.day}/${movement.date.month}/'
                  '${movement.date.year}',
                ),
              ),
          ],
        ),
      ),
    );
  }
}
