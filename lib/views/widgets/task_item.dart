import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:notes_app/constants.dart';
import 'package:notes_app/cubits/tasks_cubit/tasks_cubit.dart';
import 'package:notes_app/helpers/format_reminder.dart';
import 'package:notes_app/helpers/text_direction.dart';
import 'package:notes_app/models/sub_task_model.dart';
import 'package:notes_app/models/task_model.dart';
import 'package:notes_app/views/widgets/confirm_dialog.dart';
import 'package:notes_app/views/widgets/task_sheet.dart';

class TaskItem extends StatelessWidget {
  const TaskItem({
    super.key,
    required this.task,
    required this.isExpanded,
    required this.onToggleExpanded,
  });

  final TaskModel task;
  final bool isExpanded;
  final VoidCallback onToggleExpanded;

  /// Shows a message if [result] is false, which means Hive did not save.
  Future<void> checkResult(BuildContext context, Future<bool> result) async {
    final messenger = ScaffoldMessenger.of(context);
    if (await result) return;
    messenger.showSnackBar(
      const SnackBar(content: Text('Could not save the change')),
    );
  }

  Future<void> deleteTask(BuildContext context) async {
    final tasksCubit = BlocProvider.of<TasksCubit>(context);
    final isConfirmed = await showConfirmDialog(
      context,
      title: 'Delete task?',
      message: 'This task will be deleted forever.',
      confirmText: 'Delete',
    );
    if (!isConfirmed || !context.mounted) return;
    await checkResult(context, tasksCubit.deleteTask(task));
  }

  @override
  Widget build(BuildContext context) {
    final tasksCubit = BlocProvider.of<TasksCubit>(context);

    // Mirrors the whole card if the title is Arabic, so the checkbox stays
    // next to the text. The subtasks follow the direction of their task.
    return Directionality(
      textDirection: getTextDirection(task.title),
      child: Opacity(
        opacity: task.isDone ? .6 : 1,
        child: Material(
          color: Colors.white.withValues(alpha: .08),
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => showTaskSheet(context, task: task),
            onLongPress: () => deleteTask(context),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                children: [
                  Row(
                    children: [
                      buildCheckbox(
                        isDone: task.isDone,
                        onChanged: () =>
                            checkResult(context, tasksCubit.toggleTask(task)),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            buildText(task.title, fontSize: 17),
                            if (task.reminder != null && !task.isDone)
                              buildReminder(context, task.reminder!),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (task.subTasks.isNotEmpty) ...buildCounter(),
                    ],
                  ),
                  if (isExpanded)
                    for (final subTask in task.subTasks)
                      buildSubTask(context, tasksCubit, subTask),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget buildReminder(BuildContext context, DateTime reminder) {
    // Compared with the clock every time the card is built.
    final isOverdue = !reminder.isAfter(DateTime.now());
    final color =
        isOverdue ? Theme.of(context).colorScheme.error : kPrimaryColor;
    final time = formatReminder(reminder);

    return Row(
      children: [
        Icon(Icons.notifications_none, size: 16, color: color),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            isOverdue ? 'Overdue · $time' : time,
            // Without this, an Arabic card mixes the order of the time.
            textDirection: TextDirection.ltr,
            style: TextStyle(fontSize: 13, color: color),
          ),
        ),
      ],
    );
  }

  List<Widget> buildCounter() {
    final doneCount = task.subTasks.where((subTask) => subTask.isDone).length;

    return [
      Text(
        '$doneCount / ${task.subTasks.length}',
        // Without this, an Arabic card shows 1 / 4 as 4 / 1.
        textDirection: TextDirection.ltr,
        // In a completed task, the whole card is already faded.
        style: TextStyle(
          color: Colors.white.withValues(alpha: task.isDone ? 1 : .7),
        ),
      ),
      IconButton(
        onPressed: onToggleExpanded,
        tooltip: isExpanded ? 'Hide subtasks' : 'Show subtasks',
        icon: Icon(isExpanded ? Icons.expand_less : Icons.expand_more),
      ),
    ];
  }

  Widget buildSubTask(
    BuildContext context,
    TasksCubit tasksCubit,
    SubTaskModel subTask,
  ) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 36, end: 8),
      child: Row(
        children: [
          buildCheckbox(
            isDone: subTask.isDone,
            onChanged: () =>
                checkResult(context, tasksCubit.toggleSubTask(task, subTask)),
          ),
          Expanded(
            child: buildText(
              subTask.title,
              fontSize: 15,
              // In a completed task, the whole card is already faded.
              isFaded: subTask.isDone && !task.isDone,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildCheckbox({
    required bool isDone,
    required VoidCallback onChanged,
  }) {
    return Checkbox(
      value: isDone,
      onChanged: (value) => onChanged(),
      activeColor: kPrimaryColor,
      checkColor: Colors.black,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
    );
  }

  Widget buildText(
    String text, {
    required double fontSize,
    bool isFaded = false,
  }) {
    return Text(
      text,
      style: TextStyle(
        fontSize: fontSize,
        color: Colors.white.withValues(alpha: isFaded ? .6 : 1),
      ),
    );
  }
}
