import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../models/customer.dart';
import '../../models/enums.dart';
import '../../models/order.dart';
import '../../models/order_dessert.dart';
import '../../providers/customer_provider.dart';
import '../../providers/order_provider.dart';
import '../../providers/settings_provider.dart';
import '../../utils/formatters.dart';
import '../../utils/validators.dart';
import '../../widgets/choice_chips.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/customer_picker.dart';
import '../../widgets/dessert_selector.dart';
import '../../widgets/package_selector.dart';
import '../../widgets/section_card.dart';
import 'order_detail_screen.dart';

/// New order, or edit an existing one.
class OrderFormScreen extends StatefulWidget {
  const OrderFormScreen({super.key, this.order, this.customer});

  /// The order to edit (null for a new order).
  final Order? order;

  /// Customer to start with for a new order.
  final Customer? customer;

  @override
  State<OrderFormScreen> createState() => _OrderFormScreenState();
}

class _OrderFormScreenState extends State<OrderFormScreen> {
  final _form = GlobalKey<FormState>();

  Customer? _customer;
  DateTime? _date;
  TimeOfDay? _time;
  String? _whenError;
  Fulfillment _fulfillment = Fulfillment.pickup;
  PigSource _pigSource = PigSource.ours;
  OrganStyle _organs = OrganStyle.fried;
  int _package = 0;
  int _qty = 1;
  Map<Dessert, OrderDessert> _desserts = {};

  final _address = TextEditingController();
  final _deliveryFee = TextEditingController();
  final _weight = TextEditingController();
  final _price = TextEditingController();
  final _notes = TextEditingController();
  final _downPayment = TextEditingController();
  bool _saving = false;

  bool get _editing => widget.order != null;

  @override
  void initState() {
    super.initState();
    final settings = context.read<SettingsProvider>();
    final o = widget.order;
    final defaults = {
      for (final d in Dessert.values)
        d: OrderDessert(
            dessert: d,
            quantity: 0,
            unitPrice: settings.dessertPrices[d] ?? 0),
    };

    if (o != null) {
      _customer = context.read<CustomerProvider>().byId(o.customerId) ??
          Customer(
            id: o.customerId,
            name: o.customerName,
            phone: o.customerPhone,
            address: o.customerAddress,
            createdAt: o.createdAt,
          );
      _date = Fmt.dateOnly(o.neededAt);
      _time = TimeOfDay.fromDateTime(o.neededAt);
      _fulfillment = o.fulfillment;
      _pigSource = o.pigSource;
      _organs = o.organStyle;
      _package = o.packagePrice;
      _qty = o.lechonQty;
      _desserts = {...defaults, for (final d in o.desserts) d.dessert: d};
      _address.text = o.deliveryAddress;
      _deliveryFee.text = Fmt.input(o.deliveryFee);
      _weight.text = Fmt.input(o.pigWeightKg);
      _price.text = Fmt.input(o.lechonPrice);
      _notes.text = o.notes;
    } else {
      _customer = widget.customer;
      _desserts = defaults;
      _price.text = Fmt.input(settings.defaultLechonPrice);
      _deliveryFee.text = Fmt.input(settings.defaultDeliveryFee);
    }
  }

