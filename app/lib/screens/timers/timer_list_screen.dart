import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/cooking_timer.dart';
import '../../providers/timer_provider.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/section_card.dart';
import '../../widgets/timer_card.dart';
import 'timer_form_screen.dart';

/// All cooking timers: cooking now, scheduled, and finished.
class TimerListScreen extends StatelessWidget {
  const TimerListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TimerProvider>();
    final active = provider.active;
    final scheduled = provider.scheduled;
    final finished = provider.finished;
    final empty = active.isEmpty && scheduled.isEmpty && finished.isEmpty;

    Widget card(CookingTimer t) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: TimerCard(key: ValueKey(t.id), timer: t),
        );

    return Scaffold(
      appBar: AppBar(title: const Text('Cooking timers')),
      drawer: const AppDrawer(),
      body: empty
          ? const EmptyState(
              icon: Icons.timer_outlined,
              title: 'No timers',
              message: 'Start a timer when you put a lechon on the fire, '
                  'or schedule one ahead. You\'ll get an alarm when it\'s done.',
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 96),
              children: [
                if (active.isNotEmpty) ...[
                  SectionHeader('Cooking now', count: active.length),
                  ...active.map(card),
                ],
                if (scheduled.isNotEmpty) ...[
                  SectionHeader('Scheduled', count: scheduled.length),
                  ...scheduled.map(card),
                ],
                if (finished.isNotEmpty) ...[
                  SectionHeader(
                    'Finished',
                    count: finished.length,
                    trailing: TextButton(
                      onPressed: () async {
                        final ok = await showConfirmDialog(
                          context,
                          title: 'Clear finished timers?',
                          message: 'All finished timers will be removed '
                              'from this list.',
                          confirmLabel: 'Clear',
                        );
                        if (ok) await provider.clearFinished();
                      },
                      child: const Text('Clear all'),
                    ),
                  ),
                  ...finished.map(card),
                ],
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'timers_fab',
        onPressed: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const TimerFormScreen())),
        icon: const Icon(Icons.timer),
        label: const Text('New timer'),
      ),
    );
  }
}
