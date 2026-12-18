import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:notes_app/cubits/notes_cubit/notes_cubit.dart';
import 'package:notes_app/models/note_model.dart';
import 'package:notes_app/views/widgets/note_item.dart';

/// A sliver, so it can only be used inside a CustomScrollView.
class NotesGridView extends StatelessWidget {
  const NotesGridView({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<NotesCubit, NotesState>(
      builder: (context, state) {
        final notesCubit = BlocProvider.of<NotesCubit>(context);
        final List<NoteModel> allNotes = notesCubit.notes ?? [];
        final List<NoteModel> notes = notesCubit.filteredNotes;

        if (allNotes.isEmpty) return buildMessage('No notes yet');
        if (notes.isEmpty) return buildMessage('No notes found');

        return SliverPadding(
          // The bottom space keeps the + button away from the last card.
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 96),
          sliver: SliverGrid.builder(
            itemCount: notes.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              // Cards get taller if the phone uses a larger font size.
              mainAxisExtent: MediaQuery.textScalerOf(context).scale(156),
            ),
            itemBuilder: (context, index) {
              final note = notes[index];
              return NoteItem(key: ValueKey(note.key), note: note);
            },
          ),
        );
      },
    );
  }

  Widget buildMessage(String message) {
    return SliverFillRemaining(
      hasScrollBody: false,
      child: Center(child: Text(message)),
    );
  }
}
