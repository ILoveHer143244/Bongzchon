import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/customer.dart';
import '../providers/customer_provider.dart';
import '../screens/customers/customer_form_screen.dart';
import 'empty_state.dart';

/// Opens a searchable list of saved customers (with "Add new customer").
Future<Customer?> showCustomerPicker(BuildContext context) {
  return showModalBottomSheet<Customer>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => const _CustomerPickerSheet(),
  );
}

class _CustomerPickerSheet extends StatefulWidget {
  const _CustomerPickerSheet();

  @override
  State<_CustomerPickerSheet> createState() => _CustomerPickerSheetState();
}

class _CustomerPickerSheetState extends State<_CustomerPickerSheet> {
  String _query = '';

  Future<void> _addNew() async {
    final created = await Navigator.push<Customer>(
      context,
      MaterialPageRoute(
        builder: (_) => CustomerFormScreen(initialName: _query.trim()),
      ),
    );
    if (created != null && mounted) Navigator.pop(context, created);
  }

  @override
  Widget build(BuildContext context) {
    final customers = context.watch<CustomerProvider>().search(_query);
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 1,
      builder: (context, scroll) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              autofocus: false,
              decoration: const InputDecoration(
                hintText: 'Search name, number or address',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          ListTile(
            leading: const CircleAvatar(child: Icon(Icons.person_add)),
            title: const Text('Add new customer',
                style: TextStyle(fontWeight: FontWeight.w700)),
            onTap: _addNew,
          ),
          const Divider(height: 1),
          Expanded(
            child: customers.isEmpty
                ? const EmptyState(
                    icon: Icons.people_outline,
                    title: 'No customers found',
                    message: 'Tap "Add new customer" above.',
                    compact: true,
                  )
                : ListView.builder(
                    controller: scroll,
                    itemCount: customers.length,
                    itemBuilder: (context, i) {
                      final c = customers[i];
                      return ListTile(
                        leading: CircleAvatar(child: Text(c.initials)),
                        title: Text(c.name),
                        subtitle: Text(
                          [c.phone, c.address]
                              .where((s) => s.isNotEmpty)
                              .join(' · '),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onTap: () => Navigator.pop(context, c),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

/// Form field showing the chosen customer; tap to choose another.
class CustomerPickerField extends FormField<Customer> {
  CustomerPickerField({
    super.key,
    super.initialValue,
    required ValueChanged<Customer> onChanged,
    super.enabled = true,
  }) : super(
          validator: (c) => c == null ? 'Choose a customer' : null,
          builder: (field) {
            final context = field.context;
            final c = field.value;
            final enabled = field.widget.enabled;
            return InkWell(
              borderRadius: BorderRadius.circular(4),
              onTap: !enabled
                  ? null
                  : () async {
                      final picked = await showCustomerPicker(context);
                      if (picked != null) {
                        field.didChange(picked);
                        onChanged(picked);
                      }
                    },
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: 'Customer',
                  errorText: field.errorText,
                  prefixIcon: const Icon(Icons.person),
                  suffixIcon:
                      enabled ? const Icon(Icons.arrow_drop_down) : null,
                  enabled: enabled,
                ),
                isEmpty: c == null,
                child: c == null
                    ? null
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(c.name,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700)),
                          if (c.phone.isNotEmpty) Text(c.phone),
                        ],
                      ),
              ),
            );
          },
        );
}
