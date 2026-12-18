import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notes_app/services/notification_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const notifications = MethodChannel(
    'dexterous.com/flutter/local_notifications',
  );
  const timezone = MethodChannel('flutter_timezone');

  // The answers of a fake Android, and the calls that it received.
  late bool canBeExact;
  late bool isBroken;
  late List<MethodCall> calls;

  final tomorrow = DateTime.now().add(const Duration(days: 1));

  setUp(() {
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    canBeExact = true;
    isBroken = false;
    calls = [];
    messenger.setMockMethodCallHandler(timezone, (call) async {
      return 'Africa/Tripoli';
    });
    messenger.setMockMethodCallHandler(notifications, (call) async {
      if (isBroken) throw PlatformException(code: 'broken');
      calls.add(call);
      return switch (call.method) {
        'canScheduleExactNotifications' => canBeExact,
        'initialize' || 'requestNotificationsPermission' => true,
        _ => null,
      };
    });
  });

  Future<bool> schedule(NotificationService service, DateTime dateTime) =>
      service.schedule(id: 5, title: 'Gym', dateTime: dateTime);

  Map<dynamic, dynamic> scheduledReminder() =>
      calls.singleWhere((call) => call.method == 'zonedSchedule').arguments
          as Map<dynamic, dynamic>;

  test('init does not ask for a permission', () async {
    await NotificationService().init();
    expect(calls.map((call) => call.method), ['initialize']);
  });

  test('schedules at the exact time in the phone time zone', () async {
    final service = NotificationService();
    await service.init();
    expect(await schedule(service, tomorrow), isTrue);

    final reminder = scheduledReminder();
    expect(reminder['id'], 5);
    expect(reminder['title'], 'Gym');
    expect(reminder['timeZoneName'], 'Africa/Tripoli');
    expect(
      reminder['platformSpecifics']['scheduleMode'],
      AndroidScheduleMode.exactAllowWhileIdle.name,
    );
  });

  test('uses an inexact time if exact alarms are not allowed', () async {
    canBeExact = false;
    final service = NotificationService();
    await service.init();
    expect(await schedule(service, tomorrow), isTrue);
    expect(
      scheduledReminder()['platformSpecifics']['scheduleMode'],
      AndroidScheduleMode.inexactAllowWhileIdle.name,
    );
  });

  test('a past time returns false and does not crash', () async {
    final service = NotificationService();
    await service.init();
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    expect(await schedule(service, yesterday), isFalse);
  });

  test('errors from Android never leave the service', () async {
    isBroken = true;
    final service = NotificationService();
    await service.init();
    expect(await service.requestPermission(), isFalse);
    expect(await schedule(service, tomorrow), isFalse);
    await service.cancel(5);
  });
}
