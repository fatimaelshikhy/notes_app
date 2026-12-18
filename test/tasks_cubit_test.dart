import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:notes_app/constants.dart';
import 'package:notes_app/cubits/tasks_cubit/tasks_cubit.dart';
import 'package:notes_app/models/sub_task_model.dart';
import 'package:notes_app/models/task_model.dart';

void main() {
  late Directory tempDir;
  late TasksCubit cubit;

  setUpAll(() {
    Hive.registerAdapter(TaskModelAdapter());
    Hive.registerAdapter(SubTaskModelAdapter());
  });

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('tasks_cubit_test');
    Hive.init(tempDir.path);
    await Hive.openBox<TaskModel>(kTasksBox);
    cubit = TasksCubit()..fetchAllTasks();
  });

  tearDown(() async {
    await cubit.close();
    await Hive.close();
    await tempDir.delete(recursive: true);
  });

  /// Closes the box and reads it from the disk again, like an app restart.
  Future<void> restart() async {
    await Hive.box<TaskModel>(kTasksBox).close();
    await Hive.openBox<TaskModel>(kTasksBox);
    cubit.fetchAllTasks();
  }

  Future<TaskModel> addTask(String title, List<String> subTasks) async {
    await cubit.addTask(
      title: title,
      subTasks: [for (final text in subTasks) SubTaskModel(title: text)],
    );
    return cubit.tasks!.first;
  }

  List<bool> doneList(TaskModel task) =>
      task.subTasks.map((subTask) => subTask.isDone).toList();

  group('saving', () {
    test('a task and its subtasks are still there after a restart', () async {
      await addTask('Shopping', ['milk', 'bread']);
      await restart();

      final task = cubit.tasks!.single;
      expect(task.title, 'Shopping');
      expect(task.isDone, isFalse);
      expect(task.subTasks.map((subTask) => subTask.title), ['milk', 'bread']);
    });

    test('a changed subtask is saved inside the same task', () async {
      await addTask('Shopping', ['milk', 'bread']);
      await restart();
      final task = cubit.tasks!.single;
      await cubit.toggleSubTask(task, task.subTasks[1]);
      await restart();

      expect(cubit.tasks, hasLength(1));
      expect(doneList(cubit.tasks!.single), [false, true]);
    });

    test('deleting a task deletes its subtasks with it', () async {
      final task = await addTask('Shopping', ['milk']);
      expect(await cubit.deleteTask(task), isTrue);
      await restart();
      expect(cubit.tasks, isEmpty);
    });

    test('newest task is first, and an edited task stays in its place',
        () async {
      final first = await addTask('first', []);
      await addTask('second', []);
      await cubit.updateTask(first, title: 'first edited', subTasks: []);

      expect(cubit.tasks!.map((task) => task.title),
          ['second', 'first edited']);
    });

    test('empty subtasks are ignored', () async {
      final task = await addTask('  Shopping ', ['milk', '', '  ']);
      expect(task.title, 'Shopping');
      expect(task.subTasks, hasLength(1));
    });

    test('subtasks without a title are saved as Subtask list', () async {
      final task = await addTask(' ', ['milk']);
      expect(task.title, 'Subtask list');
    });

    test('nothing is saved when everything is empty', () async {
      expect(
        await cubit.addTask(title: ' ', subTasks: [SubTaskModel(title: '')]),
        isFalse,
      );
      expect(cubit.tasks, isEmpty);

      final task = await addTask('Gym', []);
      expect(await cubit.updateTask(task, title: '', subTasks: []), isFalse);
      await restart();
      expect(cubit.tasks!.single.title, 'Gym');
    });

    test('returns false when Hive fails', () async {
      await Hive.box<TaskModel>(kTasksBox).close();
      expect(await cubit.addTask(title: 'Gym', subTasks: []), isFalse);
    });
  });

  group('completion rules', () {
    test('a task without subtasks is completed, and then active again',
        () async {
      final task = await addTask('Gym', []);

      await cubit.toggleTask(task);
      expect(cubit.completedTasks, [task]);
      expect(cubit.activeTasks, isEmpty);

      await cubit.toggleTask(task);
      expect(cubit.completedTasks, isEmpty);
      expect(cubit.activeTasks, [task]);
    });

    test('completing a task completes all its subtasks, and back', () async {
      final task = await addTask('Shopping', ['milk', 'bread']);
      await cubit.toggleSubTask(task, task.subTasks.first);

      await cubit.toggleTask(task);
      expect(task.isDone, isTrue);
      expect(doneList(task), [true, true]);

      await cubit.toggleTask(task);
      expect(task.isDone, isFalse);
      expect(doneList(task), [false, false]);
    });

    test('completing the last subtask completes the task', () async {
      final task = await addTask('Shopping', ['milk', 'bread']);

      await cubit.toggleSubTask(task, task.subTasks[0]);
      expect(task.isDone, isFalse);

      await cubit.toggleSubTask(task, task.subTasks[1]);
      expect(task.isDone, isTrue);
      await restart();
      expect(cubit.completedTasks, hasLength(1));
    });

    test('unchecking one subtask makes the task active again', () async {
      final task = await addTask('Shopping', ['milk', 'bread']);
      await cubit.toggleTask(task);

      await cubit.toggleSubTask(task, task.subTasks[0]);
      expect(task.isDone, isFalse);
      expect(doneList(task), [false, true]);
    });

    test('editing the subtasks updates the task', () async {
      final task = await addTask('Shopping', ['milk']);
      await cubit.toggleTask(task);

      await cubit.updateTask(task, title: 'Shopping', subTasks: [
        ...task.subTasks,
        SubTaskModel(title: 'bread'),
      ]);
      expect(task.isDone, isFalse);

      await cubit.updateTask(task, title: 'Shopping', subTasks: [
        SubTaskModel(title: 'milk', isDone: true),
      ]);
      expect(task.isDone, isTrue);
    });

    test('a completed task stays completed after removing its subtasks',
        () async {
      final task = await addTask('Shopping', ['milk']);
      await cubit.toggleTask(task);
      await cubit.updateTask(task, title: 'Shopping', subTasks: []);
      expect(task.isDone, isTrue);
    });
  });
}
