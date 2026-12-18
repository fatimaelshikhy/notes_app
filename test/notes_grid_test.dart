import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:notes_app/constants.dart';
import 'package:notes_app/cubits/notes_cubit/notes_cubit.dart';
import 'package:notes_app/main.dart';
import 'package:notes_app/models/note_model.dart';
import 'package:notes_app/models/note_theme.dart';
import 'package:notes_app/models/task_model.dart';
import 'package:notes_app/views/widgets/note_item.dart';
import 'package:notes_app/views/widgets/note_theme_background.dart';

import 'fake_notification_service.dart';

void main() {
  late Box<NoteModel> notesBox;

  setUpAll(() {
    Hive.registerAdapter(NoteModelAdapter());
    Hive.registerAdapter(TaskModelAdapter());
  });

  setUp(() async {
    notesBox = await Hive.openBox<NoteModel>(kNotesBox, bytes: Uint8List(0));
    await Hive.openBox<TaskModel>(kTasksBox, bytes: Uint8List(0));
  });

  tearDown(() => Hive.close());

  Future<void> addNote(
    String title, {
    String subTitle = 'text',
    String themeId = kDefaultThemeId,
  }) {
    return notesBox.add(
      NoteModel(
        title: title,
        subTitle: subTitle,
        date: '18-12-2026',
        themeId: themeId,
      ),
    );
  }

  Finder cardOf(String title) {
    return find.ancestor(of: find.text(title), matching: find.byType(NoteItem));
  }

  test('newest note is first, and an edited note stays in its place', () async {
    await addNote('first');
    await addNote('second');
    await addNote('third');
    final cubit = NotesCubit()..fetchAllNotes();
    List<String> titles() => cubit.notes!.map((note) => note.title).toList();
    expect(titles(), ['third', 'second', 'first']);

    await cubit.updateNote(
      cubit.notes!.last,
      title: 'first edited',
      subTitle: '',
      themeId: kDefaultThemeId,
    );
    expect(titles(), ['third', 'second', 'first edited']);

    await cubit.addNote(title: 'new', subTitle: '', themeId: kDefaultThemeId);
    expect(titles().first, 'new');
    await cubit.close();
  });

  testWidgets('shows two columns, and every card has its own theme', (
    tester,
  ) async {
    await addNote('Rose note', themeId: 'rose');
    await addNote('Sky note', themeId: 'sky');
    await tester.pumpWidget(
      NotesApp(notificationService: FakeNotificationService()),
    );

    final left = tester.getTopLeft(cardOf('Sky note'));
    final right = tester.getTopLeft(cardOf('Rose note'));
    expect(left.dy, right.dy);
    expect(left.dx, lessThan(right.dx));

    for (final (title, themeId) in [
      ('Sky note', 'sky'),
      ('Rose note', 'rose'),
    ]) {
      final background = tester.widget<NoteThemeBackground>(
        find.descendant(
          of: cardOf(title),
          matching: find.byType(NoteThemeBackground),
        ),
      );
      expect(background.theme.id, themeId);
      expect(background.imageAlignment, Alignment.bottomCenter);
      expect(
        tester.widget<Text>(find.text(title)).style!.color,
        getNoteTheme(themeId).textColor,
      );
    }
  });

  testWidgets('a note without content shows No text', (tester) async {
    await addNote('Title only', subTitle: ' ');
    await addNote('', subTitle: 'محتوى بس');
    await tester.pumpWidget(
      NotesApp(notificationService: FakeNotificationService()),
    );

    expect(find.text('No text'), findsOneWidget);
    expect(
      tester.widget<Text>(find.text('محتوى بس')).textDirection,
      TextDirection.rtl,
    );
  });

  testWidgets('long press deletes only after confirming', (tester) async {
    await addNote('Old');
    await tester.pumpWidget(
      NotesApp(notificationService: FakeNotificationService()),
    );

    await tester.longPress(find.text('Old'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(notesBox.length, 1);

    await tester.longPress(find.text('Old'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(notesBox.isEmpty, isTrue);
    expect(find.text('No notes yet'), findsOneWidget);
  });

  testWidgets('in landscape with a keyboard, results can be reached', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(800, 360);
    tester.view.viewInsets = const FakeViewPadding(bottom: 240);
    addTearDown(tester.view.reset);
    for (var i = 0; i < 10; i++) {
      await addNote('note $i');
    }
    await tester.pumpWidget(
      NotesApp(notificationService: FakeNotificationService()),
    );
    await tester.enterText(find.byType(TextField), 'note');
    await tester.pump();
    expect(tester.takeException(), isNull);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -2000));
    await tester.pumpAndSettle();
    // The keyboard starts at 360 - 240 = 120.
    expect(tester.getTopLeft(find.text('note 0')).dy, lessThan(120));

    await tester.drag(find.byType(CustomScrollView), const Offset(0, 2000));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'note',
    );
  });

  testWidgets('a large font size does not overflow', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await addNote('A very long title for a small card', subTitle: 'text ' * 40);
    await tester.pumpWidget(
      NotesApp(notificationService: FakeNotificationService()),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('the keyboard stays closed after returning from a note', (
    tester,
  ) async {
    await addNote('Shopping');
    await tester.pumpWidget(
      NotesApp(notificationService: FakeNotificationService()),
    );
    await tester.showKeyboard(find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'shop');
    await tester.pump();
    expect(tester.testTextInput.isVisible, isTrue);

    await tester.tap(find.text('Shopping'));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('shop'), findsOneWidget);
    expect(tester.testTextInput.isVisible, isFalse);
  });
}
