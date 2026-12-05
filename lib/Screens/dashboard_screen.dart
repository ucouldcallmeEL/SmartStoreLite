import 'package:flutter/material.dart';
import 'package:smart_store_lite/app_routes.dart';

import 'package:smart_store_lite/theme/app_spacing.dart';

enum DashboardSyncStatus {
  online('Online', Icons.cloud_done_outlined),
  offline('Offline', Icons.cloud_off_outlined),
  changesWaiting('Changes waiting', Icons.cloud_upload_outlined);

  const DashboardSyncStatus(this.label, this.icon);

  final String label;
  final IconData icon;
}

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.stockValue,
    required this.lowStockCount,
    required this.todaysMovementCount,
    required this.syncStatus,
  });

  final String stockValue;
  final int lowStockCount;
  final int todaysMovementCount;
  final DashboardSyncStatus syncStatus;

  @override
  Widget build(BuildContext context) {
    final gap = Theme.of(context).extension<AppSpacing>()!.medium;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        elevation: 10.0,
        actions: [
          IconButton(
            tooltip: 'Settings',
            onPressed: () =>
                Navigator.pushNamed<void>(context, AppRoutes.settings),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.all(gap),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Chip(
                avatar: Icon(syncStatus.icon),
                label: Text(syncStatus.label),
              ),
            ),
            SizedBox(height: gap),
            LayoutBuilder(
              builder: (context, constraints) {
                final availableWidth = constraints.maxWidth;
                final cardWidth = availableWidth >= 600
                    ? ((availableWidth - 2 * gap) / 3).floorToDouble()
                    : availableWidth;

                final cards = [
                  _StockSummaryCard(
                    label: 'Total stock value',
                    value: stockValue,
                  ),
                  _StockSummaryCard(
                    label: 'Low-stock products',
                    value: lowStockCount.toString(),
                  ),
                  _StockSummaryCard(
                    label: "Today's movements",
                    value: todaysMovementCount.toString(),
                  ),
                ];

                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    for (final card in cards)
                      SizedBox(width: cardWidth, child: card),
                  ],
                );
              },
            ),
            SizedBox(height: gap),
            Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                FilledButton.tonalIcon(
                  onPressed: () =>
                      Navigator.pushNamed<void>(context, AppRoutes.products),
                  icon: const Icon(Icons.inventory_2_outlined),
                  label: const Text('Products'),
                ),
                FilledButton.tonalIcon(
                  onPressed: () => Navigator.pushNamed<void>(
                    context,
                    AppRoutes.stockMovements,
                  ),
                  icon: const Icon(Icons.swap_horiz),
                  label: const Text('Stock Movements'),
                ),
                FilledButton.tonalIcon(
                  onPressed: () =>
                      Navigator.pushNamed<void>(context, AppRoutes.reports),
                  icon: const Icon(Icons.bar_chart_outlined),
                  label: const Text('Reports'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StockSummaryCard extends StatelessWidget {
  const _StockSummaryCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final gap = theme.extension<AppSpacing>()!.medium;

    return Card(
      child: Padding(
        padding: EdgeInsets.all(gap),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: theme.textTheme.titleMedium),
            Text(value, style: theme.textTheme.headlineSmall),
          ],
        ),
      ),
    );
  }
}
