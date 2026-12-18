import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:notes_app/constants.dart';
import 'package:notes_app/cubits/tasks_cubit/tasks_cubit.dart';
import 'package:notes_app/models/sub_task_model.dart';
import 'package:notes_app/models/task_model.dart';

import 'fake_notification_service.dart';

/// Writes a task like the app did before reminders: 3 fields only.
class OldTaskModelAdapter extends TaskModelAdapter {
  @override
  void write(BinaryWriter writer, TaskModel obj) {
    writer
      ..writeByte(3)
      ..writeByte(0)
      ..write(obj.title)
      ..writeByte(1)
      ..write(obj.isDone)
      ..writeByte(2)
      ..write(obj.subTasks);
  }
}

void main() {
  late Directory tempDir;
  late TasksCubit cubit;
  late FakeNotificationService notifications;

  setUpAll(() {
    Hive.registerAdapter(TaskModelAdapter());
    Hive.registerAdapter(SubTaskModelAdapter());
  });

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('tasks_cubit_test');
    Hive.init(tempDir.path);
    await Hive.openBox<TaskModel>(kTasksBox);
    notifications = FakeNotificationService();
    cubit = TasksCubit(notifications)..fetchAllTasks();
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

    test(
      'newest task is first, and an edited task stays in its place',
      () async {
        final first = await addTask('first', []);
        await addTask('second', []);
        await cubit.updateTask(first, title: 'first edited', subTasks: []);

        expect(cubit.tasks!.map((task) => task.title), [
          'second',
          'first edited',
        ]);
      },
    );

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
        await cubit.addTask(
          title: ' ',
          subTasks: [SubTaskModel(title: '')],
        ),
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

  group('when Hive cannot save a change', () {
    late TaskModel task;
    late DateTime reminder;

    setUp(() async {
      reminder = DateTime.now().add(const Duration(days: 1));
      await cubit.addTask(
        title: 'Shopping',
        subTasks: [
          SubTaskModel(title: 'milk', isDone: true),
          SubTaskModel(title: 'bread'),
        ],
        reminder: reminder,
      );
      task = cubit.tasks!.first;
      // A closed box refuses every change.
      await Hive.box<TaskModel>(kTasksBox).close();
    });

    void expectUnchanged() {
      expect(task.title, 'Shopping');
      expect(task.isDone, isFalse);
      expect(doneList(task), [true, false]);
      expect(task.reminder, reminder);
      expect(notifications.scheduled, hasLength(1));
    }

    test('an edited task keeps its old values', () async {
      final isSaved = await cubit.updateTask(
        task,
        title: 'Market',
        subTasks: [SubTaskModel(title: 'juice', isDone: true)],
      );
      expect(isSaved, isFalse);
      expectUnchanged();
    });

    test('a completed task is active again', () async {
      expect(await cubit.toggleTask(task), isFalse);
      expectUnchanged();
    });

    test('a ticked subtask is not ticked any more', () async {
      expect(await cubit.toggleSubTask(task, task.subTasks[1]), isFalse);
      expectUnchanged();
    });
  });

  group('completion rules', () {
    test(
      'a task without subtasks is completed, and then active again',
      () async {
        final task = await addTask('Gym', []);

        await cubit.toggleTask(task);
        expect(cubit.completedTasks, [task]);
        expect(cubit.activeTasks, isEmpty);

        await cubit.toggleTask(task);
        expect(cubit.completedTasks, isEmpty);
        expect(cubit.activeTasks, [task]);
      },
    );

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

      await cubit.updateTask(
        task,
        title: 'Shopping',
        subTasks: [
          ...task.subTasks,
          SubTaskModel(title: 'bread'),
        ],
      );
      expect(task.isDone, isFalse);

      await cubit.updateTask(
        task,
        title: 'Shopping',
        subTasks: [SubTaskModel(title: 'milk', isDone: true)],
      );
      expect(task.isDone, isTrue);
    });

    test(
      'a completed task stays completed after removing its subtasks',
      () async {
        final task = await addTask('Shopping', ['milk']);
        await cubit.toggleTask(task);
        await cubit.updateTask(task, title: 'Shopping', subTasks: []);
        expect(task.isDone, isTrue);
      },
    );
  });

  group('reminders', () {
    late DateTime future;
    late DateTime past;
    late List<String> messages;

    setUp(() {
      final now = DateTime.now();
      // Without seconds, like the time picker.
      future = DateTime(now.year, now.month, now.day + 1, 18, 30);
      past = DateTime(now.year, now.month, now.day - 1, 18, 30);
      messages = [];
      cubit.stream.listen((state) {
        if (state is TasksReminderProblem) messages.add(state.message);
      });
    });

    Future<TaskModel> addReminder(
      DateTime reminder, {
      List<String> subTasks = const [],
    }) async {
      await cubit.addTask(
        title: 'Gym',
        subTasks: [for (final text in subTasks) SubTaskModel(title: text)],
        reminder: reminder,
      );
      return cubit.tasks!.first;
    }

    /// Adds a task whose reminder time passed after it was saved.
    Future<TaskModel> addOverdueTask() async {
      await Hive.box<TaskModel>(kTasksBox)
          .add(TaskModel(title: 'Gym', subTasks: [], reminder: past));
      cubit.fetchAllTasks();
      return cubit.tasks!.first;
    }

    test(
      'the reminder is saved and scheduled with the key of the task',
      () async {
        final task = await addReminder(future);
        expect(notifications.scheduled, {task.key: future});
        expect(messages, isEmpty);

        await restart();
        expect(cubit.tasks!.single.reminder, future);
      },
    );

    test('an old task without the new field opens with no reminder', () async {
      Hive.registerAdapter(OldTaskModelAdapter(), override: true);
      await addTask('Old', ['milk']);
      await Hive.box<TaskModel>(kTasksBox).close();
      Hive.registerAdapter(TaskModelAdapter(), override: true);
      await Hive.openBox<TaskModel>(kTasksBox);
      cubit.fetchAllTasks();

      final task = cubit.tasks!.single;
      expect(task.title, 'Old');
      expect(task.subTasks.single.title, 'milk');
      expect(task.reminder, isNull);

      // It can also get a reminder now.
      await cubit.updateTask(
        task,
        title: 'Old',
        subTasks: task.subTasks,
        reminder: future,
      );
      await restart();
      expect(cubit.tasks!.single.reminder, future);
    });

    test('a task without a reminder never asks for the permission', () async {
      final task = await addTask('Gym', []);
      await cubit.toggleTask(task);
      await cubit.toggleTask(task);
      expect(notifications.permissionRequests, 0);
      expect(notifications.scheduled, isEmpty);
    });

    test('the task is in Hive before the permission question', () async {
      int? savedTasks;
      notifications.onRequestPermission = () =>
          savedTasks = Hive.box<TaskModel>(kTasksBox).length;
      await addReminder(future);
      expect(savedTasks, 1);
    });

    test('nothing is scheduled when Hive fails', () async {
      await Hive.box<TaskModel>(kTasksBox).close();
      final isSaved = await cubit.addTask(
        title: 'Gym',
        subTasks: [],
        reminder: future,
      );
      expect(isSaved, isFalse);
      expect(notifications.permissionRequests, 0);
      expect(notifications.scheduled, isEmpty);
    });

    test('completing a task cancels it, and the time stays saved', () async {
      final task = await addReminder(future);
      await cubit.toggleTask(task);
      expect(notifications.scheduled, isEmpty);
      expect(task.reminder, future);

      await cubit.toggleTask(task);
      expect(notifications.scheduled, {task.key: future});
    });

    test(
      'the last subtask cancels it, and unchecking brings it back',
      () async {
        final task = await addReminder(future, subTasks: ['milk', 'bread']);

        await cubit.toggleSubTask(task, task.subTasks[0]);
        expect(notifications.scheduled, {task.key: future});

        await cubit.toggleSubTask(task, task.subTasks[1]);
        expect(notifications.scheduled, isEmpty);

        await cubit.toggleSubTask(task, task.subTasks[1]);
        expect(notifications.scheduled, {task.key: future});
      },
    );

    test(
      'a task that is active again after its time is not scheduled',
      () async {
        final task = await addOverdueTask();
        await cubit.toggleTask(task);
        await cubit.toggleTask(task);
        expect(task.isDone, isFalse);
        expect(notifications.scheduled, isEmpty);
        expect(messages, isEmpty);
      },
    );

    test('changing the time or the title replaces the notification', () async {
      final task = await addReminder(future);
      final later = future.add(const Duration(hours: 1));
      await cubit.updateTask(
        task,
        title: 'Pool',
        subTasks: [],
        reminder: later,
      );
      expect(notifications.scheduled, {task.key: later});
      expect(notifications.titles[task.key], 'Pool');
    });

    test('removing the reminder cancels it', () async {
      final task = await addReminder(future);
      await cubit.updateTask(task, title: 'Gym', subTasks: []);
      expect(task.reminder, isNull);
      expect(notifications.scheduled, isEmpty);
    });

    test(
      'deleting cancels the notification while the task is still in Hive',
      () async {
        final task = await addReminder(future);
        bool? wasInBox;
        notifications.onCancel = () => wasInBox = task.isInBox;

        expect(await cubit.deleteTask(task), isTrue);
        expect(wasInBox, isTrue);
        expect(notifications.scheduled, isEmpty);
      },
    );

    test('the notification comes back when Hive cannot delete', () async {
      final task = await addReminder(future);
      final id = task.key;
      await Hive.box<TaskModel>(kTasksBox).close();
      expect(await cubit.deleteTask(task), isFalse);
      expect(notifications.scheduled, {id: future});
    });

    test('denied permission: the task is saved and scheduled, with a message', () async {
      notifications.isAllowed = false;
      final task = await addReminder(future);
      await pumpEventQueue();
      expect(task.reminder, future);
      expect(notifications.scheduled, {task.key: future});
      expect(messages, [
        'Task saved. Turn on notifications in phone settings to get reminders.',
      ]);
    });

    test('failed scheduling: the task is saved, with a message', () async {
      notifications.canSchedule = false;
      final task = await addReminder(future);
      await pumpEventQueue();
      expect(task.reminder, future);
      expect(messages, ['Task saved, but the reminder could not be set.']);
    });

    test(
      'failed scheduling of a new time does not leave the old one',
      () async {
        final task = await addReminder(future);
        notifications.canSchedule = false;
        await cubit.updateTask(
          task,
          title: 'Gym',
          subTasks: [],
          reminder: future.add(const Duration(hours: 1)),
        );
        expect(notifications.scheduled, isEmpty);
      },
    );

    test('a chosen time that passed before saving shows a message', () async {
      final task = await addReminder(past);
      await pumpEventQueue();
      expect(task.reminder, past);
      expect(notifications.scheduled, isEmpty);
      expect(notifications.permissionRequests, 0);
      expect(messages, ['Task saved, but the reminder time has passed.']);
    });

    test('editing an overdue task shows no message', () async {
      final task = await addOverdueTask();
      await cubit.updateTask(
        task,
        title: 'Gym edited',
        subTasks: [],
        reminder: past,
      );
      await pumpEventQueue();
      expect(task.title, 'Gym edited');
      expect(task.reminder, past);
      expect(messages, isEmpty);
    });

    test(
      'opening the app schedules only the active future reminders',
      () async {
        final active = await addReminder(future);
        final completed = await addReminder(future);
        await cubit.toggleTask(completed);
        await addOverdueTask();
        await addTask('No reminder', []);

        // A new service is empty, like Android after Force stop.
        final newNotifications = FakeNotificationService();
        final newCubit = TasksCubit(newNotifications);
        await newCubit.rescheduleReminders();
        expect(newNotifications.scheduled, {active.key: future});
        expect(newNotifications.permissionRequests, 0);
        await newCubit.close();
      },
    );

    test(
      'deleting a task while the app opens does not stop the others',
      () async {
        final first = await addReminder(future);
        final second = await addReminder(future);
        final third = await addReminder(future);
        final ids = [first.key, third.key];

        // The second task is deleted while the first one is being scheduled.
        notifications.scheduled.clear();
        notifications.onSchedule = () async {
          notifications.onSchedule = null;
          await cubit.deleteTask(second);
        };
        await cubit.rescheduleReminders();
        expect(notifications.scheduled.keys, ids);
      },
    );
  });
}
