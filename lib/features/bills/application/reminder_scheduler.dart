import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:material_ui/material_ui.dart';
import 'package:timezone/timezone.dart' as tz;

/// A notification ready to schedule: text is already translated.
@immutable
class ScheduledReminder {
  const ScheduledReminder({required this.id, required this.at, required this.title, required this.body});

  final int id;
  final DateTime at;
  final String title;
  final String body;
}

/// Text for the Android notification channel.
@immutable
class ReminderChannel {
  const ReminderChannel({required this.name, required this.description});

  final String name;
  final String description;
}

/// Schedules bill reminders as local notifications. Nothing is sent over
/// the network. Replaced with a fake in tests.
abstract class ReminderScheduler {
  /// Replaces every scheduled reminder with [reminders].
  Future<void> replaceAll(List<ScheduledReminder> reminders, ReminderChannel channel);

  /// Asks for notification permission where the platform requires it.
  /// Returns whether notifications are allowed.
  Future<bool> requestPermission();
}

/// [ReminderScheduler] backed by flutter_local_notifications.
class LocalNotificationScheduler implements ReminderScheduler {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _initialised = false;

  static const _channelId = 'bill_reminders';

  Future<void> _init() async {
    if (_initialised) return;
    await _plugin.initialize(
      settings: const InitializationSettings(android: AndroidInitializationSettings('ic_stat_mybudgetly')),
    );
    _initialised = true;
  }

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  @override
  Future<void> replaceAll(List<ScheduledReminder> reminders, ReminderChannel channel) async {
    await _init();
    await _plugin.cancelAll();
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        channel.name,
        channelDescription: channel.description,
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
        category: AndroidNotificationCategory.reminder,
        // Hide the bill name on a locked screen.
        visibility: NotificationVisibility.private,
        color: const Color(0xFF10B981),
      ),
    );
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
        // Inexact alarms need no special permission; a reminder a few
        // minutes late is fine.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }

  @override
  Future<bool> requestPermission() async {
    await _init();
    final android = _android;
    if (android == null) return true;
    if (await android.areNotificationsEnabled() ?? false) return true;
    return await android.requestNotificationsPermission() ?? false;
  }
}
