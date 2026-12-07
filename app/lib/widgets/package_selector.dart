import 'package:flutter/material.dart';

import '../config/app_constants.dart';
import '../utils/formatters.dart';

/// Pick a food package: None, ₱1,500, ₱2,500 or ₱3,500.
class PackageSelector extends StatelessWidget {
  const PackageSelector({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final price in AppConstants.foodPackages)
          ChoiceChip(
            label: Text(price == 0 ? 'No package' : Fmt.money(price)),
            selected: value == price,
            onSelected: (_) => onChanged(price),
          ),
      ],
    );
  }
}
