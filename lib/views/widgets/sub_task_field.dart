import 'package:flutter/material.dart';
import 'package:notes_app/constants.dart';
import 'package:notes_app/helpers/text_direction.dart';
import 'package:notes_app/models/sub_task_model.dart';

/// One subtask while it is being edited. Nothing here is saved in Hive.
class SubTaskRow {
  SubTaskRow({String title = '', this.isDone = false})
      : controller = TextEditingController(text: title);

  final TextEditingController controller;
  final FocusNode focusNode = FocusNode();
  bool isDone;

  String get title => controller.text.trim();

  SubTaskModel toModel() => SubTaskModel(title: title, isDone: isDone);

  void dispose() {
    controller.dispose();
    focusNode.dispose();
  }
}

class SubTaskField extends StatelessWidget {
  const SubTaskField({
    super.key,
    required this.row,
    required this.onChanged,
    required this.onToggle,
    required this.onEnter,
    required this.onRemove,
  });

  final SubTaskRow row;
  final VoidCallback onChanged;
  final VoidCallback onToggle;
  final VoidCallback onEnter;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Checkbox(
          value: row.isDone,
          onChanged: (value) => onToggle(),
          activeColor: kPrimaryColor,
          checkColor: Colors.black,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
        ),
        Expanded(
          child: TextField(
            controller: row.controller,
            focusNode: row.focusNode,
            onChanged: (text) => onChanged(),
            // Replaces the default action, which closes the keyboard.
            onEditingComplete: onEnter,
            textInputAction: TextInputAction.next,
            keyboardType: TextInputType.text,
            maxLines: null,
            textDirection: getTextDirection(row.controller.text),
            cursorColor: kPrimaryColor,
            style: const TextStyle(fontSize: 16),
            decoration: const InputDecoration(
              hintText: 'Subtask',
              border: InputBorder.none,
            ),
          ),
        ),
        IconButton(
          onPressed: onRemove,
          tooltip: 'Remove subtask',
          icon: const Icon(Icons.close, size: 20),
        ),
      ],
    );
  }
}
