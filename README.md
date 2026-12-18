# Notes

A dark notes and tasks app for Android, built with Flutter. Notes and tasks are saved on the phone, so the app works without an internet connection.

| Notes | Editor | Tasks | Reminder |
|---|---|---|---|
| <img src="docs/screenshots/home_notes.png" width="200"> | <img src="docs/screenshots/after_edit.png" width="200"> | <img src="docs/screenshots/home_tasks.png" width="200"> | <img src="docs/screenshots/notification.png" width="200"> |

## Features

**Notes**

- Add, edit and delete notes in a full-screen editor.
- 13 themes: one default, 6 images and 6 gradients.
- Search in titles and content while typing. Arabic search treats `أ إ آ ا`, `ة ه` and `ى ي` as the same letters.

**Tasks**

- Tasks with optional subtasks, a progress counter and a `Completed` section.
- Completing a task completes its subtasks, and completing the last subtask completes the task.
- An optional reminder for each task. It arrives even if the app is closed.

**Both**

- The interface is in English. Arabic text is shown from right to left.
- Deleting, or leaving without saving, asks for confirmation first.

## Built with

| Tool | Used for |
|---|---|
| Flutter and Dart | The app |
| `flutter_bloc` (Cubit) | State management |
| `hive` and `hive_flutter` | Local storage |
| `flutter_local_notifications`, `timezone`, `flutter_timezone` | Reminders |
| `intl` | Dates and text direction |

## Run the app

You need Flutter with Dart 3.13.3 or later, and an Android emulator or phone.

```
flutter pub get
flutter run
```

The Hive adapters (`*.g.dart`) are already in the project. Generate them again only after changing a model:

```
dart run build_runner build --delete-conflicting-outputs
```

## Tests

```
flutter analyze
flutter test
```

There are 138 tests for the search, the cubits, the notification service and the screens.

## Folders

```
lib/
  main.dart        starts the app
  app_theme.dart   the colors and the font of the app
  constants.dart   shared colors and Hive box names
  cubits/      NotesCubit, TasksCubit and their states
  helpers/     small functions: search text, text direction, reminder format
  models/      Hive models and the list of themes
  services/    NotificationService
  views/       the screens
    widgets/   the parts of the screens
test/          the tests
docs/          change log, report notes, questions and screenshots
```

## Good to know

Reminders work on Android only. The app was tested on an Android 13 emulator.

## Documents

These documents are in Arabic.

- [Change log](docs/CHANGES.md)
- [Report notes](docs/REPORT_NOTES.md)
- [Questions and answers](docs/QUESTIONS.md)
- [Manual test list](docs/TEST_LIST.md)
