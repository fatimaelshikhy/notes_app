import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:notes_app/constants.dart';
import 'package:notes_app/cubits/notes_cubit/notes_cubit.dart';
import 'package:notes_app/main.dart';
import 'package:notes_app/models/note_model.dart';
import 'package:notes_app/models/task_model.dart';

import 'fake_notification_service.dart';

NoteModel buildNote(String title, String subTitle) {
  return NoteModel(title: title, subTitle: subTitle, date: '18-12-2026');
}

void main() {
  late Directory tempDir;
  late Box<NoteModel> notesBox;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('notes_search_test');
    Hive.init(tempDir.path);
    Hive.registerAdapter(NoteModelAdapter());
    Hive.registerAdapter(TaskModelAdapter());
    notesBox = await Hive.openBox<NoteModel>(kNotesBox);
    await Hive.openBox<TaskModel>(kTasksBox);
  });

  tearDownAll(() async {
    await Hive.close();
    await tempDir.delete(recursive: true);
  });

  Future<void> addSampleNotes() async {
    await notesBox.clear();
    await notesBox.addAll([
      buildNote('Shopping', 'milk'),
      buildNote('أحمد', 'مكتبة'),
      buildNote('Study', 'Flutter'),
    ]);
  }

  group('NotesCubit search', () {
    late NotesCubit cubit;

    List<String> foundTitles() =>
        cubit.filteredNotes.map((note) => note.title).toList();

    setUp(() async {
      await addSampleNotes();
      cubit = NotesCubit()..fetchAllNotes();
    });

    tearDown(() => cubit.close());

    test('finds notes by title and by content, ignoring case', () {
      cubit.searchNotes('SHOP');
      expect(foundTitles(), ['Shopping']);

      cubit.searchNotes('flutter');
      expect(foundTitles(), ['Study']);
    });

    test('finds Arabic notes without changing the saved text', () {
      cubit.searchNotes('احمد');
      expect(foundTitles(), ['أحمد']);

      cubit.searchNotes('مكتبه');
      expect(foundTitles(), ['أحمد']);

      expect(notesBox.getAt(1)!.title, 'أحمد');
      expect(notesBox.getAt(1)!.subTitle, 'مكتبة');
    });

    test('empty search brings all notes back', () {
      cubit.searchNotes('xyz');
      expect(foundTitles(), isEmpty);
      expect(cubit.notes, hasLength(3));

      cubit.searchNotes('');
      expect(foundTitles(), hasLength(3));
    });

    test('every search emits a new state', () async {
      final states = expectLater(
        cubit.stream,
        emitsInOrder([isA<NotesSuccess>(), isA<NotesSuccess>()]),
      );
      cubit.searchNotes('s');
      cubit.searchNotes('st');
      await states;
    });

    test('search stays active after add, edit and delete', () async {
      cubit.searchNotes('shop');

      await notesBox.add(buildNote('Shop hours', '9 to 5'));
      await notesBox.add(buildNote('Gym', 'Monday'));
      cubit.fetchAllNotes();
      expect(foundTitles(), ['Shop hours', 'Shopping']);

      final note = notesBox.getAt(0)!;
      note.title = 'Market';
      await note.save();
      cubit.fetchAllNotes();
      expect(foundTitles(), ['Shop hours']);

      await cubit.filteredNotes.first.delete();
      cubit.fetchAllNotes();
      expect(foundTitles(), isEmpty);
      expect(cubit.searchText, 'shop');
    });
  });

  group('Notes screen with notes', () {
    setUp(addSampleNotes);

    testWidgets('filters while typing, and clear brings all notes back', (
      tester,
    ) async {
      await tester.pumpWidget(
        NotesApp(notificationService: FakeNotificationService()),
      );
      expect(find.text('Shopping'), findsOneWidget);
      expect(find.byIcon(Icons.close), findsNothing);

      await tester.enterText(find.byType(TextField), 'shop');
      await tester.pump();
      expect(find.text('Shopping'), findsOneWidget);
      expect(find.text('Study'), findsNothing);

      await tester.tap(find.byIcon(Icons.close));
      await tester.pump();
      expect(find.text('shop'), findsNothing);
      expect(find.text('Shopping'), findsOneWidget);
      expect(find.text('أحمد'), findsOneWidget);
      expect(find.byIcon(Icons.close), findsNothing);
    });

    testWidgets('shows a message when nothing matches', (tester) async {
      await tester.pumpWidget(
        NotesApp(notificationService: FakeNotificationService()),
      );
      await tester.enterText(find.byType(TextField), 'xyz');
      await tester.pump();

      expect(find.text('No notes found'), findsOneWidget);
      expect(find.text('No notes yet'), findsNothing);
    });

    testWidgets('Arabic search text is written from right to left', (
      tester,
    ) async {
      await tester.pumpWidget(
        NotesApp(notificationService: FakeNotificationService()),
      );
      await tester.enterText(find.byType(TextField), 'احمد');
      await tester.pump();

      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.textDirection, TextDirection.rtl);
    });

    testWidgets('keyboard does not cover the results in portrait', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 800);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        NotesApp(notificationService: FakeNotificationService()),
      );
      await tester.pumpAndSettle();

      // The keyboard starts at 800 - 300 = 500.
      expect(
        tester.getBottomLeft(find.byType(CustomScrollView)).dy,
        lessThanOrEqualTo(500),
      );
    });
  });

  group('Notes screen without notes', () {
    setUp(() => notesBox.clear());

    testWidgets('shows a different message', (tester) async {
      await tester.pumpWidget(
        NotesApp(notificationService: FakeNotificationService()),
      );

      expect(find.text('No notes yet'), findsOneWidget);
      expect(find.text('No notes found'), findsNothing);
    });
  });
}
