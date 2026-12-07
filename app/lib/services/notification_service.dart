import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show Color;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../models/cooking_timer.dart';
import '../models/enums.dart';
import '../models/order.dart';
import '../utils/formatters.dart';

/// Phone notifications: cooking timer alarms and order reminders.
///
/// Everything here is a no-op until [init] succeeds, so tests and
/// unsupported platforms don't crash.
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _ready = false;

  /// The payload of the last tapped notification ("timer:3", "order:12").
  final ValueNotifier<String?> tappedPayload = ValueNotifier(null);

  static const _brand = Color(0xFFC2571A);

  static const _timerChannel = AndroidNotificationChannel(
    'cooking_timers',
    'Cooking timers',
    description: 'Rings when a lechon timer is done or due to start.',
    importance: Importance.max,
    audioAttributesUsage: AudioAttributesUsage.alarm,
  );
  static const _runningChannel = AndroidNotificationChannel(
    'running_timers',
    'Running timers',
    description: 'Shows the countdown of timers that are cooking.',
    importance: Importance.low,
    playSound: false,
    enableVibration: false,
  );
  static const _orderChannel = AndroidNotificationChannel(
    'order_reminders',
    'Order reminders',
    description: 'Reminds you before an order is due.',
    importance: Importance.high,
  );

  // Notification ids are derived from record ids so they can be cancelled.
  static int _timerEndId(int id) => 100000 + id;
  static int _timerStartId(int id) => 200000 + id;
  static int _timerRunningId(int id) => 300000 + id;
  static int _orderReminderId(int id) => 400000 + id;

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  Future<void> init() async {
    if (_ready || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_stat_bongzchon'),
        ),
        onDidReceiveNotificationResponse: (r) =>
            tappedPayload.value = r.payload,
      );
      final android = _android;
      await android?.createNotificationChannel(_timerChannel);
      await android?.createNotificationChannel(_runningChannel);
      await android?.createNotificationChannel(_orderChannel);
      _ready = true;

      final launch = await _plugin.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp ?? false) {
        tappedPayload.value = launch!.notificationResponse?.payload;
      }
    } catch (e) {
      debugPrint('Notifications unavailable: $e');
    }
  }

  /// Asks for permission to show notifications (Android 13+).
  Future<bool> requestPermission() async {
    if (!_ready) return false;
    try {
      return await _android?.requestNotificationsPermission() ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> areEnabled() async {
    if (!_ready) return false;
    try {
      return await _android?.areNotificationsEnabled() ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<AndroidScheduleMode> _scheduleMode() async {
    final exact = await _android?.canScheduleExactNotifications() ?? false;
    return exact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
  }

  NotificationDetails _details(AndroidNotificationChannel channel,
          {AndroidNotificationCategory? category}) =>
      NotificationDetails(
        android: AndroidNotificationDetails(
          channel.id,
          channel.name,
          channelDescription: channel.description,
          importance: channel.importance,
          priority: Priority.high,
          audioAttributesUsage: channel.audioAttributesUsage,
          category: category,
          color: _brand,
        ),
      );

  Future<void> _schedule({
    required int id,
    required DateTime when,
    required String title,
    required String body,
    required AndroidNotificationChannel channel,
    AndroidNotificationCategory? category,
    String? payload,
  }) async {
    if (!_ready) return;
    try {
      await _plugin.cancel(id: id);
      if (!when.isAfter(DateTime.now())) return;
      await _plugin.zonedSchedule(
        id: id,
        // UTC keeps the exact moment no matter the phone's time zone.
        scheduledDate: tz.TZDateTime.from(when, tz.UTC),
        notificationDetails: _details(channel, category: category),
        androidScheduleMode: await _scheduleMode(),
        title: title,
        body: body,
        payload: payload,
      );
    } catch (e) {
      debugPrint('Could not schedule notification: $e');
    }
  }

  Future<void> _cancel(int id) async {
    if (!_ready) return;
    try {
      await _plugin.cancel(id: id);
    } catch (_) {}
  }

  // ---------------------------------------------------------------- timers

  /// Sets up all notifications for a timer based on its current state.
  Future<void> syncTimer(CookingTimer t) async {
    final id = t.id;
    if (id == null || !_ready) return;
    await cancelTimer(id);
    final who = t.customerName.isEmpty ? t.title : '${t.customerName} – ${t.title}';

    if (t.status == TimerStatus.running && t.endsAt != null) {
      await _schedule(
        id: _timerEndId(id),
        when: t.endsAt!,
        title: 'Lechon is done! 🐷',
        body: '$who: the cooking timer has finished.',
        channel: _timerChannel,
        category: AndroidNotificationCategory.alarm,
        payload: 'timer:$id',
      );
      await _showRunning(t, who);
    } else if (t.status == TimerStatus.scheduled && t.scheduledStart != null) {
      await _schedule(
        id: _timerStartId(id),
        when: t.scheduledStart!,
        title: 'Time to start cooking',
        body: '$who: start the ${Fmt.durationShort(t.durationMinutes)} timer now.',
        channel: _timerChannel,
        category: AndroidNotificationCategory.reminder,
        payload: 'timer:$id',
      );
    }
  }

  /// A silent notification with a live countdown while the timer runs.
  Future<void> _showRunning(CookingTimer t, String who) async {
    final left = t.remaining();
    if (left <= Duration.zero) return;
    try {
      await _plugin.show(
        id: _timerRunningId(t.id!),
        title: 'Cooking: $who',
        body: 'Done at ${Fmt.time(t.endsAt!)}',
        payload: 'timer:${t.id}',
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            _runningChannel.id,
            _runningChannel.name,
            channelDescription: _runningChannel.description,
            importance: Importance.low,
            priority: Priority.low,
            playSound: false,
            enableVibration: false,
            onlyAlertOnce: true,
            ongoing: true,
            autoCancel: false,
            usesChronometer: true,
            chronometerCountDown: true,
            when: t.endsAt!.millisecondsSinceEpoch,
            timeoutAfter: left.inMilliseconds,
            category: AndroidNotificationCategory.status,
            color: _brand,
          ),
        ),
      );
    } catch (e) {
      debugPrint('Could not show running timer: $e');
    }
  }

  Future<void> cancelTimer(int timerId) async {
    await _cancel(_timerEndId(timerId));
    await _cancel(_timerStartId(timerId));
    await _cancel(_timerRunningId(timerId));
  }

  // ---------------------------------------------------------------- orders

  /// Schedules (or clears) the "order due soon" reminder.
  Future<void> syncOrderReminder(Order o, int minutesBefore) async {
    final id = o.id;
    if (id == null || !_ready) return;
    if (!o.isActive || minutesBefore <= 0) {
      await _cancel(_orderReminderId(id));
      return;
    }
    final when = o.neededAt.subtract(Duration(minutes: minutesBefore));
    await _schedule(
      id: _orderReminderId(id),
      when: when,
      title: 'Order due ${Fmt.reminderLabel(minutesBefore)}',
      body: '${o.customerName} · ${o.fulfillment.label} at '
          '${Fmt.time(o.neededAt)} (${Fmt.dayLabel(o.neededAt)})',
      channel: _orderChannel,
      category: AndroidNotificationCategory.reminder,
      payload: 'order:$id',
    );
  }

  Future<void> cancelOrderReminder(int orderId) =>
      _cancel(_orderReminderId(orderId));

  // ---------------------------------------------------------------- misc

  Future<void> showTest() async {
    if (!_ready) return;
    await _plugin.show(
      id: 1,
      title: 'Bongzchon',
      body: 'Notifications are working. 🐷',
      notificationDetails: _details(_orderChannel),
    );
  }

  Future<void> cancelAll() async {
    if (!_ready) return;
    try {
      await _plugin.cancelAll();
    } catch (_) {}
  }
}
