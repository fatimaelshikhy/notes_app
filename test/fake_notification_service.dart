import 'package:notes_app/services/notification_service.dart';

/// Used in the tests in place of the real service.
/// It keeps the reminders in a map and never talks to Android.
class FakeNotificationService implements NotificationService {
  final Map<int, DateTime> scheduled = {};
  final Map<int, String> titles = {};
  int permissionRequests = 0;

  // The answers of the fake Android.
  bool isAllowed = true;
  bool canSchedule = true;

  // Let a test look at Hive at the moment of the call.
  void Function()? onRequestPermission;
  void Function()? onCancel;

  // Waits for this before scheduling.
  Future<void> Function()? onSchedule;

  @override
  Future<void> init() async {}

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    onRequestPermission?.call();
    return isAllowed;
  }

  @override
  Future<bool> schedule({
    required int id,
    required String title,
    required DateTime dateTime,
  }) async {
    await onSchedule?.call();
    if (!canSchedule) return false;
    scheduled[id] = dateTime;
    titles[id] = title;
    return true;
  }

  @override
  Future<void> cancel(int id) async {
    onCancel?.call();
    scheduled.remove(id);
  }
}
