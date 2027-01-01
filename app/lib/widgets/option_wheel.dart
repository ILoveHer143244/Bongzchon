import 'package:flutter/material.dart';

import '../config/app_theme.dart';

/// One option for [OptionWheel].
class ChoiceOption<T> {
  const ChoiceOption(this.value, this.label, {this.icon});
  final T value;
  final String label;
  final IconData? icon;
}

/// Pick one of a few options, like a scroll wheel: the chosen one is a big
/// orange pill, with the options before and after it faded above and
/// below. Tap a faded option or use the arrows. (No swiping: that would
/// fight with scrolling the page.)
class OptionWheel<T> extends StatelessWidget {
  const OptionWheel({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  final List<ChoiceOption<T>> options;
  final T value;
  final ValueChanged<T> onChanged;

  int get _index {
    final i = options.indexWhere((o) => o.value == value);
    return i < 0 ? 0 : i;
  }

  void _step(int by) {
    final i = _index + by;
    if (i >= 0 && i < options.length) onChanged(options[i].value);
  }

  @override
  Widget build(BuildContext context) {
    final i = _index;
    final prev = i > 0 ? options[i - 1] : null;
    final next = i < options.length - 1 ? options[i + 1] : null;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Faded(option: prev, onTap: () => _step(-1)),
              _Pill(option: options[i]),
              _Faded(option: next, onTap: () => _step(1)),
            ],
          ),
        ),
        const SizedBox(width: 4),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Previous',
              color: muted,
              disabledColor: muted.withValues(alpha: 0.25),
              onPressed: prev == null ? null : () => _step(-1),
              icon: const Icon(Icons.keyboard_arrow_up_rounded, size: 30),
            ),
            IconButton(
              tooltip: 'Next',
              color: muted,
              disabledColor: muted.withValues(alpha: 0.25),
              onPressed: next == null ? null : () => _step(1),
              icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 30),
            ),
          ],
        ),
      ],
    );
  }
}

/// The chosen option: a bold orange pill, with its icon in a white circle.
class _Pill<T> extends StatelessWidget {
  const _Pill({required this.option});

  final ChoiceOption<T> option;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Semantics(
      selected: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: EdgeInsets.fromLTRB(20, 8, option.icon == null ? 20 : 8, 8),
        decoration: BoxDecoration(
          color: AppTheme.brand,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppTheme.brand.withValues(alpha: 0.35),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                // Keep the label on the left while it changes.
                layoutBuilder: (current, previous) => Stack(
                  alignment: Alignment.centerLeft,
                  children: [...previous, ?current],
                ),
                child: Text(
                  option.label,
                  key: ValueKey(option.label),
                  style: text.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            if (option.icon != null)
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: Icon(option.icon, color: AppTheme.brand, size: 22),
              ),
          ],
        ),
      ),
    );
  }
}

/// The option just before or after the chosen one, faded. Keeps its space
/// when there is none, so the pill doesn't jump around.
class _Faded<T> extends StatelessWidget {
  const _Faded({required this.option, required this.onTap});

  final ChoiceOption<T>? option;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodyLarge?.copyWith(
      color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
    );
    final o = option;
    final label = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Text(
        o?.label ?? '',
        style: style,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
    if (o == null) return ExcludeSemantics(child: label);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: label,
    );
  }
}
