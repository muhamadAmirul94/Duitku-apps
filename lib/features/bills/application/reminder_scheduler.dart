import 'dart:async';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:material_ui/material_ui.dart';
import 'package:timezone/timezone.dart' as tz;

/// A notification ready to schedule: text is already translated.
@immutable
class ScheduledReminder {
  const ScheduledReminder({
    required this.id,
    required this.at,
    required this.title,
    required this.body,
    this.route,
  });

  final int id;
  final DateTime at;
  final String title;
  final String body;

  /// The app screen to open when the notification is tapped (a route path such as `/debt/3`).
  final String? route;
}

/// Text for the Android notification channel.
@immutable
class ReminderChannel {
  const ReminderChannel({required this.name, required this.description});

  final String name;
  final String description;
}

/// Schedules bill and debt reminders as local notifications. Nothing is sent over the network.
/// Replaced with a fake in tests.
abstract class ReminderScheduler {
  /// Replaces every scheduled (not yet shown) reminder with [reminders]. Notifications already
  /// on screen stay.
  Future<void> replaceAll(List<ScheduledReminder> reminders, ReminderChannel channel);

  /// Shows [reminder] now (a celebration or a change the user should hear about).
  Future<void> showNow(ScheduledReminder reminder, ReminderChannel channel);

  /// Asks for notification permission where the platform requires it.
  /// Returns whether notifications are allowed.
  Future<bool> requestPermission();

  /// Routes of notifications the user taps while the app is running.
  Stream<String> get taps;

  /// The route of the notification that started the app, given once.
  Future<String?> takeLaunchRoute();
}

/// [ReminderScheduler] backed by flutter_local_notifications.
class LocalNotificationScheduler implements ReminderScheduler {
  final _plugin = FlutterLocalNotificationsPlugin();
  final _taps = StreamController<String>.broadcast();
  bool _initialised = false;
  bool _launchTaken = false;

  static const _channelId = 'bill_reminders';

  Future<void> _init() async {
    if (_initialised) return;
    await _plugin.initialize(
      settings: const InitializationSettings(android: AndroidInitializationSettings('ic_stat_mybudgetly')),
      onDidReceiveNotificationResponse: (response) {
        final route = response.payload;
        if (route != null && route.isNotEmpty) _taps.add(route);
      },
    );
    _initialised = true;
  }

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  NotificationDetails _details(ReminderChannel channel) => NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      channel.name,
      channelDescription: channel.description,
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
      category: AndroidNotificationCategory.reminder,
      // Hide the text on a locked screen.
      visibility: NotificationVisibility.private,
      color: const Color(0xFF10B981),
    ),
  );

  @override
  Future<void> replaceAll(List<ScheduledReminder> reminders, ReminderChannel channel) async {
    await _init();
    await _plugin.cancelAllPendingNotifications();
    final details = _details(channel);
    for (final r in reminders) {
      // The plugin rejects past times; skip one that passed while planning.
      if (!r.at.isAfter(DateTime.now())) continue;
      await _plugin.zonedSchedule(
        id: r.id,
        title: r.title,
        body: r.body,
        // An absolute instant: the local time converted to UTC.
        scheduledDate: tz.TZDateTime.from(r.at, tz.UTC),
        notificationDetails: details,
        payload: r.route,
        // Inexact alarms need no special permission; a reminder a few
        // minutes late is fine.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }

  @override
  Future<void> showNow(ScheduledReminder reminder, ReminderChannel channel) async {
    await _init();
    await _plugin.show(
      id: reminder.id,
      title: reminder.title,
      body: reminder.body,
      notificationDetails: _details(channel),
      payload: reminder.route,
    );
  }

  @override
  Future<bool> requestPermission() async {
    await _init();
    final android = _android;
    if (android == null) return true;
    if (await android.areNotificationsEnabled() ?? false) return true;
    return await android.requestNotificationsPermission() ?? false;
  }

  @override
  Stream<String> get taps {
    unawaited(_init());
    return _taps.stream;
  }

  @override
  Future<String?> takeLaunchRoute() async {
    if (_launchTaken) return null;
    _launchTaken = true;
    await _init();
    final details = await _plugin.getNotificationAppLaunchDetails();
    if (details == null || !details.didNotificationLaunchApp) return null;
    final route = details.notificationResponse?.payload;
    return route == null || route.isEmpty ? null : route;
  }
}
