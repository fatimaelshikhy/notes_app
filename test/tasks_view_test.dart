import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:notes_app/constants.dart';
import 'package:notes_app/main.dart';
import 'package:notes_app/models/note_model.dart';
import 'package:notes_app/models/sub_task_model.dart';
import 'package:notes_app/models/task_model.dart';
import 'package:notes_app/views/widgets/task_item.dart';

import 'fake_notification_service.dart';

void main() {
  late Box<NoteModel> notesBox;
  late Box<TaskModel> tasksBox;

  setUpAll(() {
    Hive.registerAdapter(NoteModelAdapter());
    Hive.registerAdapter(TaskModelAdapter());
    Hive.registerAdapter(SubTaskModelAdapter());
  });

  setUp(() async {
    notesBox = await Hive.openBox<NoteModel>(kNotesBox, bytes: Uint8List(0));
    tasksBox = await Hive.openBox<TaskModel>(kTasksBox, bytes: Uint8List(0));
  });

  tearDown(() => Hive.close());

  Future<void> addTask(
    String title, {
    List<String> subTasks = const [],
    bool isDone = false,
  }) {
    return tasksBox.add(
      TaskModel(
        title: title,
        isDone: isDone,
        subTasks: [
          for (final text in subTasks)
            SubTaskModel(title: text, isDone: isDone),
        ],
      ),
    );
  }

  Future<void> openScreen(WidgetTester tester, String label) async {
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text(label),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openTasks(WidgetTester tester) async {
    await tester.pumpWidget(
      NotesApp(notificationService: FakeNotificationService()),
    );
    await openScreen(tester, 'Tasks');
  }

  Future<void> tapTooltip(WidgetTester tester, String tooltip) async {
    await tester.tap(find.byTooltip(tooltip));
    await tester.pumpAndSettle();
  }

  /// The checkbox in the same row as [text].
  Future<void> tapCheckbox(WidgetTester tester, String text) async {
    final row = find.ancestor(of: find.text(text), matching: find.byType(Row));
    await tester.tap(
      find.descendant(of: row.first, matching: find.byType(Checkbox)),
    );
    await tester.pumpAndSettle();
  }

  double topOf(WidgetTester tester, String text) =>
      tester.getTopLeft(find.text(text)).dy;

  group('tasks screen', () {
    testWidgets('shows a message when there are no tasks', (tester) async {
      await openTasks(tester);
      expect(find.text('No tasks yet'), findsOneWidget);
      expect(find.textContaining('Completed'), findsNothing);
    });

    testWidgets('a normal task has no counter and no arrow', (tester) async {
      await addTask('Gym');
      await openTasks(tester);
      expect(find.text('Gym'), findsOneWidget);
      expect(find.textContaining(' / '), findsNothing);
      expect(find.byTooltip('Show subtasks'), findsNothing);
    });

    testWidgets('the arrow shows subtasks indented inside the same card', (
      tester,
    ) async {
      await addTask('Shopping', subTasks: ['milk', 'bread']);
      await openTasks(tester);
      expect(find.text('0 / 2'), findsOneWidget);
      expect(find.text('milk'), findsNothing);

      await tapTooltip(tester, 'Show subtasks');
      expect(
        find.descendant(of: find.byType(TaskItem), matching: find.text('milk')),
        findsOneWidget,
      );
      expect(
        tester.getTopLeft(find.text('milk')).dx,
        greaterThan(tester.getTopLeft(find.text('Shopping')).dx),
      );

      await tapTooltip(tester, 'Hide subtasks');
      expect(find.text('milk'), findsNothing);
    });

    testWidgets('completing the last subtask moves the task, and back', (
      tester,
    ) async {
      await addTask('Shopping', subTasks: ['milk', 'bread']);
      await openTasks(tester);
      await tapTooltip(tester, 'Show subtasks');

      await tapCheckbox(tester, 'milk');
      expect(find.text('1 / 2'), findsOneWidget);
      expect(find.textContaining('Completed'), findsNothing);

      await tapCheckbox(tester, 'bread');
      expect(find.text('2 / 2'), findsOneWidget);
      expect(topOf(tester, 'Completed 1'), lessThan(topOf(tester, 'Shopping')));
      // The card is still open after moving.
      expect(find.text('milk'), findsOneWidget);

      await tapCheckbox(tester, 'milk');
      expect(find.textContaining('Completed'), findsNothing);
      expect(tasksBox.getAt(0)!.isDone, isFalse);
    });

    testWidgets('the Completed section can be closed', (tester) async {
      await addTask('Done', isDone: true);
      await addTask('Active');
      await openTasks(tester);
      expect(topOf(tester, 'Active'), lessThan(topOf(tester, 'Completed 1')));

      await tester.tap(find.text('Completed 1'));
      await tester.pumpAndSettle();
      expect(find.text('Done'), findsNothing);
      expect(find.text('Active'), findsOneWidget);
    });

    testWidgets('long press deletes only after confirming', (tester) async {
      await addTask('Gym');
      await openTasks(tester);
      await tester.longPress(find.text('Gym'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(tasksBox.length, 1);

      await tester.longPress(find.text('Gym'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(tasksBox.isEmpty, isTrue);
      expect(find.text('No tasks yet'), findsOneWidget);
    });

    testWidgets('an Arabic card is mirrored, and an English one is not', (
      tester,
    ) async {
      await addTask('شراء الخضرة', subTasks: ['طماطم', 'milk']);
      await addTask('Gym');
      await openTasks(tester);
      await tapTooltip(tester, 'Show subtasks');

      double checkboxX(String text) {
        final row = find.ancestor(
          of: find.text(text),
          matching: find.byType(Row),
        );
        return tester
            .getCenter(
              find.descendant(of: row.first, matching: find.byType(Checkbox)),
            )
            .dx;
      }

      double textX(String text) => tester.getCenter(find.text(text)).dx;

      expect(checkboxX('Gym'), lessThan(textX('Gym')));
      // The English subtask follows its Arabic task too.
      for (final text in ['شراء الخضرة', 'طماطم', 'milk']) {
        expect(checkboxX(text), greaterThan(textX(text)));
      }
      expect(checkboxX('طماطم'), lessThan(checkboxX('شراء الخضرة')));
      expect(
        tester.widget<Text>(find.text('0 / 2')).textDirection,
        TextDirection.ltr,
      );
    });

    testWidgets('a card stays open after scrolling away and back', (
      tester,
    ) async {
      for (var i = 0; i < 30; i++) {
        await addTask('task $i');
      }
      await addTask('Shopping', subTasks: ['milk']);
      await openTasks(tester);
      await tapTooltip(tester, 'Show subtasks');

      final list = find.byType(CustomScrollView);
      await tester.drag(list, const Offset(0, -3000));
      await tester.pumpAndSettle();
      expect(find.text('Shopping', skipOffstage: false), findsNothing);

      await tester.drag(list, const Offset(0, 3000));
      await tester.pumpAndSettle();
      expect(find.text('milk'), findsOneWidget);
    });
  });

  group('switching screens', () {
    testWidgets('Notes keeps its search and its scroll position', (
      tester,
    ) async {
      for (var i = 0; i < 30; i++) {
        await notesBox.add(
          NoteModel(title: 'note $i', subTitle: '', date: '18-12-2026'),
        );
      }
      await tester.pumpWidget(
        NotesApp(notificationService: FakeNotificationService()),
      );
      await tester.enterText(find.byType(TextField), 'note');
      await tester.pumpAndSettle();
      expect(tester.testTextInput.isVisible, isTrue);

      await openScreen(tester, 'Tasks');
      expect(tester.testTextInput.isVisible, isFalse);
      expect(find.text('No tasks yet'), findsOneWidget);
      await openScreen(tester, 'Notes');
      expect(find.widgetWithText(TextField, 'note'), findsOneWidget);
      expect(tester.testTextInput.isVisible, isFalse);

      await tester.drag(find.byType(CustomScrollView), const Offset(0, -400));
      await tester.pumpAndSettle();
      final before = topOf(tester, 'note 20');
      await openScreen(tester, 'Tasks');
      await openScreen(tester, 'Notes');
      expect(topOf(tester, 'note 20'), before);
    });

    testWidgets('Tasks keeps its open cards', (tester) async {
      await addTask('Shopping', subTasks: ['milk']);
      await openTasks(tester);
      await tapTooltip(tester, 'Show subtasks');
      await openScreen(tester, 'Notes');
      await openScreen(tester, 'Tasks');
      expect(find.text('milk'), findsOneWidget);
    });
  });
}
