import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:notes_app/constants.dart';
import 'package:notes_app/cubits/notes_cubit/notes_cubit.dart';
import 'package:notes_app/models/note_model.dart';

void main() {
  setUpAll(() => Hive.registerAdapter(NoteModelAdapter()));

  tearDown(() => Hive.close());

  test('a note keeps its old values when Hive cannot save', () async {
    final box = await Hive.openBox<NoteModel>(kNotesBox, bytes: Uint8List(0));
    final cubit = NotesCubit();
    await cubit.addNote(title: 'Gym', subTitle: 'Monday', themeId: 'sea');
    final note = cubit.notes!.single;

    // A closed box refuses every change.
    await box.close();
    final isSaved = await cubit.updateNote(
      note,
      title: 'Pool',
      subTitle: 'Friday',
      themeId: 'sky',
    );

    expect(isSaved, isFalse);
    expect(note.title, 'Gym');
    expect(note.subTitle, 'Monday');
    expect(note.themeId, 'sea');
    await cubit.close();
  });
}
