import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:notes_app/constants.dart';
import 'package:notes_app/main.dart';
import 'package:notes_app/models/note_model.dart';
import 'package:notes_app/models/sub_task_model.dart';
import 'package:notes_app/models/task_model.dart';
import 'package:notes_app/views/widgets/sub_task_field.dart';
import 'package:notes_app/views/widgets/task_sheet.dart';

import 'fake_notification_service.dart';

void main() {
  late Box<TaskModel> tasksBox;

  setUpAll(() {
    Hive.registerAdapter(NoteModelAdapter());
    Hive.registerAdapter(TaskModelAdapter());
    Hive.registerAdapter(SubTaskModelAdapter());
  });

  setUp(() async {
    await Hive.openBox<NoteModel>(kNotesBox, bytes: Uint8List(0));
    tasksBox = await Hive.openBox<TaskModel>(kTasksBox, bytes: Uint8List(0));
  });

  tearDown(() => Hive.close());

  Finder fieldAt(int index) => find
      .descendant(of: find.byType(TaskSheet), matching: find.byType(TextField))
      .at(index);

  /// The texts of the sheet: the title, then the subtasks.
  List<String> texts(WidgetTester tester) => tester
      .widgetList<TextField>(
        find.descendant(
          of: find.byType(TaskSheet),
          matching: find.byType(TextField),
        ),
      )
      .map((field) => field.controller!.text)
      .toList();

  bool hasCursor(WidgetTester tester, int index) => tester
      .state<EditableTextState>(
        find.descendant(
          of: fieldAt(index),
          matching: find.byType(EditableText),
        ),
      )
      .widget
      .focusNode
      .hasFocus;

  Future<void> openTasks(WidgetTester tester) async {
    await tester.pumpWidget(
      NotesApp(notificationService: FakeNotificationService()),
    );
    await tester.tap(find.byIcon(Icons.check_box_outlined));
    await tester.pumpAndSettle();
  }

  Future<void> openNewTask(WidgetTester tester) async {
    await openTasks(tester);
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
  }

  Future<TaskModel> openSavedTask(WidgetTester tester) async {
    final task = TaskModel(
      title: 'Shopping',
      subTasks: [
        SubTaskModel(title: 'milk', isDone: true),
        SubTaskModel(title: 'bread'),
      ],
    );
    await tasksBox.add(task);
    await openTasks(tester);
    await tester.tap(find.text('Shopping'));
    await tester.pumpAndSettle();
    return task;
  }

  Future<void> type(WidgetTester tester, int index, String text) async {
    await tester.enterText(fieldAt(index), text);
    await tester.pumpAndSettle();
  }

  Future<void> pressEnter(WidgetTester tester) async {
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pumpAndSettle();
  }

  Future<void> removeRow(WidgetTester tester, int index) async {
    await tester.tap(find.byTooltip('Remove subtask').at(index));
    await tester.pumpAndSettle();
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  Future<void> pressBack(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  Future<void> tapOutside(WidgetTester tester) async {
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
  }

  void expectClosed() => expect(find.byType(TaskSheet), findsNothing);
  void expectOpen() => expect(find.byType(TaskSheet), findsOneWidget);

  group('Enter and the remove button', () {
    testWidgets('Enter adds rows and the keyboard never closes', (
      tester,
    ) async {
      await openNewTask(tester);
      expect(texts(tester), ['']);
      expect(hasCursor(tester, 0), isTrue);

      await type(tester, 0, 'Shopping');
      tester.testTextInput.log.clear();
      await pressEnter(tester);
      expect(texts(tester), ['Shopping', '']);
      expect(hasCursor(tester, 1), isTrue);

      await type(tester, 1, 'milk');
      await pressEnter(tester);
      expect(texts(tester), ['Shopping', 'milk', '']);
      expect(hasCursor(tester, 2), isTrue);

      expect(tester.testTextInput.isVisible, isTrue);
      expect(
        tester.testTextInput.log.map((call) => call.method),
        isNot(contains('TextInput.hide')),
      );
    });

    testWidgets('Enter in an empty row does nothing', (tester) async {
      await openNewTask(tester);
      await pressEnter(tester);
      await pressEnter(tester);
      expect(texts(tester), ['', '']);
      expect(hasCursor(tester, 1), isTrue);
      expect(tester.testTextInput.isVisible, isTrue);
    });

    testWidgets('Enter in the middle adds a row there, once', (tester) async {
      await openSavedTask(tester);
      await tester.tap(fieldAt(1));
      await pressEnter(tester);
      expect(texts(tester), ['Shopping', 'milk', '', 'bread']);

      // The next row is already empty, so the cursor moves to it.
      await tester.tap(fieldAt(1));
      await pressEnter(tester);
      expect(texts(tester), ['Shopping', 'milk', '', 'bread']);
      expect(hasCursor(tester, 2), isTrue);
    });

    testWidgets('removing a row keeps the others and the keyboard', (
      tester,
    ) async {
      await openSavedTask(tester);
      await tester.tap(fieldAt(2));
      await tester.pumpAndSettle();
      tester.testTextInput.log.clear();

      await removeRow(tester, 1);
      expect(texts(tester), ['Shopping', 'milk']);
      expect(hasCursor(tester, 1), isTrue);

      await removeRow(tester, 0);
      expect(texts(tester), ['Shopping']);
      expect(hasCursor(tester, 0), isTrue);
      expect(
        tester.testTextInput.log.map((call) => call.method),
        isNot(contains('TextInput.hide')),
      );
    });

    testWidgets('removing the middle row removes only that row', (
      tester,
    ) async {
      await openNewTask(tester);
      for (final (index, text) in ['a', 'b', 'c'].indexed) {
        await pressEnter(tester);
        await type(tester, index + 1, text);
      }
      await removeRow(tester, 1);
      expect(texts(tester), ['', 'a', 'c']);
      expect(hasCursor(tester, 2), isTrue);
    });
  });

  group('saving', () {
    testWidgets('a title only saves a normal task', (tester) async {
      await openNewTask(tester);
      await type(tester, 0, 'Gym');
      await tapText(tester, 'Done');
      expectClosed();
      expect(find.text('Gym'), findsOneWidget);
      expect(tasksBox.getAt(0)!.subTasks, isEmpty);
    });

    testWidgets('subtasks without a title, and empty rows are ignored', (
      tester,
    ) async {
      await openNewTask(tester);
      await pressEnter(tester);
      await type(tester, 1, ' milk ');
      await pressEnter(tester);
      await tapText(tester, 'Done');
      expectClosed();
      expect(tasksBox.getAt(0)!.title, 'Subtask list');
      expect(tasksBox.getAt(0)!.subTasks.single.title, 'milk');
    });

    testWidgets('an empty new task closes and saves nothing', (tester) async {
      await openNewTask(tester);
      await tapText(tester, 'Done');
      expectClosed();
      expect(tasksBox.isEmpty, isTrue);
    });

    testWidgets('edits a task and completes it with its last subtask', (
      tester,
    ) async {
      final task = await openSavedTask(tester);
      await type(tester, 0, 'Market');
      await tester.tap(
        find.descendant(
          of: find.byType(SubTaskField).last,
          matching: find.byType(Checkbox),
        ),
      );
      await tester.pumpAndSettle();
      // The task itself does not change before saving.
      expect(task.title, 'Shopping');
      expect(task.subTasks.last.isDone, isFalse);

      await tapText(tester, 'Done');
      expectClosed();
      expect(tasksBox.length, 1);
      expect(task.title, 'Market');
      expect(task.isDone, isTrue);
      expect(find.text('Completed 1'), findsOneWidget);
    });

    testWidgets('an emptied task shows a message inside the sheet', (
      tester,
    ) async {
      final task = await openSavedTask(tester);
      await type(tester, 0, '');
      await removeRow(tester, 0);
      await removeRow(tester, 0);
      await tapText(tester, 'Done');

      expect(
        find.descendant(
          of: find.byType(TaskSheet),
          matching: find.text('Task is empty'),
        ),
        findsOneWidget,
      );
      expect(task.title, 'Shopping');
      expect(task.subTasks.length, 2);

      await type(tester, 0, 'New');
      expect(find.text('Task is empty'), findsNothing);
    });
  });

  group('closing without Done', () {
    testWidgets('closes at once when nothing changed', (tester) async {
      await openSavedTask(tester);
      // An empty row is not a change.
      await tester.tap(fieldAt(2));
      await pressEnter(tester);
      await tapOutside(tester);
      expectClosed();

      await tapText(tester, 'Shopping');
      await pressBack(tester);
      expectClosed();
    });

    for (final (name, close) in [
      ('back', pressBack),
      ('tapping outside', tapOutside),
    ]) {
      testWidgets('$name asks when something changed', (tester) async {
        final task = await openSavedTask(tester);
        await type(tester, 1, 'juice');

        await close(tester);
        expect(find.text('Discard changes?'), findsOneWidget);
        await tapText(tester, 'Cancel');
        expectOpen();
        expect(texts(tester)[1], 'juice');

        await close(tester);
        await tapText(tester, 'Discard');
        expectClosed();
        expect(task.subTasks.first.title, 'milk');
      });
    }

    testWidgets('a ticked or removed subtask is a change', (tester) async {
      await openSavedTask(tester);
      final checkbox = find.descendant(
        of: find.byType(SubTaskField).last,
        matching: find.byType(Checkbox),
      );
      await tester.tap(checkbox);
      await tester.pumpAndSettle();
      await pressBack(tester);
      expect(find.text('Discard changes?'), findsOneWidget);
      await tapText(tester, 'Cancel');

      // Back to the saved state, then remove a row.
      await tester.tap(checkbox);
      await tester.pumpAndSettle();
      await removeRow(tester, 0);
      await pressBack(tester);
      expect(find.text('Discard changes?'), findsOneWidget);
    });

    testWidgets('dragging down does not close the sheet', (tester) async {
      await openSavedTask(tester);
      await tester.fling(find.text('Done'), const Offset(0, 400), 2000);
      await tester.pumpAndSettle();
      expectOpen();
    });
  });

  group('layout', () {
    testWidgets('only the text changes its direction while typing', (
      tester,
    ) async {
      await openSavedTask(tester);
      double checkboxX() => tester
          .getCenter(
            find.descendant(
              of: find.byType(SubTaskField).first,
              matching: find.byType(Checkbox),
            ),
          )
          .dx;
      double removeX() =>
          tester.getCenter(find.byTooltip('Remove subtask').first).dx;
      final before = (checkboxX(), removeX());

      await type(tester, 1, 'حليب');
      expect(
        tester.widget<TextField>(fieldAt(1)).textDirection,
        TextDirection.rtl,
      );
      expect((checkboxX(), removeX()), before);
    });

    for (final (name, size, keyboard) in [
      ('portrait', const Size(360, 720), 300.0),
      ('landscape', const Size(720, 360), 200.0),
    ]) {
      testWidgets('many rows fit above the keyboard in $name', (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.reset);
        await openNewTask(tester);
        tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
        await tester.pumpAndSettle();

        for (var i = 1; i <= 12; i++) {
          await pressEnter(tester);
          await type(tester, i, 'row $i');
        }
        expect(tester.takeException(), isNull);
        final top = size.height - keyboard;
        expect(tester.getRect(find.text('Done')).bottom, lessThan(top));
        // The sheet scrolled to the row with the cursor.
        expect(tester.getRect(fieldAt(12)).top, greaterThanOrEqualTo(0));
        expect(tester.getRect(find.text('row 12')).bottom, lessThan(top));
      });
    }
  });
}
