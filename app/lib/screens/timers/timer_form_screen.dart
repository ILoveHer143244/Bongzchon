import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/app_constants.dart';
import '../../models/customer.dart';
import '../../models/enums.dart';
import '../../models/order.dart';
import '../../providers/customer_provider.dart';
import '../../providers/order_provider.dart';
import '../../providers/timer_provider.dart';
import '../../utils/formatters.dart';
import '../../widgets/choice_chips.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/customer_picker.dart';
import '../../widgets/dessert_selector.dart';
import '../../widgets/section_card.dart';

/// Start or schedule a cooking timer for a customer's lechon.
class TimerFormScreen extends StatefulWidget {
  const TimerFormScreen({super.key, this.order, this.customer});

  final Order? order;
  final Customer? customer;

  @override
  State<TimerFormScreen> createState() => _TimerFormScreenState();
}

class _TimerFormScreenState extends State<TimerFormScreen> {
  final _form = GlobalKey<FormState>();
  final _label = TextEditingController();
  Customer? _customer;
  int? _orderId;
  int _hours = AppConstants.defaultTimerMinutes ~/ 60;
  int _minutes = AppConstants.defaultTimerMinutes % 60;
  bool _startNow = true;
  DateTime _startDate = Fmt.dateOnly(DateTime.now());
  TimeOfDay? _startTime;
  String? _error;
  bool _saving = false;

  int get _totalMinutes => _hours * 60 + _minutes;

  @override
  void initState() {
    super.initState();
    final order = widget.order;
    final customers = context.read<CustomerProvider>();
    if (order != null) {
      _customer = customers.byId(order.customerId);
      _orderId = order.id;
    } else {
      _customer = widget.customer;
      _pickSingleOrder();
    }
  }

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  /// If the customer has exactly one active order, link it automatically.
  void _pickSingleOrder() {
    final c = _customer;
    if (c == null) return;
    final orders = context.read<OrderProvider>().activeFor(c.id!);
    _orderId = orders.length == 1 ? orders.first.id : null;
  }

