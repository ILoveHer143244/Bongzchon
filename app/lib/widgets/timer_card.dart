import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/cooking_timer.dart';
import '../models/enums.dart';
import '../providers/timer_provider.dart';
import '../utils/formatters.dart';
import 'confirm_dialog.dart';
import 'status_badge.dart';
import 'ticker_builder.dart';

/// A cooking timer with a live countdown and its buttons.
class TimerCard extends StatelessWidget {
  const TimerCard({super.key, required this.timer, this.compact = false});

  final CookingTimer timer;

  /// Smaller version without buttons (home screen).
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = timer;
    final provider = context.read<TimerProvider>();

    final header = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t.customerName,
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800)),
              Text(
                '${t.title} · ${Fmt.durationShort(t.durationMinutes)}',
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
        StatusBadge.timer(t.status),
      ],
    );

    final countdown = TickerBuilder(
      builder: (context) {
        final now = DateTime.now();
        final big = theme.textTheme.displaySmall?.copyWith(
          fontWeight: FontWeight.w700,
          fontFeatures: const [FontFeature.tabularFigures()],
        );
        String sub;
        Widget main;
        switch (t.status) {
          case TimerStatus.running:
            main = Text(Fmt.countdown(t.remaining(now)), style: big);
            sub = 'Done at ${Fmt.time(t.endsAt!)}';
          case TimerStatus.paused:
            main = Text(Fmt.countdown(t.remaining(now)),
                style: big?.copyWith(color: theme.colorScheme.outline));
            sub = 'Paused';
          case TimerStatus.scheduled:
            final start = t.scheduledStart;
            final due = start != null && !start.isAfter(now);
            main = Text(
              start == null ? 'Not started' : 'Starts ${Fmt.time(start)}',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: due ? theme.colorScheme.error : null,
              ),
            );
            sub = start == null
                ? 'Tap Start when cooking begins'
                : due
                    ? 'Time to start! (${Fmt.relative(start, now)})'
                    : '${Fmt.dayLabel(start)} · ${Fmt.relative(start, now)}';
          case TimerStatus.finished:
            main = Text('Done!',
                style: big?.copyWith(color: Colors.green.shade600));
            sub = t.finishedAt == null
                ? 'Finished'
                : 'Finished at ${Fmt.time(t.finishedAt!)}';
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(fit: BoxFit.scaleDown, child: main),
            Text(sub, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: t.progress(now),
                minHeight: 8,
              ),
            ),
          ],
        );
      },
    );

    final buttons = Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (t.status == TimerStatus.scheduled)
          FilledButton.icon(
            onPressed: () => provider.start(t),
            icon: const Icon(Icons.play_arrow),
            label: const Text('Start'),
          ),
        if (t.status == TimerStatus.running)
          FilledButton.tonalIcon(
            onPressed: () => provider.pause(t),
            icon: const Icon(Icons.pause),
            label: const Text('Pause'),
          ),
        if (t.status == TimerStatus.paused)
          FilledButton.icon(
            onPressed: () => provider.resume(t),
            icon: const Icon(Icons.play_arrow),
            label: const Text('Resume'),
          ),
        if (t.status != TimerStatus.scheduled)
          OutlinedButton.icon(
            onPressed: () => provider.addMinutes(t, 10),
            icon: const Icon(Icons.more_time),
            label: const Text('+10 min'),
          ),
        if (t.status == TimerStatus.running || t.status == TimerStatus.paused)
          OutlinedButton.icon(
            onPressed: () async {
              final ok = await showConfirmDialog(
                context,
                title: 'Stop this timer?',
                message: 'Mark ${t.customerName}\'s lechon as done cooking now?',
                confirmLabel: 'Stop timer',
              );
              if (ok) await provider.finish(t);
            },
            icon: const Icon(Icons.stop),
            label: const Text('Stop'),
          ),
        TextButton.icon(
          onPressed: () async {
            final ok = await showConfirmDialog(
              context,
              title: 'Remove this timer?',
              message: 'The timer for ${t.customerName} will be removed.',
              confirmLabel: 'Remove',
              destructive: true,
            );
            if (ok) await provider.delete(t);
          },
          icon: const Icon(Icons.delete_outline),
          label: const Text('Remove'),
        ),
      ],
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            header,
            const SizedBox(height: 8),
            countdown,
            if (!compact) ...[const SizedBox(height: 12), buttons],
          ],
        ),
      ),
    );
  }
}
