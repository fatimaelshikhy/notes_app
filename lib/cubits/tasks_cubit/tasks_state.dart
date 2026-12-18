part of 'tasks_cubit.dart';

@immutable
abstract class TasksState {}

class TasksInitial extends TasksState {}

class TasksSuccess extends TasksState {}

/// The task is saved, but its reminder will not work.
class TasksReminderProblem extends TasksState {
  TasksReminderProblem(this.message);

  final String message;
}
