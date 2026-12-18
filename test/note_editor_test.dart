import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:notes_app/constants.dart';
import 'package:notes_app/cubits/notes_cubit/notes_cubit.dart';
import 'package:notes_app/main.dart';
import 'package:notes_app/models/note_model.dart';
import 'package:notes_app/models/note_theme.dart';
import 'package:notes_app/models/task_model.dart';
import 'package:notes_app/views/note_editor_view.dart';
import 'package:notes_app/views/widgets/note_theme_background.dart';
import 'package:notes_app/views/widgets/theme_picker.dart';

import 'fake_notification_service.dart';

void main() {
  late Box<NoteModel> notesBox;

  setUpAll(() {
    Hive.registerAdapter(NoteModelAdapter());
    Hive.registerAdapter(TaskModelAdapter());
  });

  // The box lives in memory, so every test starts empty and needs no files.
  setUp(() async {
    notesBox = await Hive.openBox<NoteModel>(kNotesBox, bytes: Uint8List(0));
    await Hive.openBox<TaskModel>(kTasksBox, bytes: Uint8List(0));
  });

  tearDown(() => Hive.close());

  Finder titleField() => find.byType(TextField).first;
  Finder contentField() => find.byType(TextField).last;

  Future<void> tapTooltip(WidgetTester tester, String tooltip) async {
    await tester.tap(find.byTooltip(tooltip));
    await tester.pumpAndSettle();
  }

  Future<void> openNewNote(WidgetTester tester) async {
    await tester.pumpWidget(
      NotesApp(notificationService: FakeNotificationService()),
    );
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
  }

  Future<void> openSavedNote(WidgetTester tester) async {
    await notesBox.add(
      NoteModel(title: 'Shopping', subTitle: 'milk', date: '01-12-2026'),
    );
    await tester.pumpWidget(
      NotesApp(notificationService: FakeNotificationService()),
    );
    await tester.tap(find.text('Shopping'));
    await tester.pumpAndSettle();
  }

  Future<void> pressBack(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  group('NotesCubit', () {
    test('adds, updates and deletes a note in Hive', () async {
      final cubit = NotesCubit();

      expect(
        await cubit.addNote(title: 'a', subTitle: 'b', themeId: 'sky'),
        isTrue,
      );
      final note = cubit.notes!.single;
      expect(note.themeId, 'sky');
      expect(note.date, cubit.todayDate());

      await cubit.updateNote(note, title: 'c', subTitle: '', themeId: 'sea');
      expect(notesBox.getAt(0)!.title, 'c');
      expect(notesBox.getAt(0)!.subTitle, isEmpty);
      expect(notesBox.getAt(0)!.themeId, 'sea');

      expect(await cubit.deleteNote(note), isTrue);
      expect(notesBox.isEmpty, isTrue);
      expect(cubit.notes, isEmpty);
      await cubit.close();
    });

    test('returns false when Hive fails', () async {
      final cubit = NotesCubit();
      await notesBox.close();

      expect(
        await cubit.addNote(title: 'a', subTitle: '', themeId: 'sky'),
        isFalse,
      );
      await cubit.close();
    });
  });

  group('adding', () {
    testWidgets('saves the note and shows it on the home screen', (
      tester,
    ) async {
      await openNewNote(tester);
      await tester.enterText(titleField(), 'Gym');
      await tester.enterText(contentField(), 'Monday');
      await tapTooltip(tester, 'Save note');

      expect(find.byType(NoteEditorView), findsNothing);
      expect(find.text('Gym'), findsOneWidget);
      expect(notesBox.getAt(0)!.subTitle, 'Monday');
      expect(notesBox.getAt(0)!.themeId, kDefaultThemeId);
    });

    testWidgets('counts the content characters only', (tester) async {
      await openNewNote(tester);
      expect(find.textContaining('| 0 characters'), findsOneWidget);

      await tester.enterText(titleField(), 'Long title');
      await tester.enterText(contentField(), 'مرحبا');
      await tester.pump();
      expect(find.textContaining('| 5 characters'), findsOneWidget);

      final field = tester.widget<TextField>(contentField());
      expect(field.textDirection, TextDirection.rtl);
    });

    testWidgets('an empty note closes without asking or saving', (
      tester,
    ) async {
      await openNewNote(tester);
      await tapTooltip(tester, 'Change theme');
      await tester.tap(find.byKey(const ValueKey('sky')));
      await tester.pumpAndSettle();
      await pressBack(tester);
      expect(find.byType(NoteEditorView), findsNothing);

      await tester.tap(find.byIcon(Icons.add));
      await tester.pumpAndSettle();
      await tapTooltip(tester, 'Save note');
      expect(find.byType(NoteEditorView), findsNothing);
      expect(notesBox.isEmpty, isTrue);
    });
  });

  group('editing', () {
    testWidgets('loads the old text, and the content can be cleared', (
      tester,
    ) async {
      await openSavedNote(tester);
      expect(
        tester.widget<TextField>(titleField()).controller!.text,
        'Shopping',
      );
      expect(tester.widget<TextField>(contentField()).controller!.text, 'milk');
      expect(find.text('01-12-2026 | 4 characters'), findsOneWidget);

      await tester.enterText(contentField(), '');
      await tapTooltip(tester, 'Save note');

      expect(find.byType(NoteEditorView), findsNothing);
      expect(notesBox.length, 1);
      expect(notesBox.getAt(0)!.title, 'Shopping');
      expect(notesBox.getAt(0)!.subTitle, isEmpty);
      expect(notesBox.getAt(0)!.date, '01-12-2026');
    });

    testWidgets('a fully cleared note is not saved', (tester) async {
      await openSavedNote(tester);
      await tester.enterText(titleField(), ' ');
      await tester.enterText(contentField(), '');
      await tapTooltip(tester, 'Save note');

      expect(find.text('Note is empty'), findsOneWidget);
      expect(find.byType(NoteEditorView), findsOneWidget);
      expect(notesBox.getAt(0)!.title, 'Shopping');
    });

    testWidgets('going back without changes does not ask', (tester) async {
      await openSavedNote(tester);
      await pressBack(tester);
      expect(find.byType(NoteEditorView), findsNothing);
    });

    testWidgets('going back with changes asks first', (tester) async {
      await openSavedNote(tester);
      await tester.enterText(contentField(), 'milk and eggs');
      await tester.pump();

      await pressBack(tester);
      expect(find.text('Discard changes?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('milk and eggs'), findsOneWidget);

      // The arrow in the top bar asks too.
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(find.byType(NoteEditorView), findsNothing);
      expect(notesBox.getAt(0)!.subTitle, 'milk');
    });

    testWidgets('deleting asks first', (tester) async {
      await openSavedNote(tester);
      await tapTooltip(tester, 'Delete note');
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(notesBox.length, 1);

      await tapTooltip(tester, 'Delete note');
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.byType(NoteEditorView), findsNothing);
      expect(notesBox.isEmpty, isTrue);
    });

    testWidgets('deleting from the home screen asks first', (tester) async {
      await openSavedNote(tester);
      await pressBack(tester);

      await tester.longPress(find.text('Shopping'));
      await tester.pumpAndSettle();
      expect(notesBox.length, 1);
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(notesBox.isEmpty, isTrue);
    });
  });

  group('theme', () {
    NoteTheme shownTheme(WidgetTester tester) {
      // The first background is the editor itself, not a picker card.
      return tester
          .widget<NoteThemeBackground>(find.byType(NoteThemeBackground).first)
          .theme;
    }

    testWidgets('changes at once, but is saved only with the save button', (
      tester,
    ) async {
      await openSavedNote(tester);
      await tapTooltip(tester, 'Change theme');
      await tester.tap(find.byKey(const ValueKey('sky')));
      await tester.pumpAndSettle();

      expect(shownTheme(tester).id, 'sky');
      expect(find.byType(ThemePicker), findsOneWidget);
      expect(notesBox.getAt(0)!.themeId, kDefaultThemeId);

      // Changing only the theme is an unsaved change.
      await pressBack(tester);
      expect(find.text('Discard changes?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      await tapTooltip(tester, 'Save note');
      expect(notesBox.getAt(0)!.themeId, 'sky');
    });

    testWidgets('the strip closes the keyboard, and writing closes the strip', (
      tester,
    ) async {
      await openNewNote(tester);
      await tester.showKeyboard(contentField());
      expect(tester.testTextInput.isVisible, isTrue);

      await tapTooltip(tester, 'Change theme');
      expect(tester.testTextInput.isVisible, isFalse);
      expect(find.byType(ThemePicker), findsOneWidget);

      await tapTooltip(tester, 'Change theme');
      expect(find.byType(ThemePicker), findsNothing);

      await tapTooltip(tester, 'Change theme');
      await tester.tapAt(const Offset(400, 350));
      await tester.pumpAndSettle();
      expect(find.byType(ThemePicker), findsNothing);
      expect(tester.testTextInput.isVisible, isTrue);
    });

    testWidgets(
      'every theme can be drawn, with gradients and a missing image',
      (tester) async {
        const missing = NoteTheme(
          id: 'missing',
          name: 'Missing',
          color: Colors.green,
          imagePath: 'assets/themes/missing.jpg',
        );
        for (final theme in [...kNoteThemes, missing]) {
          await tester.runAsync(() async {
            await tester.pumpWidget(
              Directionality(
                textDirection: TextDirection.ltr,
                child: MediaQuery(
                  data: const MediaQueryData(),
                  child: NoteThemeBackground(theme: theme),
                ),
              ),
            );
            await Future<void>.delayed(const Duration(milliseconds: 20));
          });
          await tester.pump();
          expect(tester.takeException(), isNull, reason: theme.id);

          final box = tester.widget<DecoratedBox>(find.byType(DecoratedBox));
          final gradient = (box.decoration as BoxDecoration).gradient!;
          expect(gradient.colors.last, theme.bottomColor ?? theme.color);
        }
      },
    );
  });

  testWidgets('long text does not overflow in landscape with a keyboard', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(800, 360);
    tester.view.viewInsets = const FakeViewPadding(bottom: 240);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      BlocProvider(
        create: (context) => NotesCubit(),
        child: const MaterialApp(home: NoteEditorView()),
      ),
    );
    await tester.enterText(contentField(), 'line\n' * 50);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tapTooltip(tester, 'Change theme');
    expect(tester.takeException(), isNull);
  });

  testWidgets('system bars follow the theme, then return to normal', (
    tester,
  ) async {
    await openNewNote(tester);
    await tapTooltip(tester, 'Change theme');
    await tester.tap(find.byKey(const ValueKey('sky')));
    await tester.pumpAndSettle();
    expect(SystemChrome.latestStyle!.statusBarIconBrightness, Brightness.dark);
    expect(
      SystemChrome.latestStyle!.systemNavigationBarColor,
      getPickerColor(getNoteTheme('sky')),
    );

    await tapTooltip(tester, 'Change theme');
    expect(
      SystemChrome.latestStyle!.systemNavigationBarColor,
      getNoteTheme('sky').color,
    );

    await pressBack(tester);
    expect(SystemChrome.latestStyle!.statusBarIconBrightness, Brightness.light);
    expect(
      SystemChrome.latestStyle!.systemNavigationBarColor,
      SystemUiOverlayStyle.light.systemNavigationBarColor,
    );
  });
}
