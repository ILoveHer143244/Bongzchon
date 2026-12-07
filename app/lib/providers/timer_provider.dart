import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/cooking_timer.dart';
import '../models/enums.dart';
import '../services/notification_service.dart';
import '../services/timer_service.dart';

/// Cooking timers. Countdowns are based on stored end times, so they stay
/// correct even if the app was closed.
class TimerProvider extends ChangeNotifier {
  TimerProvider({TimerService? service, NotificationService? notifications})
      : _service = service ?? TimerService(),
        _notifications = notifications ?? NotificationService.instance;

  final TimerService _service;
  final NotificationService _notifications;

  List<CookingTimer> _timers = [];
  Timer? _ticker;
  final _finished = StreamController<CookingTimer>.broadcast();

  /// Fires when a running timer reaches zero while the app is open.
  Stream<CookingTimer> get onFinished => _finished.stream;

  List<CookingTimer> get all => List.unmodifiable(_timers);

  /// Running and paused, the one finishing soonest first.
  List<CookingTimer> get active => _timers
      .where((t) =>
          t.status == TimerStatus.running || t.status == TimerStatus.paused)
      .toList()
    ..sort((a, b) => a.sortTime.compareTo(b.sortTime));

  /// Planned timers, earliest start first.
  List<CookingTimer> get scheduled =>
      _timers.where((t) => t.status == TimerStatus.scheduled).toList()
        ..sort((a, b) => a.sortTime.compareTo(b.sortTime));

  /// Finished timers, latest first.
  List<CookingTimer> get finished =>
      _timers.where((t) => t.status == TimerStatus.finished).toList()
        ..sort((a, b) => b.sortTime.compareTo(a.sortTime));

  List<CookingTimer> forOrder(int orderId) =>
      _timers.where((t) => t.orderId == orderId).toList();

  int get runningCount =>
      _timers.where((t) => t.status == TimerStatus.running).length;

  Future<void> load() async {
    _timers = await _service.getAll();
    await _checkFinished(announce: false);
    _updateTicker();
    notifyListeners();
  }

  /// Creates a timer. When [startNow] is false it waits for [scheduledStart].
  Future<CookingTimer> create({
    required int customerId,
    int? orderId,
    String label = '',
    required int durationMinutes,
    bool startNow = true,
    DateTime? scheduledStart,
  }) async {
    final now = DateTime.now();
    final timer = CookingTimer(
      customerId: customerId,
      orderId: orderId,
      label: label,
      durationMinutes: durationMinutes,
      scheduledStart: startNow ? null : scheduledStart,
      startedAt: startNow ? now : null,
      endsAt: startNow ? now.add(Duration(minutes: durationMinutes)) : null,
      status: startNow ? TimerStatus.running : TimerStatus.scheduled,
      createdAt: now,
    );
    final id = await _service.insert(timer);
    final saved = (await _service.getById(id))!;
    _timers.add(saved);
    await _notifications.syncTimer(saved);
    _updateTicker();
    notifyListeners();
    return saved;
  }

  Future<void> start(CookingTimer t) {
    final now = DateTime.now();
    return _replace(t.copyWith(
      status: TimerStatus.running,
      startedAt: now,
      endsAt: now.add(t.totalDuration),
      clearRemaining: true,
    ));
  }

  Future<void> pause(CookingTimer t) => _replace(t.copyWith(
        status: TimerStatus.paused,
        remainingSeconds: t.remaining().inSeconds,
        clearEndsAt: true,
      ));

  Future<void> resume(CookingTimer t) => _replace(t.copyWith(
        status: TimerStatus.running,
        endsAt: DateTime.now().add(Duration(seconds: t.remainingSeconds ?? 0)),
        clearRemaining: true,
      ));

  /// Adds cooking time. A finished timer starts again with the extra time.
  Future<void> addMinutes(CookingTimer t, int minutes) {
    final extra = Duration(minutes: minutes);
    final duration = t.durationMinutes + minutes;
    switch (t.status) {
      case TimerStatus.running:
        return _replace(t.copyWith(
            durationMinutes: duration, endsAt: t.endsAt!.add(extra)));
      case TimerStatus.paused:
        return _replace(t.copyWith(
            durationMinutes: duration,
            remainingSeconds: (t.remainingSeconds ?? 0) + extra.inSeconds));
      case TimerStatus.scheduled:
        return _replace(t.copyWith(durationMinutes: duration));
      case TimerStatus.finished:
        final now = DateTime.now();
        return _replace(t.copyWith(
          status: TimerStatus.running,
          durationMinutes: duration,
          endsAt: now.add(extra),
        ));
    }
  }

  /// Stops the timer and marks it finished.
  Future<void> finish(CookingTimer t) => _replace(t.copyWith(
        status: TimerStatus.finished,
        finishedAt: DateTime.now(),
        clearEndsAt: true,
        clearRemaining: true,
      ));

  Future<void> delete(CookingTimer t) async {
    await _service.delete(t.id!);
    await _notifications.cancelTimer(t.id!);
    _timers.removeWhere((x) => x.id == t.id);
    _updateTicker();
    notifyListeners();
  }

  Future<void> clearFinished() async {
    for (final t in finished) {
      await _notifications.cancelTimer(t.id!);
    }
    await _service.deleteFinished();
    _timers.removeWhere((t) => t.status == TimerStatus.finished);
    notifyListeners();
  }

  /// Re-creates notifications for every timer (after a restore).
  Future<void> rescheduleAll() async {
    for (final t in _timers) {
      await _notifications.syncTimer(t);
    }
  }

  Future<void> _replace(CookingTimer updated) async {
    await _service.update(updated);
    final i = _timers.indexWhere((t) => t.id == updated.id);
    if (i >= 0) _timers[i] = updated;
    await _notifications.syncTimer(updated);
    _updateTicker();
    notifyListeners();
  }

  /// Marks running timers whose end time has passed as finished.
  Future<bool> _checkFinished({required bool announce}) async {
    final now = DateTime.now();
    var changed = false;
    for (var i = 0; i < _timers.length; i++) {
      final t = _timers[i];
      if (t.status == TimerStatus.running && !t.endsAt!.isAfter(now)) {
        final done = t.copyWith(
          status: TimerStatus.finished,
          finishedAt: t.endsAt,
          clearEndsAt: true,
        );
        _timers[i] = done;
        await _service.update(done);
        if (announce) _finished.add(done);
        changed = true;
      }
    }
    return changed;
  }

  void _updateTicker() {
    final needed = _timers.any((t) => t.status == TimerStatus.running);
    if (needed && _ticker == null) {
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) async {
        if (await _checkFinished(announce: true)) {
          _updateTicker();
          notifyListeners();
        }
      });
    } else if (!needed) {
      _ticker?.cancel();
      _ticker = null;
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _finished.close();
    super.dispose();
  }
}
