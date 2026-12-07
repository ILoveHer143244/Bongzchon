import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../config/app_constants.dart';
import '../../models/enums.dart';
import '../../providers/data_reload.dart';
import '../../providers/order_provider.dart';
import '../../providers/settings_provider.dart';
import '../../services/backup_service.dart';
import '../../services/notification_service.dart';
import '../../utils/formatters.dart';
import '../../utils/validators.dart';
import '../../widgets/choice_chips.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/lechon_logo.dart';
import '../../widgets/section_card.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _backup = BackupService();
  bool _busy = false;

  Future<void> _editPrice(
      String title, double current, Future<void> Function(double) save) async {
    final controller = TextEditingController(text: Fmt.input(current));
    final formKey = GlobalKey<FormState>();
    final value = await showDialog<double>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[\d.,]')),
            ],
            decoration:
                const InputDecoration(prefixText: '₱ ', labelText: 'Price'),
            validator: Validators.money,
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              Navigator.pop(context, Validators.parseMoney(controller.text));
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (value != null) await save(value);
  }

  Future<void> _changeReminder(int minutes) async {
    final settings = context.read<SettingsProvider>();
    final orders = context.read<OrderProvider>();
    await settings.setReminderMinutes(minutes);
    await orders.rescheduleAllReminders();
  }

  Future<void> _testNotification() async {
    final service = NotificationService.instance;
    final messenger = ScaffoldMessenger.of(context);
    await service.requestPermission();
    if (!await service.areEnabled()) {
      messenger.showSnackBar(const SnackBar(
        content: Text('Notifications are turned off for Bongzchon. '
            'Turn them on in the phone\'s Settings > Apps > Bongzchon.'),
      ));
      return;
    }
    await service.showTest();
  }

  Future<void> _doBackup() async {
    setState(() => _busy = true);
    try {
      await _backup.shareBackup();
    } catch (e) {
      if (mounted) showSnack(context, 'Backup failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _doRestore() async {
    final ok = await showConfirmDialog(
      context,
      title: 'Restore from backup?',
      message: 'All data on this phone will be REPLACED with the data in the '
          'backup file you choose. Orders added after that backup will be '
          'lost.',
      confirmLabel: 'Choose backup file',
      destructive: true,
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    try {
      final restored = await _backup.pickAndRestore();
      if (!mounted) return;
      if (restored) {
        await reloadAfterRestore(context);
        if (mounted) showSnack(context, 'Backup restored');
      }
    } on InvalidBackupException catch (e) {
      if (mounted) showSnack(context, e.message);
    } catch (e) {
      if (mounted) showSnack(context, 'Restore failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsProvider>();
    final theme = Theme.of(context);
    const gap = SizedBox(height: 12);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: AbsorbPointer(
        absorbing: _busy,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 32),
          children: [
            if (_busy) const LinearProgressIndicator(),
            // ------------------------------------------------ font size
            SectionCard(
              title: 'Font size',
              icon: Icons.format_size,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      IconButton.filledTonal(
                        tooltip: 'Smaller',
                        onPressed: s.textScale > AppConstants.textScaleMin
                            ? () => s.setTextScale(
                                s.textScale - AppConstants.textScaleStep)
                            : null,
                        icon: const Text('A-',
                            style: TextStyle(fontWeight: FontWeight.w800)),
                      ),
                      Expanded(
                        child: Slider(
                          value: s.textScale,
                          min: AppConstants.textScaleMin,
                          max: AppConstants.textScaleMax,
                          divisions: ((AppConstants.textScaleMax -
                                      AppConstants.textScaleMin) /
                                  AppConstants.textScaleStep)
                              .round(),
                          label: AppConstants.textScaleLabel(s.textScale),
                          onChanged: s.setTextScale,
                        ),
                      ),
                      IconButton.filledTonal(
                        tooltip: 'Bigger',
                        onPressed: s.textScale < AppConstants.textScaleMax
                            ? () => s.setTextScale(
                                s.textScale + AppConstants.textScaleStep)
                            : null,
                        icon: const Text('A+',
                            style: TextStyle(fontWeight: FontWeight.w800)),
                      ),
                    ],
                  ),
                  Text(
                    '${AppConstants.textScaleLabel(s.textScale)} — '
                    'this is how text will look.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge,
                  ),
                  if (s.textScale != 1.0)
                    TextButton(
                      onPressed: () => s.setTextScale(1.0),
                      child: const Text('Reset to normal'),
                    ),
                ],
              ),
            ),
            gap,
            // ------------------------------------------------ theme
            SectionCard(
              title: 'Appearance',
              icon: Icons.dark_mode_outlined,
              child: ChoiceChips<ThemeMode>(
                options: const [
                  ChoiceOption(ThemeMode.light, 'Light',
                      icon: Icons.light_mode),
                  ChoiceOption(ThemeMode.dark, 'Dark', icon: Icons.dark_mode),
                  ChoiceOption(ThemeMode.system, 'Same as phone',
                      icon: Icons.phone_android),
                ],
                value: s.themeMode,
                onChanged: s.setThemeMode,
              ),
            ),
            gap,
            // ------------------------------------------------ notifications
            SectionCard(
              title: 'Notifications',
              icon: Icons.notifications_outlined,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Remind me before an order is due:',
                      style: theme.textTheme.bodyLarge),
                  const SizedBox(height: 8),
                  ChoiceChips<int>(
                    options: [
                      for (final m in AppConstants.reminderChoices)
                        ChoiceOption(
                          m,
                          m == 0
                              ? 'Off'
                              : Fmt.reminderLabel(m).replaceFirst('in ', ''),
                        ),
                    ],
                    value: s.reminderMinutes,
                    onChanged: _changeReminder,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Cooking timers always ring when they finish.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _testNotification,
                    icon: const Icon(Icons.notifications_active_outlined),
                    label: const Text('Send a test notification'),
                  ),
                ],
              ),
            ),
            gap,
            // ------------------------------------------------ prices
            SectionCard(
              title: 'Default prices',
              icon: Icons.sell_outlined,
              child: Column(
                children: [
                  Text(
                    'These fill in automatically on new orders. You can '
                    'still change them per order.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant),
                  ),
                  _priceTile('Lechon (each)', s.defaultLechonPrice,
                      s.setDefaultLechonPrice),
                  _priceTile('Delivery fee', s.defaultDeliveryFee,
                      s.setDefaultDeliveryFee),
                  for (final d in Dessert.values)
                    _priceTile('${d.label} (each)', s.dessertPrices[d] ?? 0,
                        (v) => s.setDessertPrice(d, v)),
                ],
              ),
            ),
            gap,
            // ------------------------------------------------ backup
            SectionCard(
              title: 'Backup & restore',
              icon: Icons.backup_outlined,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'All your data is saved only on this phone. Make a backup '
                    'often and keep it in Google Drive or send it to '
                    'yourself, so you don\'t lose your records if the phone '
                    'is lost or replaced.',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _doBackup,
                    icon: const Icon(Icons.upload_file),
                    label: const Text('Back up data'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _doRestore,
                    icon: const Icon(Icons.restore),
                    label: const Text('Restore from backup'),
                  ),
                ],
              ),
            ),
            gap,
            // ------------------------------------------------ about
            Card(
              child: ListTile(
                leading: const LechonLogo(size: 40),
                title: const Text('Bongzchon'),
                subtitle: const Text('Version ${AppConstants.appVersion}'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _priceTile(
      String label, double value, Future<void> Function(double) save) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(value == 0 ? 'Not set' : Fmt.money(value),
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(width: 4),
          const Icon(Icons.edit_outlined, size: 20),
        ],
      ),
      onTap: () => _editPrice(label, value, save),
    );
  }
}
