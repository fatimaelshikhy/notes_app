import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:notes_app/constants.dart';
import 'package:notes_app/main.dart';
import 'package:notes_app/models/note_model.dart';
import 'package:notes_app/models/task_model.dart';

import 'fake_notification_service.dart';

void main() {
  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('notes_app_test');
    Hive.init(tempDir.path);
    Hive.registerAdapter(NoteModelAdapter());
    Hive.registerAdapter(TaskModelAdapter());
    await Hive.openBox<NoteModel>(kNotesBox);
    await Hive.openBox<TaskModel>(kTasksBox);
  });

  tearDownAll(() async {
    await Hive.close();
    await tempDir.delete(recursive: true);
  });

  testWidgets('Notes screen shows title and add button', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      NotesApp(notificationService: FakeNotificationService()),
    );

    // The screen title, and the label in the bottom bar.
    expect(find.text('Notes'), findsNWidgets(2));
    expect(find.byIcon(Icons.add), findsOneWidget);
  });

  testWidgets('The app and its dialogs use neutral colors', (tester) async {
    await tester.pumpWidget(
      NotesApp(notificationService: FakeNotificationService()),
    );

    final context = tester.element(find.byType(NavigationBar));
    final colors = Theme.of(context).colorScheme;
    expect(Theme.of(context).scaffoldBackgroundColor, kBackgroundColor);
    expect(colors.primary, kPrimaryColor);
    // Neutral means that red, green and blue are equal.
    for (final color in [
      colors.surface,
      colors.surfaceContainerHigh,
      colors.onSurface,
      colors.onSurfaceVariant,
    ]) {
      expect({color.r, color.g, color.b}.length, 1);
    }
  });

  testWidgets('Tapping add opens an empty note editor', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      NotesApp(notificationService: FakeNotificationService()),
    );

    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();

    expect(find.text('Title'), findsOneWidget);
    expect(find.text('Start typing'), findsOneWidget);
    expect(find.byTooltip('Delete note'), findsNothing);
  });
}
