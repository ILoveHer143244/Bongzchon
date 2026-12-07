import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/customer.dart';
import '../../providers/customer_provider.dart';
import '../../providers/data_reload.dart';
import '../../utils/validators.dart';
import '../../widgets/confirm_dialog.dart';

/// Add or edit a customer. Pops with the saved [Customer].
class CustomerFormScreen extends StatefulWidget {
  const CustomerFormScreen({super.key, this.customer, this.initialName = ''});

  final Customer? customer;
  final String initialName;

  @override
  State<CustomerFormScreen> createState() => _CustomerFormScreenState();
}

class _CustomerFormScreenState extends State<CustomerFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _name =
      TextEditingController(text: widget.customer?.name ?? widget.initialName);
  late final _phone = TextEditingController(text: widget.customer?.phone);
  late final _address = TextEditingController(text: widget.customer?.address);
  late final _notes = TextEditingController(text: widget.customer?.notes);
  bool _saving = false;

  bool get _editing => widget.customer != null;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final provider = context.read<CustomerProvider>();

    final same =
        provider.findByName(_name.text, exceptId: widget.customer?.id);
    if (same != null) {
      final ok = await showConfirmDialog(
        context,
        title: 'Same name found',
        message: 'There is already a customer named "${same.name}"'
            '${same.phone.isNotEmpty ? ' (${same.phone})' : ''}. '
            'Save this one anyway?',
        confirmLabel: 'Save anyway',
      );
      if (!ok) return;
    }

    setState(() => _saving = true);
    try {
      final Customer saved;
      if (_editing) {
        saved = await provider.update(widget.customer!.copyWith(
          name: _name.text,
          phone: _phone.text,
          address: _address.text,
          notes: _notes.text,
        ));
        // Names show up on orders/timers too.
        if (mounted) await reloadAllData(context);
      } else {
        saved = await provider.add(Customer(
          name: _name.text,
          phone: _phone.text,
          address: _address.text,
          notes: _notes.text,
          createdAt: DateTime.now(),
        ));
      }
      if (mounted) Navigator.pop(context, saved);
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showSnack(context, 'Could not save: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_editing ? 'Edit customer' : 'New customer')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Name',
                prefixIcon: Icon(Icons.person),
              ),
              validator: (v) => Validators.required(v, 'Name'),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Phone number',
                hintText: '0917 123 4567',
                prefixIcon: Icon(Icons.phone),
              ),
              validator: Validators.phone,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _address,
              textCapitalization: TextCapitalization.sentences,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Address',
                prefixIcon: Icon(Icons.place),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _notes,
              textCapitalization: TextCapitalization.sentences,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Notes (optional)',
                hintText: 'e.g. landmark, preferred contact time',
                prefixIcon: Icon(Icons.notes),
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
            label: Text(_editing ? 'Save changes' : 'Save customer'),
            style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52)),
          ),
        ),
      ),
    );
  }
}
