import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/enums.dart';
import '../models/order_dessert.dart';
import '../utils/formatters.dart';
import '../utils/validators.dart';

/// Choose how many of each dessert (cassava, kutsinta, puto, maja) and the
/// price of each.
class DessertSelector extends StatefulWidget {
  const DessertSelector({
    super.key,
    required this.value,
    required this.onChanged,
  });

  /// One line per dessert (quantity 0 = not ordered).
  final Map<Dessert, OrderDessert> value;
  final ValueChanged<Map<Dessert, OrderDessert>> onChanged;

  @override
  State<DessertSelector> createState() => _DessertSelectorState();
}

class _DessertSelectorState extends State<DessertSelector> {
  late final Map<Dessert, TextEditingController> _price = {
    for (final d in Dessert.values)
      d: TextEditingController(text: Fmt.input(widget.value[d]?.unitPrice)),
  };

  @override
  void dispose() {
    for (final c in _price.values) {
      c.dispose();
    }
    super.dispose();
  }

  OrderDessert _line(Dessert d) =>
      widget.value[d] ?? OrderDessert(dessert: d, quantity: 0);

  void _update(Dessert d, {int? quantity, double? unitPrice}) {
    final old = _line(d);
    widget.onChanged({
      ...widget.value,
      d: OrderDessert(
        dessert: d,
        quantity: quantity ?? old.quantity,
        unitPrice: unitPrice ?? old.unitPrice,
      ),
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        for (final d in Dessert.values) ...[
          _row(theme, d),
          if (d != Dessert.values.last) const Divider(height: 20),
        ],
      ],
    );
  }

  Widget _row(ThemeData theme, Dessert d) {
    final line = _line(d);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(d.label,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight:
                        line.quantity > 0 ? FontWeight.w700 : FontWeight.normal,
                  )),
            ),
            QuantityStepper(
              value: line.quantity,
              onChanged: (q) => _update(d, quantity: q),
            ),
          ],
        ),
        if (line.quantity > 0) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _price[d],
                  decoration: const InputDecoration(
                    labelText: 'Price each',
                    prefixText: '₱ ',
                    isDense: true,
                  ),
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[\d.,]')),
                  ],
                  validator: Validators.money,
                  onChanged: (v) =>
                      _update(d, unitPrice: Validators.parseMoney(v)),
                ),
              ),
              const SizedBox(width: 12),
              Text('= ${Fmt.money(line.subtotal)}',
                  style: theme.textTheme.titleMedium),
            ],
          ),
        ],
      ],
    );
  }
}

/// − 2 + buttons.
class QuantityStepper extends StatelessWidget {
  const QuantityStepper({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 999,
    this.step = 1,
  });

  final int value;
  final int min;
  final int max;
  final int step;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.filledTonal(
          tooltip: 'Less',
          onPressed: value - step >= min ? () => onChanged(value - step) : null,
          icon: const Icon(Icons.remove),
        ),
        SizedBox(
          width: 44,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        IconButton.filledTonal(
          tooltip: 'More',
          onPressed: value + step <= max ? () => onChanged(value + step) : null,
          icon: const Icon(Icons.add),
        ),
      ],
    );
  }
}