  @override
  void dispose() {
    for (final c in [
      _address,
      _deliveryFee,
      _weight,
      _price,
      _notes,
      _downPayment,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  double get _total => Order.computeTotal(
        lechonQty: _qty,
        lechonPrice: Validators.parseMoney(_price.text),
        packagePrice: _package,
        desserts: _desserts.values,
        fulfillment: _fulfillment,
        deliveryFee: Validators.parseMoney(_deliveryFee.text),
      );

  void _fillAddressIfEmpty() {
    if (_fulfillment == Fulfillment.delivery &&
        _address.text.trim().isEmpty &&
        (_customer?.address.isNotEmpty ?? false)) {
      _address.text = _customer!.address;
    }
  }

  Future<void> _pickDate() async {
    final today = Fmt.dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? today,
      firstDate: today.subtract(const Duration(days: 365)),
      lastDate: today.add(const Duration(days: 365 * 2)),
      helpText: 'Date needed',
    );
    if (picked != null) {
      setState(() {
        _date = picked;
        _whenError = null;
      });
      if (_time == null) await _pickTime();
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time ?? const TimeOfDay(hour: 11, minute: 0),
      helpText: 'Time needed',
    );
    if (picked != null) {
      setState(() {
        _time = picked;
        _whenError = null;
      });
    }
  }

  Future<void> _save() async {
    final orders = context.read<OrderProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final formOk = _form.currentState!.validate();
    if (_date == null || _time == null) {
      setState(() => _whenError = 'Choose the date and time needed');
    }
    if (!formOk || _date == null || _time == null) {
      showSnack(context, 'Please complete the highlighted fields.');
      return;
    }

    final neededAt = DateTime(
        _date!.year, _date!.month, _date!.day, _time!.hour, _time!.minute);
    final total = _total;
    final down = Validators.parseMoney(_downPayment.text);

    if (down > total + 0.005) {
      showSnack(context, 'Down payment is more than the total.');
      return;
    }
    if (!_editing && neededAt.isBefore(DateTime.now())) {
      final ok = await showConfirmDialog(
        context,
        title: 'Date already passed',
        message: '${Fmt.dateTime(neededAt)} is in the past. Save anyway?',
        confirmLabel: 'Save anyway',
      );
      if (!ok) return;
    }

    final old = widget.order;
    final order = Order(
      id: old?.id,
      customerId: _customer!.id!,
      neededAt: neededAt,
      fulfillment: _fulfillment,
      deliveryAddress:
          _fulfillment == Fulfillment.delivery ? _address.text : '',
      deliveryFee: Validators.parseMoney(_deliveryFee.text),
      pigSource: _pigSource,
      pigWeightKg: Validators.parseOptional(_weight.text),
      lechonQty: _qty,
      lechonPrice: Validators.parseMoney(_price.text),
      organStyle: _organs,
      packagePrice: _package,
      notes: _notes.text,
      status: old?.status ?? OrderStatus.pending,
      totalAmount: total,
      createdAt: old?.createdAt ?? DateTime.now(),
      completedAt: old?.completedAt,
      desserts: _desserts.values.where((d) => d.quantity > 0).toList(),
    );

    setState(() => _saving = true);
    try {
      final id =
          await orders.save(order, downPayment: _editing ? 0 : down);
      if (!mounted) return;
      if (_editing) {
        Navigator.pop(context, true);
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: id)),
        );
      }
      messenger.showSnackBar(const SnackBar(content: Text('Order saved')));
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showSnack(context, 'Could not save: $e');
      }
    }
  }

  static final _moneyInput = [
    FilteringTextInputFormatter.allow(RegExp(r'[\d.,]')),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const gap = SizedBox(height: 12);

    return Scaffold(
      appBar: AppBar(title: Text(_editing ? 'Edit order' : 'New order')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
          children: [
            // ---------------------------------------------- customer
            SectionCard(
              title: 'Customer',
              icon: Icons.person,
              child: CustomerPickerField(
                initialValue: _customer,
                onChanged: (c) => setState(() {
                  _customer = c;
                  _address.clear();
                  _fillAddressIfEmpty();
                }),
              ),
            ),
            gap,
            // ---------------------------------------------- when
            SectionCard(
              title: 'When is it needed?',
              icon: Icons.event,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _pickDate,
                        icon: const Icon(Icons.calendar_today),
                        label: Text(
                            _date == null ? 'Pick date' : Fmt.date(_date!)),
                      ),
                      OutlinedButton.icon(
                        onPressed: _pickTime,
                        icon: const Icon(Icons.access_time),
                        label: Text(_time == null
                            ? 'Pick time'
                            : Fmt.timeOfDay(_time!)),
                      ),
                    ],
                  ),
                  if (_whenError != null) ...[
                    const SizedBox(height: 6),
                    Text(_whenError!,
                        style: TextStyle(color: theme.colorScheme.error)),
                  ],
                  if (_date != null) ...[
                    const SizedBox(height: 6),
                    Text(Fmt.dayLabel(_date!),
                        style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant)),
                  ],
                ],
              ),
            ),
            gap,
            // ---------------------------------------------- delivery
            SectionCard(
              title: 'Delivery or pick-up?',
              icon: Icons.delivery_dining,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ChoiceChips<Fulfillment>(
                    options: const [
                      ChoiceOption(Fulfillment.pickup, 'Pick-up',
                          icon: Icons.storefront),
                      ChoiceOption(Fulfillment.delivery, 'Delivery',
                          icon: Icons.delivery_dining),
                    ],
                    value: _fulfillment,
                    onChanged: (v) => setState(() {
                      _fulfillment = v;
                      _fillAddressIfEmpty();
                    }),
                  ),
                  if (_fulfillment == Fulfillment.delivery) ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _address,
                      minLines: 2,
                      maxLines: 4,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Delivery address',
                        prefixIcon: Icon(Icons.place),
                      ),
                      validator: (v) =>
                          Validators.required(v, 'Delivery address'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _deliveryFee,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: _moneyInput,
                      decoration: const InputDecoration(
                        labelText: 'Delivery fee',
                        prefixText: '₱ ',
                      ),
                      validator: Validators.money,
                      onChanged: (_) => setState(() {}),
                    ),
                  ],
                ],
              ),
            ),
            gap,
            // ---------------------------------------------- lechon
            SectionCard(
              title: 'Lechon',
              icon: Icons.restaurant,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Where is the pig from?',
                      style: theme.textTheme.bodyLarge),
                  const SizedBox(height: 8),
                  ChoiceChips<PigSource>(
                    options: const [
                      ChoiceOption(PigSource.ours, 'Pig from us'),
                      ChoiceOption(PigSource.own, "Customer's own pig"),
                    ],
                    value: _pigSource,
                    onChanged: (v) => setState(() => _pigSource = v),
                  ),
                  if (_pigSource == PigSource.own) ...[
                    const SizedBox(height: 8),
                    Text(
                      'When the customer brings the pig, record it on the '
                      'order page or in "Pig drop-offs".',
                      style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Text('How many lechon?',
                            style: theme.textTheme.bodyLarge),
                      ),
                      QuantityStepper(
                        value: _qty,
                        min: 1,
                        onChanged: (v) => setState(() => _qty = v),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _price,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: _moneyInput,
                    decoration: InputDecoration(
                      labelText: _pigSource == PigSource.own
                          ? 'Cooking fee (each)'
                          : 'Price (each)',
                      prefixText: '₱ ',
                    ),
                    validator: Validators.money,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _weight,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: _moneyInput,
                    decoration: const InputDecoration(
                      labelText: 'Pig size (optional)',
                      suffixText: 'kg',
                    ),
                    validator: Validators.positiveNumber,
                  ),
                ],
              ),
            ),
            gap,
            // ---------------------------------------------- lamang-loob
            SectionCard(
              title: 'Lamang-loob (organs)',
              icon: Icons.soup_kitchen,
              child: ChoiceChips<OrganStyle>(
                options: const [
                  ChoiceOption(OrganStyle.fried, 'Fried'),
                  ChoiceOption(OrganStyle.bopis, 'Bopis'),
                  ChoiceOption(OrganStyle.none, 'None'),
                ],
                value: _organs,
                onChanged: (v) => setState(() => _organs = v),
              ),
            ),
            gap,
            // ---------------------------------------------- package
            SectionCard(
              title: 'Food package',
              icon: Icons.lunch_dining,
              child: PackageSelector(
                value: _package,
                onChanged: (v) => setState(() => _package = v),
              ),
            ),
            gap,
            // ---------------------------------------------- desserts
            SectionCard(
              title: 'Desserts',
              icon: Icons.cake,
              child: DessertSelector(
                value: _desserts,
                onChanged: (v) => setState(() => _desserts = v),
              ),
            ),
            gap,
            // ---------------------------------------------- notes
            SectionCard(
              title: 'Notes',
              icon: Icons.notes,
              child: TextFormField(
                controller: _notes,
                minLines: 2,
                maxLines: 5,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText: 'Special requests, e.g. extra sauce, less salt',
                ),
              ),
            ),
            gap,
            // ---------------------------------------------- payment
            SectionCard(
              title: 'Payment',
              icon: Icons.payments,
              child: _editing
                  ? Text(
                      'Add or remove payments on the order page.',
                      style: theme.textTheme.bodyMedium,
                    )
                  : TextFormField(
                      controller: _downPayment,
                      keyboardType: const TextInputType.numberWithOptions(
                          decimal: true),
                      inputFormatters: _moneyInput,
                      decoration: const InputDecoration(
                        labelText: 'Down payment (optional)',
                        prefixText: '₱ ',
                      ),
                      validator: Validators.money,
                      onChanged: (_) => setState(() {}),
                    ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _TotalBar(
        total: _total,
        downPayment:
            _editing ? 0 : Validators.parseMoney(_downPayment.text),
        saving: _saving,
        onSave: _save,
      ),
    );
  }
}

class _TotalBar extends StatelessWidget {
  const _TotalBar({
    required this.total,
    required this.downPayment,
    required this.saving,
    required this.onSave,
  });

  final double total;
  final double downPayment;
  final bool saving;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      elevation: 8,
      color: theme.colorScheme.surfaceContainer,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Total', style: theme.textTheme.labelLarge),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        Fmt.money(total),
                        style: theme.textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                    if (downPayment > 0)
                      Text('Balance ${Fmt.money(total - downPayment)}',
                          style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: saving ? null : onSave,
                icon: saving
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.save),
                label: const Text('Save'),
                style: FilledButton.styleFrom(
                    minimumSize: const Size(120, 52)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
