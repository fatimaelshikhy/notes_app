import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:notes_app/constants.dart';
import 'package:notes_app/cubits/tasks_cubit/tasks_cubit.dart';
import 'package:notes_app/helpers/text_direction.dart';
import 'package:notes_app/models/sub_task_model.dart';
import 'package:notes_app/models/task_model.dart';
import 'package:notes_app/views/widgets/confirm_dialog.dart';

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

    return Opacity(
      opacity: task.isDone ? .6 : 1,
      child: Material(
        color: Colors.white.withValues(alpha: .08),
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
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
                    Expanded(child: buildText(task.title, fontSize: 17)),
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
    );
  }

  List<Widget> buildCounter() {
    final doneCount = task.subTasks.where((subTask) => subTask.isDone).length;

    return [
      Text(
        '$doneCount / ${task.subTasks.length}',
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
      padding: const EdgeInsets.only(left: 36, right: 8),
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
      textDirection: getTextDirection(text),
      style: TextStyle(
        fontSize: fontSize,
        color: Colors.white.withValues(alpha: isFaded ? .6 : 1),
      ),
    );
  }
}
