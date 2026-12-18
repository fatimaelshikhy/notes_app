import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:notes_app/constants.dart';
import 'package:notes_app/cubits/tasks_cubit/tasks_cubit.dart';
import 'package:notes_app/helpers/text_direction.dart';
import 'package:notes_app/models/task_model.dart';
import 'package:notes_app/views/widgets/confirm_dialog.dart';
import 'package:notes_app/views/widgets/sub_task_field.dart';

/// Opens the sheet to edit [task], or to add a new task if it is null.
Future<void> showTaskSheet(BuildContext context, {TaskModel? task}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    // Dragging down closes the sheet without asking PopScope.
    enableDrag: false,
    backgroundColor: kSurfaceColor,
    builder: (context) => TaskSheet(task: task),
  );
}

class TaskSheet extends StatefulWidget {
  const TaskSheet({super.key, this.task});

  /// The task to edit, or null to add a new task.
  final TaskModel? task;

  @override
  State<TaskSheet> createState() => _TaskSheetState();
}

class _TaskSheetState extends State<TaskSheet> {
  late final TextEditingController titleController;
  final FocusNode titleFocusNode = FocusNode();

  // A copy of the subtasks. The task itself changes only when we save.
  late final List<SubTaskRow> rows;

  String? errorMessage;
  bool isSaving = false;

  bool get isEditing => widget.task != null;

  // Empty rows are never saved, so they are ignored everywhere.
  List<SubTaskRow> get filledRows =>
      rows.where((row) => row.title.isNotEmpty).toList();

  bool get isEmpty => titleController.text.trim().isEmpty && filledRows.isEmpty;

  bool get hasChanges {
    final task = widget.task;
    if (task == null) return !isEmpty;

    final newRows = filledRows;
    if (titleController.text.trim() != task.title) return true;
    if (newRows.length != task.subTasks.length) return true;
    for (var i = 0; i < newRows.length; i++) {
      if (newRows[i].title != task.subTasks[i].title) return true;
      if (newRows[i].isDone != task.subTasks[i].isDone) return true;
    }
    return false;
  }

  @override
  void initState() {
    super.initState();
    final task = widget.task;
    titleController = TextEditingController(text: task?.title);
    rows = [
      if (task != null)
        for (final subTask in task.subTasks)
          SubTaskRow(title: subTask.title, isDone: subTask.isDone),
    ];
  }

  @override
  void dispose() {
    titleController.dispose();
    titleFocusNode.dispose();
    for (final row in rows) {
      row.dispose();
    }
    super.dispose();
  }

  /// Adds an empty row at [index] and moves the cursor to it.
  void addRow(int index) {
    // If the next row is already empty, use it.
    if (index < rows.length && rows[index].title.isEmpty) {
      rows[index].focusNode.requestFocus();
      return;
    }
    final row = SubTaskRow();
    setState(() => rows.insert(index, row));
    row.focusNode.requestFocus();
  }

  void pressEnterInRow(SubTaskRow row) {
    if (row.title.isEmpty) return;
    addRow(rows.indexOf(row) + 1);
  }

  void removeRow(SubTaskRow row) {
    final index = rows.indexOf(row);
    // Move the cursor first, so the keyboard stays open.
    if (row.focusNode.hasFocus) {
      final previousFocusNode =
          index == 0 ? titleFocusNode : rows[index - 1].focusNode;
      previousFocusNode.requestFocus();
    }
    setState(() {
      rows.removeAt(index);
      errorMessage = null;
    });
    // The text field still uses the row until the next frame is built.
    WidgetsBinding.instance.addPostFrameCallback((_) => row.dispose());
  }

  void onTextChanged() {
    // Updates the text direction and hasChanges, and hides the old message.
    setState(() => errorMessage = null);
  }

  Future<void> saveTask() async {
    if (isSaving) return;
    if (isEmpty) {
      isEditing ? showError('Task is empty') : Navigator.pop(context);
      return;
    }

    isSaving = true;
    final tasksCubit = BlocProvider.of<TasksCubit>(context);
    final task = widget.task;
    final title = titleController.text;
    final subTasks = filledRows.map((row) => row.toModel()).toList();
    final bool isSaved;
    if (task == null) {
      isSaved = await tasksCubit.addTask(title: title, subTasks: subTasks);
    } else {
      isSaved = await tasksCubit.updateTask(
        task,
        title: title,
        subTasks: subTasks,
      );
    }
    isSaving = false;

    if (!mounted) return;
    isSaved ? Navigator.pop(context) : showError('Could not save the task');
  }

  // Shown inside the sheet, because a SnackBar would be hidden behind it.
  void showError(String message) => setState(() => errorMessage = message);

  Future<void> confirmExit() async {
    final isConfirmed = await showConfirmDialog(
      context,
      title: 'Discard changes?',
      message: 'Your changes are not saved.',
      confirmText: 'Discard',
    );
    if (isConfirmed && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !hasChanges,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) confirmExit();
      },
      child: Padding(
        // The height of the keyboard, so the sheet sits above it.
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(12, 16, 12, 0),
                  child: Column(
                    children: [
                      buildTitleField(),
                      for (final row in rows)
                        SubTaskField(
                          // Keeps each field with its own row when a row is
                          // added or removed in the middle.
                          key: ObjectKey(row),
                          row: row,
                          onChanged: onTextChanged,
                          onToggle: () {
                            setState(() => row.isDone = !row.isDone);
                          },
                          onEnter: () => pressEnterInRow(row),
                          onRemove: () => removeRow(row),
                        ),
                    ],
                  ),
                ),
              ),
              buildBottomRow(),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildTitleField() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: TextField(
        controller: titleController,
        focusNode: titleFocusNode,
        autofocus: !isEditing,
        onChanged: (text) => onTextChanged(),
        onEditingComplete: () => addRow(0),
        textInputAction: TextInputAction.next,
        keyboardType: TextInputType.text,
        maxLines: null,
        textDirection: getTextDirection(titleController.text),
        cursorColor: kPrimaryColor,
        style: const TextStyle(fontSize: 20),
        decoration: const InputDecoration(
          hintText: 'Task',
          border: InputBorder.none,
        ),
      ),
    );
  }

  Widget buildBottomRow() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 4, 12, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              errorMessage ?? '',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
          TextButton(
            onPressed: saveTask,
            style: TextButton.styleFrom(foregroundColor: kPrimaryColor),
            child: const Text('Done', style: TextStyle(fontSize: 17)),
          ),
        ],
      ),
    );
  }
}
