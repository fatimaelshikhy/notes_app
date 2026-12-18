import 'package:flutter/material.dart';
import 'package:notes_app/constants.dart';
import 'package:notes_app/helpers/format_reminder.dart';

/// Shows the reminder of the task sheet, and opens the pickers to change it.
class ReminderButton extends StatelessWidget {
  const ReminderButton({
    super.key,
    required this.reminder,
    required this.onChanged,
  });

  final DateTime? reminder;

  /// Called with the new time, or with null to remove the reminder.
  final ValueChanged<DateTime?> onChanged;

  Future<void> pickReminder(BuildContext context) async {
    // Closes the keyboard, so it does not cover the pickers.
    FocusManager.instance.primaryFocus?.unfocus();

    final now = DateTime.now();
    final oldReminder = reminder;
    // The pickers start from the old time, or from one hour after now.
    final start = oldReminder != null && oldReminder.isAfter(now)
        ? oldReminder
        : now.add(const Duration(hours: 1));

    final date = await showDatePicker(
      context: context,
      initialDate: start,
      firstDate: now,
      lastDate: DateTime(now.year + 1, now.month, now.day),
    );
    // null means the user cancelled.
    if (date == null || !context.mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(start),
    );
    if (time == null) return;

    onChanged(
      DateTime(date.year, date.month, date.day, time.hour, time.minute),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reminder = this.reminder;

    return Row(
      children: [
        Flexible(
          child: TextButton.icon(
            onPressed: () => pickReminder(context),
            style: TextButton.styleFrom(foregroundColor: kPrimaryColor),
            icon: const Icon(Icons.notifications_none),
            label: Text(
              reminder == null ? 'Set reminder' : formatReminder(reminder),
            ),
          ),
        ),
        if (reminder != null)
          IconButton(
            onPressed: () => onChanged(null),
            tooltip: 'Remove reminder',
            icon: const Icon(Icons.close, size: 20),
          ),
      ],
    );
  }
}
