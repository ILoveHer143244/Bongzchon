import 'enums.dart';

/// A cooking timer for one lechon.
///
/// The countdown is stored as an absolute end time ([endsAt]) so it keeps
/// counting correctly even when the app is closed.
class CookingTimer {
  const CookingTimer({
    this.id,
    required this.customerId,
    this.orderId,
    this.label = '',
    required this.durationMinutes,
    this.scheduledStart,
    this.startedAt,
    this.endsAt,
    this.remainingSeconds,
    this.status = TimerStatus.scheduled,
    this.finishedAt,
    required this.createdAt,
    this.customerName = '',
  });

  final int? id;
  final int customerId;
  final int? orderId;
  final String label;
  final int durationMinutes;

  /// When cooking is planned to start (for timers scheduled ahead).
  final DateTime? scheduledStart;
  final DateTime? startedAt;

  /// When a running timer reaches zero.
  final DateTime? endsAt;

  /// Seconds left while paused.
  final int? remainingSeconds;
  final TimerStatus status;
  final DateTime? finishedAt;
  final DateTime createdAt;

  // Joined.
  final String customerName;

  Duration get totalDuration => Duration(minutes: durationMinutes);

  Duration remaining([DateTime? now]) {
    switch (status) {
      case TimerStatus.running:
        final left = endsAt!.difference(now ?? DateTime.now());
        return left.isNegative ? Duration.zero : left;
      case TimerStatus.paused:
        return Duration(seconds: remainingSeconds ?? 0);
      case TimerStatus.scheduled:
        return totalDuration;
      case TimerStatus.finished:
        return Duration.zero;
    }
  }

  /// 0.0 (just started) to 1.0 (done).
  double progress([DateTime? now]) {
    final total = totalDuration.inSeconds;
    if (total <= 0) return 1;
    final done = 1 - remaining(now).inSeconds / total;
    return done.clamp(0.0, 1.0);
  }

  String get title => label.trim().isEmpty ? 'Lechon' : label.trim();

  /// The time used to sort the timer list.
  DateTime get sortTime => switch (status) {
        TimerStatus.running => endsAt!,
        TimerStatus.paused => DateTime.now()
            .add(Duration(seconds: remainingSeconds ?? 0)),
        TimerStatus.scheduled => scheduledStart ?? createdAt,
        TimerStatus.finished => finishedAt ?? createdAt,
      };

  factory CookingTimer.fromMap(Map<String, Object?> m) {
    DateTime? d(String k) =>
        m[k] == null ? null : DateTime.parse(m[k] as String);
    return CookingTimer(
      id: m['id'] as int?,
      customerId: m['customer_id'] as int,
      orderId: m['order_id'] as int?,
      label: (m['label'] as String?) ?? '',
      durationMinutes: m['duration_minutes'] as int,
      scheduledStart: d('scheduled_start'),
      startedAt: d('started_at'),
      endsAt: d('ends_at'),
      remainingSeconds: m['remaining_seconds'] as int?,
      status: enumFromName(
          TimerStatus.values, m['status'] as String?, TimerStatus.scheduled),
      finishedAt: d('finished_at'),
      createdAt: DateTime.parse(m['created_at'] as String),
      customerName: (m['customer_name'] as String?) ?? '',
    );
  }

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'customer_id': customerId,
        'order_id': orderId,
        'label': label.trim(),
        'duration_minutes': durationMinutes,
        'scheduled_start': scheduledStart?.toIso8601String(),
        'started_at': startedAt?.toIso8601String(),
        'ends_at': endsAt?.toIso8601String(),
        'remaining_seconds': remainingSeconds,
        'status': status.name,
        'finished_at': finishedAt?.toIso8601String(),
        'created_at': createdAt.toIso8601String(),
      };

  CookingTimer copyWith({
    int? id,
    int? durationMinutes,
    DateTime? startedAt,
    DateTime? endsAt,
    int? remainingSeconds,
    TimerStatus? status,
    DateTime? finishedAt,
    bool clearEndsAt = false,
    bool clearRemaining = false,
  }) =>
      CookingTimer(
        id: id ?? this.id,
        customerId: customerId,
        orderId: orderId,
        label: label,
        durationMinutes: durationMinutes ?? this.durationMinutes,
        scheduledStart: scheduledStart,
        startedAt: startedAt ?? this.startedAt,
        endsAt: clearEndsAt ? null : (endsAt ?? this.endsAt),
        remainingSeconds:
            clearRemaining ? null : (remainingSeconds ?? this.remainingSeconds),
        status: status ?? this.status,
        finishedAt: finishedAt ?? this.finishedAt,
        createdAt: createdAt,
        customerName: customerName,
      );
}
