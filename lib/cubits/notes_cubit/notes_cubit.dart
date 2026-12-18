import 'package:bloc/bloc.dart';
import 'package:hive/hive.dart';
import 'package:intl/intl.dart';
import 'package:meta/meta.dart';
import 'package:notes_app/constants.dart';
import 'package:notes_app/helpers/normalize_search_text.dart';
import 'package:notes_app/models/note_model.dart';

part 'notes_state.dart';

class NotesCubit extends Cubit<NotesState> {
  NotesCubit() : super(NotesInitial());

  // All the notes, newest first.
  List<NoteModel>? notes;
  String searchText = '';

  void fetchAllNotes() {
    final notesBox = Hive.box<NoteModel>(kNotesBox);

    // Hive keeps the order of adding, so the newest note is the last one.
    notes = notesBox.values.toList().reversed.toList();
    emit(NotesSuccess());
  }

  // The next three methods return true if Hive saved the change.

  Future<bool> addNote({
    required String title,
    required String subTitle,
    required String themeId,
  }) async {
    try {
      final notesBox = Hive.box<NoteModel>(kNotesBox);
      await notesBox.add(
        NoteModel(
          title: title,
          subTitle: subTitle,
          date: todayDate(),
          themeId: themeId,
        ),
      );
      fetchAllNotes();
      return true;
    } catch (error, stackTrace) {
      addError(error, stackTrace);
      return false;
    }
  }

  Future<bool> updateNote(
    NoteModel note, {
    required String title,
    required String subTitle,
    required String themeId,
  }) async {
    final oldTitle = note.title;
    final oldSubTitle = note.subTitle;
    final oldThemeId = note.themeId;
    note.title = title;
    note.subTitle = subTitle;
    note.themeId = themeId;
    try {
      await note.save();
      fetchAllNotes();
      return true;
    } catch (error, stackTrace) {
      addError(error, stackTrace);
      // Not saved, so the note goes back to the values that are in Hive.
      note.title = oldTitle;
      note.subTitle = oldSubTitle;
      note.themeId = oldThemeId;
      return false;
    }
  }

  Future<bool> deleteNote(NoteModel note) async {
    try {
      await note.delete();
      fetchAllNotes();
      return true;
    } catch (error, stackTrace) {
      addError(error, stackTrace);
      return false;
    }
  }

  String todayDate() => DateFormat('dd-MM-yyyy').format(DateTime.now());

  void searchNotes(String text) {
    searchText = text;
    emit(NotesSuccess());
  }

  // Only the notes that match searchText. Calculated again on every read.
  List<NoteModel> get filteredNotes {
    final allNotes = notes ?? [];
    final query = normalizeSearchText(searchText);
    if (query.isEmpty) return allNotes;

    return allNotes.where((note) {
      return normalizeSearchText(note.title).contains(query) ||
          normalizeSearchText(note.subTitle).contains(query);
    }).toList();
  }
}
