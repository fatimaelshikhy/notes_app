import 'package:flutter/material.dart';

/// Returns true only if the user presses the confirm button.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmText,
}) async {
  final isConfirmed = await showDialog<bool>(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(confirmText),
          ),
        ],
      );
    },
  );
  // null means the user closed the dialog by tapping outside it.
  return isConfirmed ?? false;
}

/// Asked before leaving the note editor or the task sheet without saving.
Future<bool> showDiscardDialog(BuildContext context) {
  return showConfirmDialog(
    context,
    title: 'Discard changes?',
    message: 'Your changes are not saved.',
    confirmText: 'Discard',
  );
}
