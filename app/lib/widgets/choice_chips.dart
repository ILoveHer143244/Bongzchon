import 'package:flutter/material.dart';

/// One option for [ChoiceChips].
class ChoiceOption<T> {
  const ChoiceOption(this.value, this.label, {this.icon});
  final T value;
  final String label;
  final IconData? icon;
}

/// Pick one of a few options. Wraps onto more lines with big fonts.
class ChoiceChips<T> extends StatelessWidget {
  const ChoiceChips({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  final List<ChoiceOption<T>> options;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final o in options)
          ChoiceChip(
            avatar: o.icon == null ? null : Icon(o.icon, size: 20),
            showCheckmark: o.icon == null,
            label: Text(o.label),
            labelStyle: value == o.value
                ? const TextStyle(fontWeight: FontWeight.w700)
                : null,
            selected: value == o.value,
            onSelected: (_) => onChanged(o.value),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          ),
      ],
    );
  }
}
