import 'package:bloc/bloc.dart';
import 'package:hive/hive.dart';
import 'package:meta/meta.dart';
import 'package:notes_app/constants.dart';
import 'package:notes_app/helpers/normalize_search_text.dart';
import 'package:notes_app/models/note_model.dart';


part 'notes_state.dart';

class NotesCubit extends Cubit<NotesState> {
  NotesCubit() : super(NotesInitial());

  // All the notes, exactly as they are saved in Hive.
  List<NoteModel>? notes;
  String searchText = '';

  void fetchAllNotes() {
    var notesBox = Hive.box<NoteModel>(kNotesBox);

    notes = notesBox.values.toList();
    emit(NotesSuccess());
  }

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
