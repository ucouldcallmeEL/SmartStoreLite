import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../data/dashboard_repository.dart';
import '../view_models/dashboard_view_model.dart';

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
  const DashboardScreen({super.key, required this.syncStatus});

  final DashboardSyncStatus syncStatus;

  String _formatStockValue(BuildContext context, int piastres) {
    final absolute = piastres.abs();
    final whole = MaterialLocalizations.of(
      context,
    ).formatDecimal(absolute ~/ 100);
    final fraction = (absolute % 100).toString().padLeft(2, '0');
    return 'EGP ${piastres < 0 ? '-' : ''}$whole.$fraction';
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<DashboardViewModel>();
    final gap = Theme.of(context).extension<AppSpacing>()!.medium;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        elevation: 10.0,
        actions: [
          IconButton(
            tooltip: 'Settings',
            onPressed: () => context.go('/dashboard/settings'),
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
            FutureBuilder<DashboardSummary>(
              future: viewModel.summary,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return const Text('Could not load inventory totals.');
                }

                final summary = snapshot.requireData;
                return LayoutBuilder(
                  builder: (context, constraints) {
                    final width = constraints.maxWidth;
                    final cardWidth = width >= 600
                        ? ((width - 2 * gap) / 3).floorToDouble()
                        : width;

                    final cards = [
                      _StockSummaryCard(
                        label: 'Total stock value',
                        value: _formatStockValue(
                          context,
                          summary.stockValuePiastres,
                        ),
                      ),
                      _StockSummaryCard(
                        label: 'Low-stock products',
                        value: summary.lowStockCount.toString(),
                      ),
                      _StockSummaryCard(
                        label: "Today's movements",
                        value: summary.todaysMovementCount.toString(),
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
                );
              },
            ),
            SizedBox(height: gap),
            Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                ElevatedButton(
                  onPressed: () => context.go('/dashboard/products'),
                  child: const Text('Products'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    await context.push<void>('/dashboard/stock-movements');
                    if (context.mounted) viewModel.refresh();
                  },
                  child: const Text('Stock Movements'),
                ),
                ElevatedButton(
                  onPressed: () => context.go('/dashboard/reports'),
                  child: const Text('Reports'),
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
