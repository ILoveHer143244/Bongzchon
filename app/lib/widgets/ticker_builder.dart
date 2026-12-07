import 'dart:async';

import 'package:flutter/widgets.dart';

/// Rebuilds its child every [interval] (used for live countdowns).
class TickerBuilder extends StatefulWidget {
  const TickerBuilder({
    super.key,
    required this.builder,
    this.interval = const Duration(seconds: 1),
  });

  final WidgetBuilder builder;
  final Duration interval;

  @override
  State<TickerBuilder> createState() => _TickerBuilderState();
}

class _TickerBuilderState extends State<TickerBuilder> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(widget.interval, (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context);
}
