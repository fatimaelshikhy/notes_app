import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:notes_app/constants.dart';
import 'package:notes_app/helpers/format_reminder.dart';
import 'package:notes_app/main.dart';
import 'package:notes_app/models/note_model.dart';
import 'package:notes_app/models/sub_task_model.dart';
import 'package:notes_app/models/task_model.dart';
import 'package:notes_app/views/widgets/reminder_button.dart';
import 'package:notes_app/views/widgets/task_sheet.dart';

import 'fake_notification_service.dart';

void main() {
  late Box<TaskModel> tasksBox;
  late FakeNotificationService notifications;
  late DateTime future;
  late DateTime past;

  setUpAll(() {
    Hive.registerAdapter(NoteModelAdapter());
    Hive.registerAdapter(TaskModelAdapter());
    Hive.registerAdapter(SubTaskModelAdapter());
  });

  setUp(() async {
    await Hive.openBox<NoteModel>(kNotesBox, bytes: Uint8List(0));
    tasksBox = await Hive.openBox<TaskModel>(kTasksBox, bytes: Uint8List(0));
    notifications = FakeNotificationService();
    final now = DateTime.now();
    future = DateTime(now.year, now.month, now.day + 1, 18, 30);
    past = DateTime(now.year, now.month, now.day - 1, 18, 30);
  });

  tearDown(() => Hive.close());

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  Future<void> openTasks(WidgetTester tester) async {
    await tester.pumpWidget(NotesApp(notificationService: notifications));
    await tester.tap(find.byIcon(Icons.check_box_outlined));
    await tester.pumpAndSettle();
  }

  Future<void> openNewTask(WidgetTester tester) async {
    await openTasks(tester);
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
  }

  Future<TaskModel> openSavedTask(
    WidgetTester tester,
    DateTime? reminder,
  ) async {
    final task = TaskModel(title: 'Gym', subTasks: [], reminder: reminder);
    await tasksBox.add(task);
    await openTasks(tester);
    await tapText(tester, 'Gym');
    return task;
  }

  Future<void> typeTitle(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField).first, text);
    await tester.pumpAndSettle();
  }

  /// Gives the sheet a time, like the pickers do after OK.
  Future<void> choose(WidgetTester tester, DateTime? reminder) async {
    tester
        .widget<ReminderButton>(find.byType(ReminderButton))
        .onChanged(reminder);
    await tester.pumpAndSettle();
  }

  Finder inSheet(String text) =>
      find.descendant(of: find.byType(TaskSheet), matching: find.text(text));

  Future<void> pressBack(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  /// DateTime.now() does not follow the fake clock of the tests.
  Future<void> waitReally(WidgetTester tester, Duration duration) =>
      tester.runAsync(() => Future<void>.delayed(duration));

  test('formatReminder', () {
    expect(formatReminder(DateTime(2026, 12, 20, 18, 30)), '20 Dec, 6:30 PM');
    expect(formatReminder(DateTime(2027, 1, 5, 0, 5)), '5 Jan, 12:05 AM');
  });

  group('the pickers', () {
    testWidgets('choose a date and a time, then Done schedules the reminder', (
      tester,
    ) async {
      await openNewTask(tester);
      await typeTitle(tester, 'Gym');
      await tapText(tester, 'Set reminder');
      expect(find.byType(DatePickerDialog), findsOneWidget);
      await tapText(tester, 'OK');
      expect(find.byType(TimePickerDialog), findsOneWidget);
      await tapText(tester, 'OK');

      expect(find.text('Set reminder'), findsNothing);
      expect(notifications.scheduled, isEmpty);
      await tapText(tester, 'Done');

      final task = tasksBox.getAt(0)!;
      expect(find.byType(TaskSheet), findsNothing);
      expect(task.reminder!.isAfter(DateTime.now()), isTrue);
      expect(notifications.scheduled, {task.key: task.reminder});
      expect(find.text(formatReminder(task.reminder!)), findsOneWidget);
    });

    testWidgets('close the keyboard, and cancelling loses nothing', (
      tester,
    ) async {
      await openNewTask(tester);
      await typeTitle(tester, 'Shopping');
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(1), 'milk');
      await tester.pumpAndSettle();
      expect(tester.testTextInput.isVisible, isTrue);

      void expectSame() {
        expect(inSheet('Shopping'), findsOneWidget);
        expect(inSheet('milk'), findsOneWidget);
        expect(tester.testTextInput.isVisible, isFalse);
      }

      // Cancel the date.
      await tapText(tester, 'Set reminder');
      expect(tester.testTextInput.isVisible, isFalse);
      await tapText(tester, 'Cancel');
      expectSame();
      expect(inSheet('Set reminder'), findsOneWidget);

      // Cancel the time.
      await tapText(tester, 'Set reminder');
      await tapText(tester, 'OK');
      await tapText(tester, 'Cancel');
      expectSame();
      expect(inSheet('Set reminder'), findsOneWidget);

      // Choose both.
      await tapText(tester, 'Set reminder');
      await tapText(tester, 'OK');
      await tapText(tester, 'OK');
      expectSame();
      expect(inSheet('Set reminder'), findsNothing);
    });

    testWidgets('open on the saved time, and cancelling keeps it', (
      tester,
    ) async {
      await openSavedTask(tester, future);
      await tester.tap(inSheet(formatReminder(future)));
      await tester.pumpAndSettle();
      final picker = tester.widget<DatePickerDialog>(
        find.byType(DatePickerDialog),
      );
      expect(picker.initialDate, DateUtils.dateOnly(future));
      await tapText(tester, 'OK');
      final time = tester.widget<TimePickerDialog>(
        find.byType(TimePickerDialog),
      );
      expect(time.initialTime, const TimeOfDay(hour: 18, minute: 30));
      await tapText(tester, 'Cancel');
      expect(inSheet(formatReminder(future)), findsOneWidget);
    });

    testWidgets('open for an overdue reminder', (tester) async {
      await openSavedTask(tester, past);
      await tester.tap(inSheet(formatReminder(past)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(DatePickerDialog), findsOneWidget);
      await tapText(tester, 'Cancel');
      expect(inSheet(formatReminder(past)), findsOneWidget);
    });
  });

  group('the sheet', () {
    testWidgets('refuses a time in the past and keeps the old one', (
      tester,
    ) async {
      await openSavedTask(tester, future);
      await choose(tester, past);
      expect(inSheet('Choose a time in the future'), findsOneWidget);
      expect(inSheet(formatReminder(future)), findsOneWidget);

      await choose(tester, future.add(const Duration(hours: 1)));
      expect(inSheet('Choose a time in the future'), findsNothing);
    });

    testWidgets('X removes the reminder', (tester) async {
      final task = await openSavedTask(tester, future);
      await tester.tap(find.byTooltip('Remove reminder'));
      await tester.pumpAndSettle();
      expect(inSheet('Set reminder'), findsOneWidget);

      await tapText(tester, 'Done');
      expect(task.reminder, isNull);
      expect(notifications.scheduled, isEmpty);
      expect(find.byIcon(Icons.notifications_none), findsNothing);
    });

    testWidgets('a reminder without any text shows Task is empty', (
      tester,
    ) async {
      await openNewTask(tester);
      await choose(tester, future);
      await tapText(tester, 'Done');
      expect(inSheet('Task is empty'), findsOneWidget);
      expect(inSheet(formatReminder(future)), findsOneWidget);
      expect(tasksBox.isEmpty, isTrue);

      await typeTitle(tester, 'Gym');
      expect(find.text('Task is empty'), findsNothing);
      await tapText(tester, 'Done');
      expect(tasksBox.getAt(0)!.reminder, future);
    });

    testWidgets('adding a reminder to a new task is a change', (tester) async {
      await openNewTask(tester);
      await choose(tester, future);
      await pressBack(tester);
      expect(find.text('Discard changes?'), findsOneWidget);
    });

    testWidgets('changing or removing the reminder is a change', (
      tester,
    ) async {
      final task = await openSavedTask(tester, future);
      for (final reminder in [future.add(const Duration(hours: 1)), null]) {
        await choose(tester, reminder);
        await pressBack(tester);
        expect(find.text('Discard changes?'), findsOneWidget);
        await tapText(tester, 'Cancel');
      }

      // The same time as the saved one is not a change.
      await choose(tester, future);
      await pressBack(tester);
      expect(find.byType(TaskSheet), findsNothing);
      expect(task.reminder, future);
    });

    testWidgets('an overdue task can be edited without any message', (
      tester,
    ) async {
      final task = await openSavedTask(tester, past);
      await typeTitle(tester, 'Pool');
      await tapText(tester, 'Done');
      expect(task.title, 'Pool');
      expect(task.reminder, past);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.byType(TaskSheet), findsNothing);
    });

    testWidgets('the longest content fits on a small screen', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await openSavedTask(tester, past);
      await choose(tester, past);
      expect(tester.takeException(), isNull);
    });
  });

  group('the messages', () {
    /// The sheet is closed, so nothing hides the message.
    void expectMessage(String message) {
      expect(find.byType(TaskSheet), findsNothing);
      expect(
        find
            .descendant(of: find.byType(SnackBar), matching: find.text(message))
            .hitTestable(),
        findsOneWidget,
      );
    }

    Future<void> saveNewTask(WidgetTester tester, DateTime reminder) async {
      await openNewTask(tester);
      await typeTitle(tester, 'Gym');
      await choose(tester, reminder);
      await tapText(tester, 'Done');
    }

    testWidgets('denied permission', (tester) async {
      notifications.isAllowed = false;
      await saveNewTask(tester, future);
      expectMessage(
        'Task saved. Turn on notifications in phone settings to get reminders.',
      );
      expect(find.text('Gym'), findsOneWidget);
    });

    testWidgets('failed scheduling', (tester) async {
      notifications.canSchedule = false;
      await saveNewTask(tester, future);
      expectMessage('Task saved, but the reminder could not be set.');
    });

    testWidgets('the chosen time passed before Done', (tester) async {
      await openNewTask(tester);
      await typeTitle(tester, 'Gym');
      await choose(
        tester,
        DateTime.now().add(const Duration(milliseconds: 500)),
      );
      await waitReally(tester, const Duration(milliseconds: 600));
      await tapText(tester, 'Done');
      expectMessage('Task saved, but the reminder time has passed.');
      expect(find.textContaining('Overdue'), findsOneWidget);
    });

    testWidgets('no message when everything works', (tester) async {
      await saveNewTask(tester, future);
      expect(find.byType(SnackBar), findsNothing);
    });
  });

  group('the card', () {
    Future<void> openTask(
      WidgetTester tester,
      String title,
      DateTime reminder, {
      bool isDone = false,
    }) async {
      await tasksBox.add(
        TaskModel(
          title: title,
          isDone: isDone,
          subTasks: [],
          reminder: reminder,
        ),
      );
      await openTasks(tester);
    }

    testWidgets('shows the time, then Overdue in another color', (
      tester,
    ) async {
      await tasksBox.add(
        TaskModel(title: 'Pool', subTasks: [], reminder: past),
      );
      await openTask(tester, 'Gym', future);
      expect(
        tester.widget<Text>(find.text(formatReminder(future))).style!.color,
        kPrimaryColor,
      );
      final overdue = find.text('Overdue · ${formatReminder(past)}');
      final colors = Theme.of(tester.element(overdue)).colorScheme;
      expect(tester.widget<Text>(overdue).style!.color, colors.error);
    });

    testWidgets('both colors are readable on the card', (tester) async {
      await openTask(tester, 'Gym', future);
      final context = tester.element(find.text('Gym'));
      final card = Color.alphaBlend(
        Colors.white.withValues(alpha: .08),
        kBackgroundColor,
      );
      for (final color in [
        kPrimaryColor,
        Theme.of(context).colorScheme.error,
      ]) {
        final contrast =
            (color.computeLuminance() + .05) / (card.computeLuminance() + .05);
        expect(contrast, greaterThan(4.5));
      }
    });

    testWidgets('a completed task hides the time', (tester) async {
      await openTask(tester, 'Gym', past, isDone: true);
      expect(find.byIcon(Icons.notifications_none), findsNothing);
      expect(find.textContaining('Overdue'), findsNothing);
    });

    testWidgets('an Arabic card is mirrored, and the time is not', (
      tester,
    ) async {
      await openTask(tester, 'شراء الخضرة', past);
      final time = find.text('Overdue · ${formatReminder(past)}');
      expect(tester.widget<Text>(time).textDirection, TextDirection.ltr);

      // The bell is on the right of the time, under the start of the title.
      final bell = tester.getRect(find.byIcon(Icons.notifications_none));
      final title = tester.getRect(find.text('شراء الخضرة'));
      expect(bell.left, greaterThan(tester.getRect(time).right));
      expect(bell.right, closeTo(title.right, 1));
    });

    testWidgets('becomes Overdue when the user returns to the app', (
      tester,
    ) async {
      await openTask(
        tester,
        'Gym',
        DateTime.now().add(const Duration(seconds: 2)),
      );
      expect(find.textContaining('Overdue'), findsNothing);

      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await waitReally(tester, const Duration(milliseconds: 2100));
      for (final state in [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pumpAndSettle();
      expect(find.textContaining('Overdue'), findsOneWidget);
    });
  });
}
