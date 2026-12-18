import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:notes_app/models/note_model.dart';
import 'package:notes_app/models/note_theme.dart';

/// Saves notes the way an earlier version did: fields 0 to 3, no themeId.
class OldNoteAdapter extends TypeAdapter<NoteModel> {
  @override
  final int typeId = 0;

  @override
  NoteModel read(BinaryReader reader) => throw UnimplementedError();

  @override
  void write(BinaryWriter writer, NoteModel obj) {
    writer
      ..writeByte(4)
      ..writeByte(0)
      ..write(obj.title)
      ..writeByte(1)
      ..write(obj.subTitle)
      ..writeByte(2)
      ..write(obj.date)
      ..writeByte(3)
      ..write(0xff2196F3);
  }
}

/// WCAG contrast between two solid colors, from 1 to 21.
double contrast(Color a, Color b) {
  final first = a.computeLuminance();
  final second = b.computeLuminance();
  return (max(first, second) + .05) / (min(first, second) + .05);
}

void main() {
  group('themes list', () {
    test('has 1 default, 6 images and 6 gradients with different ids', () {
      final images = kNoteThemes.where((theme) => theme.imagePath != null);
      final gradients = kNoteThemes.where((theme) => theme.bottomColor != null);

      expect(kNoteThemes, hasLength(13));
      expect(kNoteThemes.first.id, kDefaultThemeId);
      expect(images, hasLength(6));
      expect(gradients, hasLength(6));
      expect(kNoteThemes.map((theme) => theme.id).toSet(), hasLength(13));
    });

    test('every theme image exists', () {
      for (final theme in kNoteThemes) {
        if (theme.imagePath == null) continue;
        expect(File(theme.imagePath!).existsSync(), isTrue, reason: theme.id);
      }
    });

    test('getNoteTheme finds a theme, or returns the default one', () {
      expect(getNoteTheme('flowers').name, 'Sakura');
      expect(getNoteTheme('unknown').id, kDefaultThemeId);
    });

    test('normal and faded text are readable on every theme color', () {
      for (final theme in kNoteThemes) {
        final bottomColor = theme.bottomColor ?? theme.color;
        for (final color in [theme.color, bottomColor]) {
          final background = Color.alphaBlend(
            Colors.black.withValues(alpha: theme.overlayOpacity),
            color,
          );
          final fadedText = Color.alphaBlend(theme.fadedTextColor, background);

          expect(
            contrast(theme.textColor, background),
            greaterThanOrEqualTo(4.5),
            reason: theme.id,
          );
          expect(
            contrast(fadedText, background),
            greaterThanOrEqualTo(4.5),
            reason: '${theme.id} faded',
          );
        }
      }
    });
  });

  group('themeId in Hive', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('note_theme_test');
      Hive.init(tempDir.path);
    });

    tearDown(() async {
      await Hive.close();
      await tempDir.delete(recursive: true);
    });

    test('an old note without themeId opens with the default theme', () async {
      Hive.registerAdapter(OldNoteAdapter(), override: true);
      var box = await Hive.openBox<NoteModel>('notes');
      await box.add(
        NoteModel(title: 'Old', subTitle: 'text', date: '01-01-2026'),
      );
      await box.close();

      Hive.registerAdapter(NoteModelAdapter(), override: true);
      box = await Hive.openBox<NoteModel>('notes');
      final note = box.getAt(0)!;

      expect(note.title, 'Old');
      expect(note.subTitle, 'text');
      expect(note.date, '01-01-2026');
      expect(note.themeId, kDefaultThemeId);
    });

    test('themeId is still there after closing and opening the box', () async {
      Hive.registerAdapter(NoteModelAdapter(), override: true);
      var box = await Hive.openBox<NoteModel>('notes');
      await box.add(
        NoteModel(
          title: 'New',
          subTitle: '',
          date: '18-12-2026',
          themeId: 'night',
        ),
      );
      await box.close();

      box = await Hive.openBox<NoteModel>('notes');
      expect(box.getAt(0)!.themeId, 'night');
    });
  });
}
