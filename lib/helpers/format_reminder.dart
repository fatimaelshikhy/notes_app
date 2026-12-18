import 'package:intl/intl.dart';

/// For example: 20 Dec, 6:30 PM
String formatReminder(DateTime reminder) {
  return DateFormat('d MMM, h:mm a').format(reminder);
}
