import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../config/app_theme.dart';
import '../../models/cooking_timer.dart';
import '../../models/enums.dart';
import '../../models/order.dart';
import '../../models/payment.dart';
import '../../models/pig_delivery.dart';
import '../../providers/order_provider.dart';
import '../../providers/pig_provider.dart';
import '../../providers/timer_provider.dart';
import '../../utils/contact_actions.dart';
import '../../utils/formatters.dart';
import '../../utils/validators.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/section_card.dart';
import '../../widgets/status_badge.dart';
import '../../widgets/ticker_builder.dart';
import '../pigs/pig_delivery_form_screen.dart';
import '../timers/timer_form_screen.dart';
import 'order_form_screen.dart';

class OrderDetailScreen extends StatefulWidget {
  const OrderDetailScreen({super.key, required this.orderId});
  final int orderId;

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  Order? _order;
  List<Payment> _payments = [];
  bool _loading = true;
  int _loadedRevision = -1;

  Future<void> _load() async {
    final provider = context.read<OrderProvider>();
    final o = await provider.fetch(widget.orderId);
    final pays =
        o == null ? <Payment>[] : await provider.paymentsFor(widget.orderId);
    if (!mounted) return;
    setState(() {
      _order = o;
      _payments = pays;
      _loading = false;
    });
  }

  OrderProvider get _orders => context.read<OrderProvider>();

  // ------------------------------------------------------------ actions

  Future<void> _advance(Order o) async {
    final next = o.status.next;
    if (next == null) return;
    if (next == OrderStatus.done) return _markDone(o);
    await _orders.setStatus(o, next);
    if (!mounted) return;
    if (next == OrderStatus.cooking) {
      final timer = await showConfirmDialog(
        context,
        title: 'Start a cooking timer?',
        message: 'Set a timer so you get an alarm when the lechon is done.',
        confirmLabel: 'Set timer',
        cancelLabel: 'Not now',
      );
      if (timer && mounted) _startTimer(o);
    }
  }