  Future<void> _pickStartDate() async {
    final today = Fmt.dateOnly(DateTime.now());
    final d = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
      helpText: 'Start cooking on',
    );
    if (d != null) setState(() => _startDate = d);
  }

  Future<void> _pickStartTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: _startTime ?? TimeOfDay.now(),
      helpText: 'Start cooking at',
    );
    if (t != null) {
      setState(() {
        _startTime = t;
        _error = null;
      });
    }
  }

  Future<void> _save() async {
    final timers = context.read<TimerProvider>();
    final orders = context.read<OrderProvider>();
    final messenger = ScaffoldMessenger.of(context);

    if (!_form.currentState!.validate()) return;
    if (_totalMinutes <= 0) {
      setState(() => _error = 'Set how long to cook');
      return;
    }
    DateTime? start;
    if (!_startNow) {
      if (_startTime == null) {
        setState(() => _error = 'Pick the start time');
        return;
      }
      start = DateTime(_startDate.year, _startDate.month, _startDate.day,
          _startTime!.hour, _startTime!.minute);
      if (!start.isAfter(DateTime.now())) {
        setState(() => _error = 'The start time has already passed. '
            'Choose a later time, or "Start now".');
        return;
      }
    }

    setState(() => _saving = true);
    try {
      await timers.create(
        customerId: _customer!.id!,
        orderId: _orderId,
        label: _label.text,
        durationMinutes: _totalMinutes,
        startNow: _startNow,
        scheduledStart: start,
      );
      // Starting a timer means the order is now cooking.
      if (_startNow && _orderId != null) {
        final matches = orders.active.where((o) => o.id == _orderId);
        final order = matches.isEmpty ? null : matches.first;
        if (order != null && order.status == OrderStatus.pending) {
          await orders.setStatus(order, OrderStatus.cooking);
        }
      }
      if (!mounted) return;
      Navigator.pop(context);
      messenger.showSnackBar(SnackBar(
        content: Text(_startNow
            ? 'Timer started: done at ${Fmt.time(DateTime.now().add(Duration(minutes: _totalMinutes)))}'
            : 'Timer scheduled for ${Fmt.dayLabel(start!)} ${Fmt.time(start)}'),
      ));
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showSnack(context, 'Could not save: $e');
      }
    }
  }

  String _orderLabel(Order o) =>
      '${Fmt.dayLabel(o.neededAt)} ${Fmt.time(o.neededAt)} · ${o.fulfillment.label}';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final customerOrders = _customer == null
        ? const <Order>[]
        : context.watch<OrderProvider>().activeFor(_customer!.id!);
    if (_orderId != null && !customerOrders.any((o) => o.id == _orderId)) {
      _orderId = null;
    }
    const gap = SizedBox(height: 12);

    return Scaffold(
      appBar: AppBar(title: const Text('Cooking timer')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
          children: [
            SectionCard(
              title: 'Whose lechon?',
              icon: Icons.person,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  CustomerPickerField(
                    initialValue: _customer,
                    onChanged: (c) => setState(() {
                      _customer = c;
                      _pickSingleOrder();
                    }),
                  ),
                  if (customerOrders.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int?>(
                      key: ValueKey('order-${_customer?.id}'),
                      initialValue: _orderId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'For which order?',
                        prefixIcon: Icon(Icons.receipt_long),
                      ),
                      items: [
                        const DropdownMenuItem(
                            value: null, child: Text('No specific order')),
                        for (final o in customerOrders)
                          DropdownMenuItem(
                            value: o.id,
                            child: Text(_orderLabel(o),
                                overflow: TextOverflow.ellipsis),
                          ),
                      ],
                      onChanged: (v) => setState(() => _orderId = v),
                    ),
                  ],
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _label,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Name of timer (optional)',
                      hintText: 'e.g. Lechon 1, Big pig',
                      prefixIcon: Icon(Icons.label_outline),
                    ),
                  ),
                ],
              ),
            ),
            gap,
            SectionCard(
              title: 'How long to cook?',
              icon: Icons.timer,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final m in AppConstants.timerPresets)
                        ChoiceChip(
                          label: Text(Fmt.durationShort(m)),
                          selected: _totalMinutes == m,
                          onSelected: (_) => setState(() {
                            _hours = m ~/ 60;
                            _minutes = m % 60;
                            _error = null;
                          }),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                          child:
                              Text('Hours', style: theme.textTheme.bodyLarge)),
                      QuantityStepper(
                        value: _hours,
                        max: 24,
                        onChanged: (v) => setState(() {
                          _hours = v;
                          _error = null;
                        }),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                          child: Text('Minutes',
                              style: theme.textTheme.bodyLarge)),
                      QuantityStepper(
                        value: _minutes,
                        max: 55,
                        step: 5,
                        onChanged: (v) => setState(() {
                          _minutes = v;
                          _error = null;
                        }),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text('Total: ${Fmt.durationShort(_totalMinutes)}',
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                ],
              ),
            ),
            gap,
            SectionCard(
              title: 'When to start?',
              icon: Icons.play_circle_outline,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ChoiceChips<bool>(
                    options: const [
                      ChoiceOption(true, 'Start now', icon: Icons.play_arrow),
                      ChoiceOption(false, 'Schedule for later',
                          icon: Icons.schedule),
                    ],
                    value: _startNow,
                    onChanged: (v) => setState(() {
                      _startNow = v;
                      _error = null;
                    }),
                  ),
                  if (!_startNow) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: _pickStartDate,
                          icon: const Icon(Icons.calendar_today),
                          label: Text(Fmt.dayLabel(_startDate)),
                        ),
                        OutlinedButton.icon(
                          onPressed: _pickStartTime,
                          icon: const Icon(Icons.access_time),
                          label: Text(_startTime == null
                              ? 'Pick time'
                              : Fmt.timeOfDay(_startTime!)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'You\'ll get a notification when it\'s time to start. '
                      'Tap Start on the timer when cooking begins.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant),
                    ),
                  ],
                ],
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!,
                  style: TextStyle(
                      color: theme.colorScheme.error,
                      fontWeight: FontWeight.w600)),
            ],
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: Icon(_startNow ? Icons.play_arrow : Icons.schedule),
            label: Text(_startNow ? 'Start timer' : 'Schedule timer'),
            style:
                FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          ),
        ),
      ),
    );
  }
}
