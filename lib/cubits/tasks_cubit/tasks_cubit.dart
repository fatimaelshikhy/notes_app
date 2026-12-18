import 'package:bloc/bloc.dart';
import 'package:hive/hive.dart';
import 'package:meta/meta.dart';
import 'package:notes_app/constants.dart';
import 'package:notes_app/models/sub_task_model.dart';
import 'package:notes_app/models/task_model.dart';

part 'tasks_state.dart';

class TasksCubit extends Cubit<TasksState> {
  TasksCubit() : super(TasksInitial());

  // All the tasks, newest first.
  List<TaskModel>? tasks;

  List<TaskModel> get activeTasks =>
      (tasks ?? []).where((task) => !task.isDone).toList();

  List<TaskModel> get completedTasks =>
      (tasks ?? []).where((task) => task.isDone).toList();

  void fetchAllTasks() {
    var tasksBox = Hive.box<TaskModel>(kTasksBox);

    // Hive keeps the order of adding, so the newest task is the last one.
    tasks = tasksBox.values.toList().reversed.toList();
    emit(TasksSuccess());
  }

  // The next five methods return true if Hive saved the change.

  Future<bool> addTask({
    required String title,
    required List<SubTaskModel> subTasks,
  }) async {
    final newSubTasks = _removeEmpty(subTasks);
    if (title.trim().isEmpty && newSubTasks.isEmpty) return false;

    try {
      final task = TaskModel(
        title: _titleOrDefault(title),
        subTasks: newSubTasks,
      );
      _updateIsDone(task);
      await Hive.box<TaskModel>(kTasksBox).add(task);
      fetchAllTasks();
      return true;
    } catch (error, stackTrace) {
      addError(error, stackTrace);
      return false;
    }
  }

  Future<bool> updateTask(
    TaskModel task, {
    required String title,
    required List<SubTaskModel> subTasks,
  }) async {
    final newSubTasks = _removeEmpty(subTasks);
    if (title.trim().isEmpty && newSubTasks.isEmpty) return false;

    task.title = _titleOrDefault(title);
    task.subTasks = newSubTasks;
    _updateIsDone(task);
    return _saveTask(task);
  }

  Future<bool> deleteTask(TaskModel task) async {
    try {
      await task.delete();
      fetchAllTasks();
      return true;
    } catch (error, stackTrace) {
      addError(error, stackTrace);
      return false;
    }
  }

  /// All the subtasks follow their task.
  Future<bool> toggleTask(TaskModel task) {
    task.isDone = !task.isDone;
    for (final subTask in task.subTasks) {
      subTask.isDone = task.isDone;
    }
    return _saveTask(task);
  }

  /// The task follows its subtasks.
  Future<bool> toggleSubTask(TaskModel task, SubTaskModel subTask) {
    subTask.isDone = !subTask.isDone;
    _updateIsDone(task);
    return _saveTask(task);
  }

  // Saves the task together with all its subtasks.
  Future<bool> _saveTask(TaskModel task) async {
    try {
      await task.save();
      fetchAllTasks();
      return true;
    } catch (error, stackTrace) {
      addError(error, stackTrace);
      return false;
    }
  }

  // A task is done when all its subtasks are done.
  // A task without subtasks stays as it is.
  void _updateIsDone(TaskModel task) {
    if (task.subTasks.isEmpty) return;
    task.isDone = task.subTasks.every((subTask) => subTask.isDone);
  }

  String _titleOrDefault(String title) {
    return title.trim().isEmpty ? 'Subtask list' : title.trim();
  }

  List<SubTaskModel> _removeEmpty(List<SubTaskModel> subTasks) {
    return subTasks
        .where((subTask) => subTask.title.trim().isNotEmpty)
        .toList();
  }
}
