import 'package:flutter/material.dart';
import 'package:notes_app/constants.dart';

/// The checkbox of the tasks and the subtasks.
class TaskCheckbox extends StatelessWidget {
  const TaskCheckbox({super.key, required this.isDone, required this.onToggle});

  final bool isDone;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return Checkbox(
      value: isDone,
      onChanged: (value) => onToggle(),
      activeColor: kPrimaryColor,
      checkColor: Colors.black,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
    );
  }
}
