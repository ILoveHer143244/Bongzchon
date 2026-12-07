import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../models/customer.dart';
import '../../models/enums.dart';
import '../../models/order.dart';
import '../../models/pig_delivery.dart';
import '../../providers/customer_provider.dart';
import '../../providers/order_provider.dart';
import '../../providers/pig_provider.dart';
import '../../utils/formatters.dart';
import '../../utils/validators.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/customer_picker.dart';
import '../../widgets/section_card.dart';

/// Record that a customer's own pig was brought in: by whom and when.
class PigDeliveryFormScreen extends StatefulWidget {
  const PigDeliveryFormScreen({super.key, this.delivery, this.order});

  /// Existing record to edit.
  final PigDelivery? delivery;

  /// Order this pig is for (pre-fills the customer).
  final Order? order;

  @override
  State<PigDeliveryFormScreen> createState() => _PigDeliveryFormScreenState();
}

class _PigDeliveryFormScreenState extends State<PigDeliveryFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _by = TextEditingController(text: widget.delivery?.deliveredBy);
  late final _weight =
      TextEditingController(text: Fmt.input(widget.delivery?.weightKg));
  late final _notes = TextEditingController(text: widget.delivery?.notes);
  Customer? _customer;
  int? _orderId;
  late DateTime _when;
  bool _saving = false;

  bool get _editing => widget.delivery != null;

  @override
  void initState() {
    super.initState();
    final customers = context.read<CustomerProvider>();
    final d = widget.delivery;
    if (d != null) {
      _customer = customers.byId(d.customerId);
      _orderId = d.orderId;
      _when = d.deliveredAt;
    } else {
      _when = DateTime.now();
      final o = widget.order;
      if (o != null) {
        _customer = customers.byId(o.customerId);
        _orderId = o.id;
      }
    }
  }

  @override
  void dispose() {
    _by.dispose();
    _weight.dispose();
    _notes.dispose();
    super.dispose();
  }

  /// Orders of this customer that use the customer's own pig.
  List<Order> _ordersFor(Customer? c) {
    if (c == null) return const [];
    return context
        .read<OrderProvider>()
        .activeFor(c.id!)
        .where((o) => o.pigSource == PigSource.own)
        .toList();
  }

  Future<void> _pickWhen() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _when,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 30)),
      helpText: 'Date the pig arrived',
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_when),
      helpText: 'Time the pig arrived',
    );
    setState(() {
      final t = time ?? TimeOfDay.fromDateTime(_when);
      _when = DateTime(date.year, date.month, date.day, t.hour, t.minute);
    });
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final pigs = context.read<PigProvider>();
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      await pigs.save(PigDelivery(
        id: widget.delivery?.id,
        customerId: _customer!.id!,
        orderId: _orderId,
        deliveredBy: _by.text,
        deliveredAt: _when,
        weightKg: Validators.parseOptional(_weight.text),
        notes: _notes.text,
        createdAt: widget.delivery?.createdAt ?? DateTime.now(),
      ));
      if (!mounted) return;
      Navigator.pop(context, true);
      messenger.showSnackBar(
          const SnackBar(content: Text('Pig drop-off saved')));
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showSnack(context, 'Could not save: $e');
      }
    }
  }

  Future<void> _delete() async {
    final ok = await showConfirmDialog(
      context,
      title: 'Delete this record?',
      message: 'The pig drop-off record will be removed.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok || !mounted) return;
    await context.read<PigProvider>().delete(widget.delivery!);
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    context.watch<OrderProvider>(); // refresh order list if it changes
    final orders = _ordersFor(_customer);
    if (_orderId != null &&
        !orders.any((o) => o.id == _orderId) &&
        widget.delivery == null) {
      _orderId = null;
    }
    const gap = SizedBox(height: 12);

    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? 'Edit pig drop-off' : 'Pig drop-off'),
        actions: [
          if (_editing)
            IconButton(
              tooltip: 'Delete',
              icon: const Icon(Icons.delete_outline),
              onPressed: _delete,
            ),
        ],
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
          children: [
            SectionCard(
              title: 'Whose pig?',
              icon: Icons.person,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  CustomerPickerField(
                    initialValue: _customer,
                    onChanged: (c) => setState(() {
                      _customer = c;
                      final list = _ordersFor(c);
                      _orderId = list.length == 1 ? list.first.id : null;
                    }),
                  ),
                  if (orders.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int?>(
                      key: ValueKey('pig-order-${_customer?.id}'),
                      initialValue: orders.any((o) => o.id == _orderId)
                          ? _orderId
                          : null,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'For which order?',
                        prefixIcon: Icon(Icons.receipt_long),
                      ),
                      items: [
                        const DropdownMenuItem(
                            value: null, child: Text('No specific order')),
                        for (final o in orders)
                          DropdownMenuItem(
                            value: o.id,
                            child: Text(
                              '${Fmt.dayLabel(o.neededAt)} ${Fmt.time(o.neededAt)}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (v) => setState(() => _orderId = v),
                    ),
                  ],
                ],
              ),
            ),
            gap,
            SectionCard(
              title: 'Who brought it, and when?',
              icon: Icons.local_shipping,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _by,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      labelText: 'Brought by',
                      hintText: 'Name of the person',
                      prefixIcon: const Icon(Icons.badge_outlined),
                      suffixIcon: _customer == null
                          ? null
                          : TextButton(
                              onPressed: () =>
                                  setState(() => _by.text = _customer!.name),
                              child: const Text('Customer'),
                            ),
                    ),
                    validator: (v) => Validators.required(v, 'Name'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _pickWhen,
                    icon: const Icon(Icons.event),
                    label: Text(
                        '${Fmt.dayLabel(_when)} · ${Fmt.time(_when)}'),
                    style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48)),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _weight,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[\d.,]')),
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Weight (optional)',
                      suffixText: 'kg',
                      prefixIcon: Icon(Icons.scale_outlined),
                    ),
                    validator: Validators.positiveNumber,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _notes,
                    minLines: 2,
                    maxLines: 4,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Notes (optional)',
                      hintText: 'e.g. condition of the pig',
                      prefixIcon: Icon(Icons.notes),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: const Icon(Icons.save),
            label: const Text('Save'),
            style:
                FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          ),
        ),
      ),
    );
  }
}
