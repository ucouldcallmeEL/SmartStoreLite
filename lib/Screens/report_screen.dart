import 'dart:io';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:smart_store_lite/models/report_models.dart';
import 'package:smart_store_lite/theme/app_spacing.dart';
import 'package:smart_store_lite/view_models/reports_view_model.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  Future<void> _pickRange(ReportsViewModel viewModel) async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: viewModel.range,
    );
    if (picked != null) viewModel.setRange(picked);
  }

  bool _exporting = false;

  Future<void> _exportCsv(ReportsViewModel viewModel) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _exporting = true);
    try {
      final movements = await viewModel.history;
      if (movements.isEmpty) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Nothing to export in this range.')),
        );
        return;
      }

      final csv = await viewModel.buildCsv();
      final folder = await getTemporaryDirectory();
      final file = File('${folder.path}/${viewModel.csvFileName}');
      await file.writeAsString(csv);

      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'text/csv')],
          subject: 'Stock movements',
        ),
      );
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text('Could not export CSV: $error')),
      );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final gap = Theme.of(context).extension<AppSpacing>()!.medium;

    final viewModel = context.watch<ReportsViewModel>();

    final filterBar = _Loaded<List<String>>(
      future: viewModel.locations,
      builder: (locations) => _ReportFilterBar(
        range: viewModel.range,
        location: viewModel.location,
        locations: locations,
        onPickRange: () => _pickRange(viewModel),
        onLocationChanged: viewModel.setLocation,
      ),
    );
    final categoryCard = _Loaded<List<CategoryValue>>(
      future: viewModel.categoryValues,
      builder: (values) => _CategoryValueCard(values: values),
    );
    final topMoversCard = _Loaded<List<ProductMovementStat>>(
      future: viewModel.topMovers,
      builder: (stats) => _TopMoversCard(stats: stats),
    );
    final historyCard = _Loaded<List<ReportMovement>>(
      future: viewModel.history,
      builder: (history) => _MovementHistoryCard(history: history),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reports'),
        elevation: 10.0,
        actions: [
          IconButton(
            tooltip: 'Export CSV',
            icon: _exporting
                ? const SizedBox.square(
                    dimension: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.download_outlined),
            onPressed: _exporting ? null : () => _exportCsv(viewModel),
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth >= 600) {
              // Tablet / landscape: charts on the left, history on the right
              return Padding(
                padding: EdgeInsets.all(gap),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    filterBar,
                    SizedBox(height: gap),
                    Expanded(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: ListView(
                              children: [
                                categoryCard,
                                SizedBox(height: gap),
                                topMoversCard,
                              ],
                            ),
                          ),
                          SizedBox(width: gap),
                          Expanded(
                            child: SingleChildScrollView(child: historyCard),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }
            // Phone: everything stacked
            return ListView(
              padding: EdgeInsets.all(gap),
              children: [
                filterBar,
                SizedBox(height: gap),
                categoryCard,
                SizedBox(height: gap),
                topMoversCard,
                SizedBox(height: gap),
                historyCard,
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ReportFilterBar extends StatelessWidget {
  const _ReportFilterBar({
    required this.range,
    required this.location,
    required this.locations,
    required this.onPickRange,
    required this.onLocationChanged,
  });

  final DateTimeRange range;
  final String? location;
  final List<String> locations;
  final VoidCallback onPickRange;
  final ValueChanged<String?> onLocationChanged;

  @override
  Widget build(BuildContext context) {
    final gap = Theme.of(context).extension<AppSpacing>()!.small;
    final dates = MaterialLocalizations.of(context);

    return Wrap(
      spacing: gap,
      runSpacing: gap,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        OutlinedButton.icon(
          onPressed: onPickRange,
          icon: const Icon(Icons.date_range_outlined),
          label: Text(
            '${dates.formatShortDate(range.start)} – '
            '${dates.formatShortDate(range.end)}',
          ),
        ),
        DropdownButton<String?>(
          value: location,
          onChanged: onLocationChanged,
          items: [
            const DropdownMenuItem(value: null, child: Text('All locations')),
            for (final l in locations)
              DropdownMenuItem(value: l, child: Text(l)),
          ],
        ),
      ],
    );
  }
}

class _CategoryValueCard extends StatelessWidget {
  const _CategoryValueCard({required this.values});

  final List<CategoryValue> values;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final spacing = theme.extension<AppSpacing>()!;
    // Colours come from the theme, so dark mode works automatically
    final palette = [
      scheme.primary,
      scheme.secondary,
      scheme.tertiary,
      scheme.error,
      scheme.primaryContainer,
      scheme.secondaryContainer,
      scheme.tertiaryContainer,
    ];

    return Card(
      child: Padding(
        padding: EdgeInsets.all(spacing.medium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Stock value by category', style: theme.textTheme.titleMedium),
            SizedBox(height: spacing.medium),
            if (values.isEmpty)
              const Text('No stock at this location.')
            else ...[
              SizedBox(
                height: 200,
                child: PieChart(
                  PieChartData(
                    sectionsSpace: 2,
                    centerSpaceRadius: 40,
                    sections: [
                      for (final (i, v) in values.indexed)
                        PieChartSectionData(
                          value: v.value,
                          color: palette[i % palette.length],
                          showTitle: false,
                          radius: 50,
                        ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: spacing.medium),
              Wrap(
                spacing: spacing.medium,
                runSpacing: spacing.small,
                children: [
                  for (final (i, v) in values.indexed)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.circle,
                          size: 12,
                          color: palette[i % palette.length],
                        ),
                        SizedBox(width: spacing.small),
                        Text(
                          '${v.category}: ${v.value.toStringAsFixed(2)}',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TopMoversCard extends StatelessWidget {
  const _TopMoversCard({required this.stats});

  final List<ProductMovementStat> stats;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final spacing = theme.extension<AppSpacing>()!;
    final max = stats.isEmpty ? 1 : stats.first.quantityOut;

    return Card(
      child: Padding(
        padding: EdgeInsets.all(spacing.medium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Fastest-moving products', style: theme.textTheme.titleMedium),
            SizedBox(height: spacing.small),
            if (stats.isEmpty)
              const Text('No stock-out movements in this range.'),
            for (final s in stats)
              Padding(
                padding: EdgeInsets.only(top: spacing.small),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            s.product,
                            style: theme.textTheme.bodyMedium,
                          ),
                        ),
                        Text(
                          '${s.quantityOut} out',
                          style: theme.textTheme.labelLarge,
                        ),
                      ],
                    ),
                    SizedBox(height: spacing.small / 2),
                    LinearProgressIndicator(value: s.quantityOut / max),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MovementHistoryCard extends StatelessWidget {
  const _MovementHistoryCard({required this.history});

  final List<ReportMovement> history;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final gap = theme.extension<AppSpacing>()!.medium;
    final dates = MaterialLocalizations.of(context);

    return Card(
      child: Padding(
        padding: EdgeInsets.all(gap),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Movement history', style: theme.textTheme.titleMedium),
            if (history.isEmpty) const Text('No movements in this range.'),
            for (final m in history)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('${m.product} · ${m.type.label} · ${m.quantity}'),
                subtitle: Text(
                  '${m.locationLabel} · ${dates.formatShortDate(m.date)}',
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Loaded<T> extends StatelessWidget {
  const _Loaded({required this.future, required this.builder});

  final Future<T> future;
  final Widget Function(T data) builder;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Text('Could not load: ${snapshot.error}');
        }
        if (!snapshot.hasData) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        return builder(snapshot.requireData);
      },
    );
  }
}
