import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

String _clean(String phone) => phone.replaceAll(RegExp(r'[^\d+]'), '');

/// Opens the phone dialer with the number.
Future<void> callNumber(BuildContext context, String phone) =>
    _launch(context, Uri(scheme: 'tel', path: _clean(phone)));

/// Opens the SMS app to text the number.
Future<void> textNumber(BuildContext context, String phone) =>
    _launch(context, Uri(scheme: 'sms', path: _clean(phone)));

Future<void> _launch(BuildContext context, Uri uri) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    if (await launchUrl(uri)) return;
  } catch (_) {}
  messenger.showSnackBar(
    const SnackBar(content: Text('No app found to open this number.')),
  );
}

/// Call / Text buttons for a phone number.
class ContactButtons extends StatelessWidget {
  const ContactButtons({super.key, required this.phone});
  final String phone;

  @override
  Widget build(BuildContext context) {
    if (phone.trim().isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        FilledButton.tonalIcon(
          onPressed: () => callNumber(context, phone),
          icon: const Icon(Icons.call),
          label: const Text('Call'),
        ),
        FilledButton.tonalIcon(
          onPressed: () => textNumber(context, phone),
          icon: const Icon(Icons.sms),
          label: const Text('Text'),
        ),
      ],
    );
  }
}
