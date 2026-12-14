import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/stock_movement_repository.dart';
import '../models/stock_movement_type.dart';
import '../resources/stock_movement_validators.dart';
import '../theme/app_spacing.dart';
import '../view_models/stock_movements_view_model.dart';

export '../models/stock_movement_type.dart';

// TEMPORARY: The report fixtures use this model until Reports reads ledger rows.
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
  const StockMovementsScreen({super.key});

  @override
  State<StockMovementsScreen> createState() => _StockMovementsScreenState();
}

class _StockMovementsScreenState extends State<StockMovementsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _quantityController = TextEditingController();
  final _quantityFocus = FocusNode();
  Future<void> _recordMovement(StockMovementsViewModel viewModel) async {
    if (viewModel.isSaving || !_formKey.currentState!.validate()) return;

    final quantity = parseMovementQuantity(_quantityController.text)!;
    final error = await viewModel.recordMovement(quantity);
    if (!mounted) return;

    if (error != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error)));
      return;
    }

    _quantityController.clear();
    _quantityFocus.unfocus();
  }

  Widget? _buildAvailableHint(StockMovementsViewModel viewModel) {
    final future = viewModel.availableStock;
    if (future == null) return null;

    return FutureBuilder<int>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Text('Checking available stock…');
        }
        if (snapshot.hasError) {
          return const Text('Could not load available stock.');
        }
        return Text(
          'Available at ${viewModel.locations[viewModel.sourceLocationId]}: ${snapshot.data}',
        );
      },
    );
  }

  Widget _buildHistory(StockMovementsViewModel viewModel) {
    return FutureBuilder<List<StockMovementRecord>>(
      future: viewModel.history,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return const Text('Could not load movement history.');
        }
        final movements = snapshot.requireData;
        if (movements.isEmpty) {
          return const Text('No movements for this product.');
        }

        final dates = MaterialLocalizations.of(context);
        return Column(
          children: movements.map((movement) {
            final type = StockMovementType.values.firstWhere(
              (type) => type.dbCode == movement.type,
            );
            return ListTile(
              title: Text('${type.label} · ${movement.quantity}'),
              subtitle: Text(
                '${_historyLocation(movement, viewModel.locations)} · '
                '${dates.formatShortDate(movement.occurredAtUtc.toLocal())}',
              ),
            );
          }).toList(),
        );
      },
    );
  }

  String _historyLocation(
    StockMovementRecord movement,
    Map<String, String> locations,
  ) {
    final from = locations[movement.fromLocationId];
    final to = locations[movement.toLocationId];

    return switch ((from, to)) {
      (final String source, final String destination) =>
        '$source → $destination',
      (final String source, null) => 'From $source',
      (null, final String destination) => 'To $destination',
      (null, null) => '',
    };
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
    required ValueChanged<T> onSelected,
    required bool enabled,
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
      onChanged: enabled
          ? (choice) {
              if (choice != null) onSelected(choice);
            }
          : null,
      validator: validator,
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<StockMovementsViewModel>();
    final theme = Theme.of(context);
    final gap = theme.extension<AppSpacing>()!.medium;

    if (!viewModel.hasInventory) {
      return Scaffold(
        appBar: AppBar(title: const Text('Stock Movements'), elevation: 10.0),
        body: const Center(child: Text('Add a product and a location first.')),
      );
    }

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
                    enabled: !viewModel.isSaving,
                    selection: viewModel.productId,
                    choices: viewModel.products.keys.toList(),
                    display: (id) => viewModel.products[id]!,
                    onSelected: viewModel.selectProduct,
                  ),
                  SizedBox(height: gap),
                  _dropdown(
                    label: 'Movement type',
                    enabled: !viewModel.isSaving,
                    selection: viewModel.type,
                    choices: StockMovementType.values,
                    display: (type) => type.label,
                    onSelected: viewModel.selectType,
                  ),
                  if (viewModel.type == StockMovementType.adjustment) ...[
                    SizedBox(height: gap),
                    _dropdown(
                      label: 'Adjustment direction',
                      enabled: !viewModel.isSaving,
                      selection: viewModel.increaseStock,
                      choices: const [true, false],
                      display: (increase) => increase ? 'Increase' : 'Decrease',
                      onSelected: viewModel.selectAdjustmentDirection,
                    ),
                  ],
                  SizedBox(height: gap),
                  _dropdown(
                    label: viewModel.type == StockMovementType.transfer
                        ? 'Source location'
                        : 'Location',
                    enabled: !viewModel.isSaving,
                    selection: viewModel.locationId,
                    choices: viewModel.locations.keys.toList(),
                    display: (id) => viewModel.locations[id]!,
                    onSelected: viewModel.selectLocation,
                  ),
                  if (viewModel.type == StockMovementType.transfer) ...[
                    SizedBox(height: gap),
                    _dropdown(
                      label: 'Destination location',
                      enabled: !viewModel.isSaving,
                      selection: viewModel.transferDestinationId,
                      choices: viewModel.locations.keys.toList(),
                      display: (id) => viewModel.locations[id]!,
                      onSelected: viewModel.selectTransferDestination,
                      validator: (location) => validateTransferDestination(
                        location,
                        source: viewModel.locationId,
                      ),
                    ),
                  ],
                  SizedBox(height: gap),
                  TextFormField(
                    controller: _quantityController,
                    focusNode: _quantityFocus,
                    enabled: !viewModel.isSaving,
                    decoration: InputDecoration(
                      labelText: 'Quantity',
                      helper: _buildAvailableHint(viewModel),
                      border: const OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                    validator: (input) => validateMovementQuantity(
                      input,
                      sourceLocation: viewModel.sourceLocationId,
                      availableStock: null,
                    ),
                  ),
                  SizedBox(height: gap),
                  ElevatedButton(
                    onPressed: viewModel.isSaving
                        ? null
                        : () => _recordMovement(viewModel),
                    child: Text(
                      viewModel.isSaving ? 'Saving...' : 'Record movement',
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: gap),
            Text('Movement history', style: theme.textTheme.titleLarge),
            _buildHistory(viewModel),
          ],
        ),
      ),
    );
  }
}
