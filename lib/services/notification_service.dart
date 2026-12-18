import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

/// The only file that knows the notifications package.
/// Errors are caught here, so a problem with a reminder never stops the app.
class NotificationService {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  // null on other platforms. Reminders work only on Android.
  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  /// Called once, before the app opens. Does not ask for any permission.
  Future<void> init() async {
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          // The name of the file in android/app/src/main/res/drawable/.
          android: AndroidInitializationSettings('ic_notification'),
        ),
      );
      tz.initializeTimeZones();
      final timezone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(timezone.identifier));
    } catch (error) {
      debugPrint('Notifications are not ready: $error');
    }
  }

  /// Returns true if the app can show notifications.
  /// Android shows its question only if the user did not answer it before.
  Future<bool> requestPermission() async {
    try {
      return await _android?.requestNotificationsPermission() ?? false;
    } catch (error) {
      debugPrint('Could not ask for the permission: $error');
      return false;
    }
  }

  /// Returns true if Android accepted the reminder.
  /// An old reminder with the same [id] is replaced.
  Future<bool> schedule({
    required int id,
    required String title,
    required DateTime dateTime,
  }) async {
    try {
      final canBeExact =
          await _android?.canScheduleExactNotifications() ?? false;
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: 'Task reminder',
        scheduledDate: tz.TZDateTime.from(dateTime, tz.local),
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'task_reminders',
            'Task reminders',
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
        // An inexact reminder still arrives, but it may be late.
        androidScheduleMode: canBeExact
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
      );
      return true;
    } catch (error) {
      debugPrint('Could not schedule the reminder: $error');
      return false;
    }
  }

  Future<void> cancel(int id) async {
    try {
      await _plugin.cancel(id: id);
    } catch (error) {
      debugPrint('Could not cancel the reminder: $error');
    }
  }
}