  Future<void> _markDone(Order o) async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showConfirmDialog(
      context,
      title: 'Mark as done?',
      message: o.balance > 0
          ? 'There is still an unpaid balance of ${Fmt.money(o.balance)}.\n\n'
              'Move this order to History anyway?'
          : 'This order will be moved to History.',
      confirmLabel: 'Done',
    );
    if (!ok) return;
    await _orders.setStatus(o, OrderStatus.done);
    if (!mounted) return;
    Navigator.pop(context);
    messenger.showSnackBar(SnackBar(
        content: Text('${o.customerName}\'s order moved to History')));
  }

  Future<void> _cancel(Order o) async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showConfirmDialog(
      context,
      title: 'Cancel this order?',
      message: 'It will be moved to History as cancelled.',
      confirmLabel: 'Cancel order',
      cancelLabel: 'Keep order',
      destructive: true,
    );
    if (!ok) return;
    await _orders.setStatus(o, OrderStatus.cancelled);
    if (!mounted) return;
    Navigator.pop(context);
    messenger.showSnackBar(const SnackBar(content: Text('Order cancelled')));
  }

  Future<void> _restore(Order o) async {
    await _orders.setStatus(o, OrderStatus.pending);
    if (mounted) showSnack(context, 'Order is active again');
  }

  Future<void> _delete(Order o) async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showConfirmDialog(
      context,
      title: 'Delete this order?',
      message: 'The order and its payments will be erased. '
          'This cannot be undone.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok) return;
    await _orders.delete(o);
    if (!mounted) return;
    Navigator.pop(context);
    messenger.showSnackBar(const SnackBar(content: Text('Order deleted')));
  }

  Future<void> _addPayment(Order o, {bool full = false}) async {
    final orders = _orders;
    double amount = o.balance;
    String note = '';
    if (!full) {
      final result = await _askPayment(o.balance);
      if (result == null) return;
      (amount, note) = result;
    }
    if (amount <= 0) return;
    await orders.addPayment(Payment(
      orderId: o.id!,
      amount: amount,
      paidAt: DateTime.now(),
      note: full && note.isEmpty ? 'Full payment' : note,
    ));
    if (mounted) showSnack(context, 'Payment of ${Fmt.money(amount)} added');
  }

  Future<(double, String)?> _askPayment(double suggested) {
    final amount = TextEditingController(text: Fmt.input(suggested));
    final note = TextEditingController();
    final formKey = GlobalKey<FormState>();
    return showDialog<(double, String)>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add payment'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: amount,
                autofocus: true,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[\d.,]')),
                ],
                decoration: const InputDecoration(
                  labelText: 'Amount',
                  prefixText: '₱ ',
                ),
                validator: (v) {
                  final err = Validators.money(v, required: true);
                  if (err != null) return err;
                  return Validators.parseMoney(v) <= 0
                      ? 'Enter more than 0'
                      : null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: note,
                decoration: const InputDecoration(
                  labelText: 'Note (optional)',
                  hintText: 'e.g. GCash, cash',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              Navigator.pop(
                  context, (Validators.parseMoney(amount.text), note.text));
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  Future<void> _deletePayment(Payment p) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Remove payment?',
      message: 'Remove the ${Fmt.money(p.amount)} payment from '
          '${Fmt.dateTime(p.paidAt)}?',
      confirmLabel: 'Remove',
      destructive: true,
    );
    if (ok) await _orders.deletePayment(p);
  }

  void _recordPig(Order o, [PigDelivery? existing]) => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PigDeliveryFormScreen(order: o, delivery: existing),
        ),
      );

  void _startTimer(Order o) => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => TimerFormScreen(order: o)),
      );

  // ------------------------------------------------------------ build

  @override
  Widget build(BuildContext context) {
    final revision = context.watch<OrderProvider>().revision;
    if (revision != _loadedRevision) {
      _loadedRevision = revision;
      WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    }
    final pigs = context.watch<PigProvider>().forOrder(widget.orderId);
    final timers = context.watch<TimerProvider>().forOrder(widget.orderId);
    final o = _order;

    if (o == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Order')),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : const EmptyState(
                icon: Icons.search_off, title: 'This order no longer exists'),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Order #${o.id}'),
        actions: [
          if (o.isActive)
            IconButton(
              tooltip: 'Edit',
              icon: const Icon(Icons.edit),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => OrderFormScreen(order: o)),
              ),
            ),
          PopupMenuButton<String>(
            onSelected: (v) => switch (v) {
              'cancel' => _cancel(o),
              'restore' => _restore(o),
              'delete' => _delete(o),
              _ => null,
            },
            itemBuilder: (_) => [
              if (o.isActive)
                const PopupMenuItem(
                    value: 'cancel', child: Text('Cancel order')),
              if (!o.isActive)
                const PopupMenuItem(
                    value: 'restore', child: Text('Move back to active')),
              const PopupMenuItem(value: 'delete', child: Text('Delete')),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 32),
        children: [
          _header(o),
          const SizedBox(height: 12),
          _statusSection(o),
          const SizedBox(height: 12),
          _lechonSection(o, pigs),
          const SizedBox(height: 12),
          _billSection(o),
          const SizedBox(height: 12),
          _timerSection(o, timers),
          if (o.notes.isNotEmpty) ...[
            const SizedBox(height: 12),
            SectionCard(
              title: 'Notes',
              icon: Icons.notes,
              child: Text(o.notes,
                  style: Theme.of(context).textTheme.bodyLarge),
            ),
          ],
          const SizedBox(height: 16),
          Text(
            'Order taken ${Fmt.dateTime(o.createdAt)}'
            '${o.completedAt != null ? '\n${o.status.label} ${Fmt.dateTime(o.completedAt!)}' : ''}',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _header(Order o) {
    final theme = Theme.of(context);
    final late = o.isOverdue;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(o.customerName,
                      style: theme.textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800)),
                ),
                StatusBadge.order(o.status),
              ],
            ),
            if (o.customerPhone.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(o.customerPhone, style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              ContactButtons(phone: o.customerPhone),
            ],
            const Divider(height: 28),
            Row(
              children: [
                Icon(Icons.event,
                    color: late ? theme.colorScheme.error : null),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${Fmt.dayLabel(o.neededAt)} at ${Fmt.time(o.neededAt)}',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: late ? theme.colorScheme.error : null,
                        ),
                      ),
                      Text(
                        late
                            ? 'Late by ${Fmt.relative(o.neededAt).replaceAll(' ago', '')}'
                            : Fmt.date(o.neededAt),
                        style: theme.textTheme.bodyMedium?.copyWith(
                            color: late ? theme.colorScheme.error : null),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(o.fulfillment == Fulfillment.delivery
                    ? Icons.delivery_dining
                    : Icons.storefront),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(o.fulfillment.label,
                          style: theme.textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700)),
                      if (o.fulfillment == Fulfillment.delivery &&
                          o.addressToShow.isNotEmpty)
                        Text(o.addressToShow,
                            style: theme.textTheme.bodyLarge),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusSection(Order o) {
    final theme = Theme.of(context);
    if (!o.isActive) {
      return SectionCard(
        title: o.status == OrderStatus.done ? 'Done' : 'Cancelled',
        icon: o.status == OrderStatus.done
            ? Icons.check_circle
            : Icons.cancel_outlined,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'This order is in History'
              '${o.completedAt != null ? ' since ${Fmt.dateTime(o.completedAt!)}' : ''}.',
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => _restore(o),
              icon: const Icon(Icons.undo),
              label: const Text('Move back to active orders'),
            ),
          ],
        ),
      );
    }

    final next = o.status.next;
    return SectionCard(
      title: 'Progress',
      icon: Icons.timeline,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _StatusSteps(current: o.status),
          const SizedBox(height: 16),
          if (next != null && next != OrderStatus.done) ...[
            OutlinedButton.icon(
              onPressed: () => _advance(o),
              icon: Icon(next == OrderStatus.cooking
                  ? Icons.local_fire_department
                  : Icons.check),
              label: Text(next == OrderStatus.cooking
                  ? 'Start cooking'
                  : 'Mark as ready'),
              style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48)),
            ),
            const SizedBox(height: 8),
          ],
          FilledButton.icon(
            onPressed: () => _markDone(o),
            icon: const Icon(Icons.done_all),
            label: const Text('DONE'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(56),
              backgroundColor: Colors.green.shade700,
              foregroundColor: Colors.white,
              textStyle: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  Widget _lechonSection(Order o, List<PigDelivery> pigs) {
    final theme = Theme.of(context);
    return SectionCard(
      title: 'Lechon',
      icon: Icons.restaurant,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InfoRow(label: 'Pig', value: o.pigSource.label),
          InfoRow(label: 'Number of lechon', value: '${o.lechonQty}'),
          if (o.pigWeightKg != null)
            InfoRow(label: 'Pig size', value: Fmt.kg(o.pigWeightKg!)),
          InfoRow(label: 'Lamang-loob', value: o.organStyle.label),
          if (o.packagePrice > 0)
            InfoRow(
                label: 'Food package', value: Fmt.money(o.packagePrice)),
          for (final d in o.desserts)
            InfoRow(label: d.dessert.label, value: '× ${d.quantity}'),
          if (o.pigSource == PigSource.own) ...[
            const Divider(height: 24),
            if (pigs.isEmpty) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(Icons.warning_amber_rounded,
                        color: theme.colorScheme.onErrorContainer),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'The customer\'s pig has not been received yet.',
                        style: TextStyle(
                            color: theme.colorScheme.onErrorContainer),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              FilledButton.tonalIcon(
                onPressed: () => _recordPig(o),
                icon: const Icon(Icons.local_shipping),
                label: const Text('Record pig drop-off'),
              ),
            ] else ...[
              Text('Pig received',
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700)),
              for (final p in pigs)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.check_circle, color: Colors.green),
                  title: Text('Brought by ${p.deliveredBy}'),
                  subtitle: Text(Fmt.dateTime(p.deliveredAt) +
                      (p.weightKg != null ? ' · ${Fmt.kg(p.weightKg!)}' : '') +
                      (p.notes.isNotEmpty ? '\n${p.notes}' : '')),
                  trailing: const Icon(Icons.edit_outlined),
                  onTap: () => _recordPig(o, p),
                ),
              if (o.lechonQty > pigs.length)
                TextButton.icon(
                  onPressed: () => _recordPig(o),
                  icon: const Icon(Icons.add),
                  label: const Text('Record another pig'),
                ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _billSection(Order o) {
    final theme = Theme.of(context);
    final balanceColor =
        o.balance > 0 ? theme.colorScheme.error : Colors.green.shade600;
    return SectionCard(
      title: 'Bill',
      icon: Icons.receipt_long,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InfoRow(
            label:
                '${o.pigSource == PigSource.own ? 'Cooking fee' : 'Lechon'} × ${o.lechonQty}',
            value: Fmt.money(o.lechonQty * o.lechonPrice),
          ),
          if (o.packagePrice > 0)
            InfoRow(label: 'Food package', value: Fmt.money(o.packagePrice)),
          for (final d in o.desserts)
            InfoRow(
              label: '${d.dessert.label} × ${d.quantity}',
              value: Fmt.money(d.subtotal),
            ),
          if (o.fulfillment == Fulfillment.delivery && o.deliveryFee > 0)
            InfoRow(label: 'Delivery fee', value: Fmt.money(o.deliveryFee)),
          const Divider(height: 20),
          InfoRow(label: 'Total', value: Fmt.money(o.totalAmount), bold: true),
          InfoRow(label: 'Paid', value: Fmt.money(o.amountPaid)),
          InfoRow(
            label: 'Balance',
            value: o.balance > 0 ? Fmt.money(o.balance) : 'Fully paid',
            bold: true,
            valueColor: balanceColor,
          ),
          if (_payments.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('Payments',
                style: theme.textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700)),
            for (final p in _payments)
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                leading: const Icon(Icons.payments_outlined),
                title: Text(Fmt.money(p.amount),
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(Fmt.dateTime(p.paidAt) +
                    (p.note.isNotEmpty ? ' · ${p.note}' : '')),
                trailing: IconButton(
                  tooltip: 'Remove payment',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _deletePayment(p),
                ),
              ),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.tonalIcon(
                onPressed: () => _addPayment(o),
                icon: const Icon(Icons.add),
                label: const Text('Add payment'),
              ),
              if (o.balance > 0)
                OutlinedButton.icon(
                  onPressed: () => _addPayment(o, full: true),
                  icon: const Icon(Icons.price_check),
                  label: Text('Paid in full (${Fmt.money(o.balance)})'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _timerSection(Order o, List<CookingTimer> timers) {
    final theme = Theme.of(context);
    return SectionCard(
      title: 'Cooking timers',
      icon: Icons.timer,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (timers.isEmpty)
            Text('No timer yet.', style: theme.textTheme.bodyMedium),
          for (final t in timers)
            TickerBuilder(
              builder: (_) => ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.timer,
                    color: AppTheme.timerStatusColor(t.status)),
                title: Text(t.title),
                subtitle: Text(switch (t.status) {
                  TimerStatus.running =>
                    '${Fmt.countdown(t.remaining())} left · done at ${Fmt.time(t.endsAt!)}',
                  TimerStatus.paused =>
                    'Paused · ${Fmt.countdown(t.remaining())} left',
                  TimerStatus.scheduled => t.scheduledStart == null
                      ? 'Not started'
                      : 'Starts ${Fmt.dayLabel(t.scheduledStart!)} ${Fmt.time(t.scheduledStart!)}',
                  TimerStatus.finished => 'Finished',
                }),
                trailing: StatusBadge.timer(t.status),
              ),
            ),
          if (o.isActive) ...[
            const SizedBox(height: 8),
            FilledButton.tonalIcon(
              onPressed: () => _startTimer(o),
              icon: const Icon(Icons.timer_outlined),
              label: const Text('Start cooking timer'),
            ),
          ],
        ],
      ),
    );
  }
}

/// Pending → Cooking → Ready → Done
class _StatusSteps extends StatelessWidget {
  const _StatusSteps({required this.current});
  final OrderStatus current;

  static const _steps = [
    OrderStatus.pending,
    OrderStatus.cooking,
    OrderStatus.ready,
    OrderStatus.done,
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currentIndex = _steps.indexOf(current);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < _steps.length; i++)
          Expanded(
            child: Column(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: i <= currentIndex
                      ? theme.colorScheme.primary
                      : theme.colorScheme.surfaceContainerHighest,
                  foregroundColor: i <= currentIndex
                      ? theme.colorScheme.onPrimary
                      : theme.colorScheme.onSurfaceVariant,
                  child: i < currentIndex
                      ? const Icon(Icons.check, size: 18)
                      : Text('${i + 1}'),
                ),
                const SizedBox(height: 4),
                Text(
                  _steps[i].label,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: i == currentIndex ? FontWeight.w800 : null,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
