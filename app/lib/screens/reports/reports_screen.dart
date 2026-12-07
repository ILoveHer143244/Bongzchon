import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/enums.dart';
import '../../providers/order_provider.dart';
import '../../services/report_service.dart';
import '../../utils/formatters.dart';
import '../../widgets/choice_chips.dart';
import '../../widgets/section_card.dart';
import '../../widgets/stat_tile.dart';

enum _Period {
  today('Today'),
  week('This week'),
  month('This month'),
  year('This year'),
  all('All time');

  const _Period(this.label);
  final String label;

  /// [from, to) for this period.
  (DateTime?, DateTime?) range(DateTime now) {
    final start = DateTime(now.year, now.month, now.day);
    return switch (this) {
      today => (start, start.add(const Duration(days: 1))),
      // Week starts on Monday.
      week => (
          start.subtract(Duration(days: start.weekday - 1)),
          start
              .subtract(Duration(days: start.weekday - 1))
              .add(const Duration(days: 7)),
        ),
      month => (
          DateTime(now.year, now.month),
          DateTime(now.year, now.month + 1),
        ),
      year => (DateTime(now.year), DateTime(now.year + 1)),
      all => (null, null),
    };
  }
}

/// Sales and totals.
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final _service = ReportService();
  _Period _period = _Period.month;
  Future<ReportSummary>? _future;
  int _loadedRevision = -1;

  void _load() {
    final (from, to) = _period.range(DateTime.now());
    setState(() {
      _future = _service.summary(from: from, to: to);
    });
  }

  @override
  Widget build(BuildContext context) {
    final revision = context.watch<OrderProvider>().revision;
    if (revision != _loadedRevision) {
      _loadedRevision = revision;
      WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Reports')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 32),
        children: [
          ChoiceChips<_Period>(
            options: [
              for (final p in _Period.values) ChoiceOption(p, p.label),
            ],
            value: _period,
            onChanged: (p) {
              _period = p;
              _load();
            },
          ),
          const SizedBox(height: 8),
          FutureBuilder<ReportSummary>(
            future: _future,
            builder: (context, snap) {
              if (snap.hasError) {
                return Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('Could not load the report: ${snap.error}'),
                );
              }
              if (!snap.hasData) {
                return const Padding(
                  padding: EdgeInsets.all(48),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              return _ReportBody(summary: snap.data!);
            },
          ),
        ],
      ),
    );
  }
}

class _ReportBody extends StatelessWidget {
  const _ReportBody({required this.summary});
  final ReportSummary summary;

  @override
  Widget build(BuildContext context) {
    final s = summary;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            StatTile(
                label: 'Sales (done orders)',
                value: Fmt.money(s.sales),
                icon: Icons.attach_money),
            StatTile(
                label: 'Payments received',
                value: Fmt.money(s.paymentsReceived),
                icon: Icons.payments),
            StatTile(
                label: 'Orders done',
                value: '${s.ordersDone}',
                icon: Icons.done_all),
            StatTile(
                label: 'Lechon cooked',
                value: '${s.lechonCount}',
                icon: Icons.restaurant),
          ],
        ),
        const SizedBox(height: 12),
        SectionCard(
          title: 'Orders',
          icon: Icons.receipt_long,
          child: Column(
            children: [
              InfoRow(label: 'Delivery', value: '${s.deliveries}'),
              InfoRow(label: 'Pick-up', value: '${s.pickups}'),
              InfoRow(label: 'Pig from us', value: '${s.ourPigs}'),
              InfoRow(label: "Customer's own pig", value: '${s.ownPigs}'),
              InfoRow(label: 'Cancelled', value: '${s.ordersCancelled}'),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          title: 'Food packages',
          icon: Icons.lunch_dining,
          child: s.packages.isEmpty
              ? const Text('None sold in this period.')
              : Column(
                  children: [
                    for (final e in s.packages.entries)
                      InfoRow(
                          label: '${Fmt.money(e.key)} package',
                          value: '× ${e.value}'),
                  ],
                ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          title: 'Desserts',
          icon: Icons.cake,
          child: s.desserts.isEmpty
              ? const Text('None sold in this period.')
              : Column(
                  children: [
                    for (final d in Dessert.values)
                      if ((s.desserts[d] ?? 0) > 0)
                        InfoRow(label: d.label, value: '× ${s.desserts[d]}'),
                  ],
                ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          title: 'Lamang-loob',
          icon: Icons.soup_kitchen,
          child: Column(
            children: [
              for (final o in OrganStyle.values)
                InfoRow(label: o.label, value: '${s.organs[o] ?? 0}'),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          title: 'Unpaid balances (all orders)',
          icon: Icons.warning_amber_rounded,
          child: Column(
            children: [
              InfoRow(label: 'Orders with balance', value: '${s.unpaidOrders}'),
              InfoRow(
                label: 'Total unpaid',
                value: Fmt.money(s.unpaidTotal),
                bold: true,
                valueColor:
                    s.unpaidTotal > 0 ? theme.colorScheme.error : null,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
