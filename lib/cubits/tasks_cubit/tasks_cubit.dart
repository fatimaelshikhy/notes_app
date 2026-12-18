import 'package:bloc/bloc.dart';
import 'package:hive/hive.dart';
import 'package:meta/meta.dart';
import 'package:notes_app/constants.dart';
import 'package:notes_app/models/sub_task_model.dart';
import 'package:notes_app/models/task_model.dart';
import 'package:notes_app/services/notification_service.dart';

part 'tasks_state.dart';

class TasksCubit extends Cubit<TasksState> {
  TasksCubit(this.notificationService) : super(TasksInitial());

  final NotificationService notificationService;

  // All the tasks, newest first.
  List<TaskModel>? tasks;

  List<TaskModel> get activeTasks =>
      (tasks ?? []).where((task) => !task.isDone).toList();

  List<TaskModel> get completedTasks =>
      (tasks ?? []).where((task) => task.isDone).toList();

  void fetchAllTasks() {
    final tasksBox = Hive.box<TaskModel>(kTasksBox);

    // Hive keeps the order of adding, so the newest task is the last one.
    tasks = tasksBox.values.toList().reversed.toList();
    emit(TasksSuccess());
  }

  /// Called when the app opens, because Force stop removes the notifications.
  Future<void> rescheduleReminders() async {
    for (final task in Hive.box<TaskModel>(kTasksBox).values.toList()) {
      // A task deleted during this loop has no key any more.
      if (task.isInBox && _isReminderPending(task)) {
        await _schedule(task.key, task);
      }
    }
  }

  // The next five methods return true if Hive saved the change.
  // If not, the task goes back to the values that are in Hive.
  // A problem with the reminder is sent as TasksReminderProblem.

  Future<bool> addTask({
    required String title,
    required List<SubTaskModel> subTasks,
    DateTime? reminder,
  }) async {
    final newSubTasks = _removeEmpty(subTasks);
    if (title.trim().isEmpty && newSubTasks.isEmpty) return false;

    final task = TaskModel(
      title: _titleOrDefault(title),
      subTasks: newSubTasks,
      reminder: reminder,
    );
    _updateIsDone(task);
    try {
      await Hive.box<TaskModel>(kTasksBox).add(task);
    } catch (error, stackTrace) {
      addError(error, stackTrace);
      return false;
    }
    fetchAllTasks();
    await _updateNotification(task, isNewReminder: reminder != null);
    return true;
  }

  /// A null [reminder] removes the reminder of the task.
  Future<bool> updateTask(
    TaskModel task, {
    required String title,
    required List<SubTaskModel> subTasks,
    DateTime? reminder,
  }) async {
    final newSubTasks = _removeEmpty(subTasks);
    if (title.trim().isEmpty && newSubTasks.isEmpty) return false;

    final isNewReminder = reminder != null && reminder != task.reminder;
    final oldTitle = task.title;
    final oldSubTasks = task.subTasks;
    final oldReminder = task.reminder;
    final oldIsDone = task.isDone;

    task.title = _titleOrDefault(title);
    task.subTasks = newSubTasks;
    task.reminder = reminder;
    _updateIsDone(task);
    final isSaved = await _saveTask(task, isNewReminder: isNewReminder);
    if (!isSaved) {
      task.title = oldTitle;
      task.subTasks = oldSubTasks;
      task.reminder = oldReminder;
      task.isDone = oldIsDone;
    }
    return isSaved;
  }

  Future<bool> deleteTask(TaskModel task) async {
    // Cancel first: the key is lost after deleting, and Hive may give the
    // same key to another task.
    final int id = task.key;
    await notificationService.cancel(id);
    try {
      await task.delete();
    } catch (error, stackTrace) {
      addError(error, stackTrace);
      // The task is still there, so its reminder comes back.
      if (_isReminderPending(task)) await _schedule(id, task);
      return false;
    }
    fetchAllTasks();
    return true;
  }

  /// All the subtasks follow their task.
  Future<bool> toggleTask(TaskModel task) async {
    final oldIsDone = task.isDone;
    final doneSubTasks = task.subTasks
        .where((subTask) => subTask.isDone)
        .toList();

    task.isDone = !task.isDone;
    for (final subTask in task.subTasks) {
      subTask.isDone = task.isDone;
    }
    final isSaved = await _saveTask(task);
    if (!isSaved) {
      task.isDone = oldIsDone;
      for (final subTask in task.subTasks) {
        subTask.isDone = doneSubTasks.contains(subTask);
      }
    }
    return isSaved;
  }

  /// The task follows its subtasks.
  Future<bool> toggleSubTask(TaskModel task, SubTaskModel subTask) async {
    final oldIsDone = task.isDone;

    subTask.isDone = !subTask.isDone;
    _updateIsDone(task);
    final isSaved = await _saveTask(task);
    if (!isSaved) {
      subTask.isDone = !subTask.isDone;
      task.isDone = oldIsDone;
    }
    return isSaved;
  }

  // Saves the task together with all its subtasks.
  Future<bool> _saveTask(TaskModel task, {bool isNewReminder = false}) async {
    try {
      await task.save();
    } catch (error, stackTrace) {
      addError(error, stackTrace);
      return false;
    }
    fetchAllTasks();
    await _updateNotification(task, isNewReminder: isNewReminder);
    return true;
  }

  // Called after every save. It removes the old notification, then sets a new
  // one only if the task still needs it.
  Future<void> _updateNotification(
    TaskModel task, {
    required bool isNewReminder,
  }) async {
    final int id = task.key;
    await notificationService.cancel(id);

    if (!_isReminderPending(task)) {
      // The chosen time passed before the user saved the task.
      if (isNewReminder && !task.isDone) {
        emit(
          TasksReminderProblem('Task saved, but the reminder time has passed.'),
        );
      }
      return;
    }

    final isAllowed = await notificationService.requestPermission();
    // Scheduled even without the permission, because the user may allow
    // notifications later from the phone settings.
    final isScheduled = await _schedule(id, task);
    if (!isAllowed) {
      emit(
        TasksReminderProblem(
          'Task saved. Turn on notifications in phone settings to get reminders.',
        ),
      );
    } else if (!isScheduled) {
      emit(
        TasksReminderProblem('Task saved, but the reminder could not be set.'),
      );
    }
  }

  // Only an active task with a time in the future needs a notification.
  bool _isReminderPending(TaskModel task) {
    final reminder = task.reminder;
    return !task.isDone && reminder != null && reminder.isAfter(DateTime.now());
  }

  // The notification id is the Hive key of the task.
  Future<bool> _schedule(int id, TaskModel task) {
    return notificationService.schedule(
      id: id,
      title: task.title,
      dateTime: task.reminder!,
    );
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
