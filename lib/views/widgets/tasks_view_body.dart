import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:notes_app/cubits/tasks_cubit/tasks_cubit.dart';
import 'package:notes_app/models/task_model.dart';
import 'package:notes_app/views/widgets/task_item.dart';

class TasksViewBody extends StatefulWidget {
  const TasksViewBody({super.key});

  @override
  State<TasksViewBody> createState() => _TasksViewBodyState();
}

class _TasksViewBodyState extends State<TasksViewBody> {
  // The Hive keys of the open cards. They are kept here, not inside the cards,
  // because a card is removed from memory when it scrolls off the screen.
  final Set<dynamic> expandedTaskKeys = {};
  bool isCompletedOpen = true;
  late final AppLifecycleListener lifecycleListener;

  @override
  void initState() {
    super.initState();
    BlocProvider.of<TasksCubit>(context).fetchAllTasks();
    // A reminder may pass while the app is in the background, so the cards
    // are built again when the user comes back.
    lifecycleListener = AppLifecycleListener(onResume: () => setState(() {}));
  }

  @override
  void dispose() {
    lifecycleListener.dispose();
    super.dispose();
  }

  void toggleExpanded(TaskModel task) {
    setState(() {
      // remove() returns false if the key was not there.
      if (!expandedTaskKeys.remove(task.key)) expandedTaskKeys.add(task.key);
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: BlocBuilder<TasksCubit, TasksState>(
        builder: (context, state) {
          final tasksCubit = BlocProvider.of<TasksCubit>(context);
          final activeTasks = tasksCubit.activeTasks;
          final completedTasks = tasksCubit.completedTasks;

          return CustomScrollView(
            slivers: [
              const SliverPadding(
                padding: EdgeInsets.fromLTRB(24, 24, 24, 16),
                sliver: SliverToBoxAdapter(
                  child: Text('Tasks', style: TextStyle(fontSize: 28)),
                ),
              ),
              if (activeTasks.isEmpty && completedTasks.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(child: Text('No tasks yet')),
                ),
              buildTasks(activeTasks),
              if (completedTasks.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: buildCompletedHeader(completedTasks.length),
                ),
                if (isCompletedOpen) buildTasks(completedTasks),
              ],
              // Keeps the + button away from the last card.
              const SliverToBoxAdapter(child: SizedBox(height: 96)),
            ],
          );
        },
      ),
    );
  }

  Widget buildTasks(List<TaskModel> tasks) {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      sliver: SliverList.builder(
        itemCount: tasks.length,
        itemBuilder: (context, index) {
          final task = tasks[index];
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: TaskItem(
              key: ValueKey(task.key),
              task: task,
              isExpanded: expandedTaskKeys.contains(task.key),
              onToggleExpanded: () => toggleExpanded(task),
            ),
          );
        },
      ),
    );
  }

  Widget buildCompletedHeader(int count) {
    final color = Colors.white.withValues(alpha: .6);

    return InkWell(
      onTap: () => setState(() => isCompletedOpen = !isCompletedOpen),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
        child: Row(
          children: [
            Icon(
              isCompletedOpen ? Icons.expand_less : Icons.expand_more,
              color: color,
            ),
            const SizedBox(width: 8),
            Text('Completed $count', style: TextStyle(color: color)),
          ],
        ),
      ),
    );
  }
}
