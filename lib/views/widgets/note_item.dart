import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:notes_app/constants.dart';
import 'package:notes_app/cubits/notes_cubit/notes_cubit.dart';
import 'package:notes_app/models/note_model.dart';
import 'package:notes_app/views/note_editor_view.dart';
import 'package:notes_app/views/widgets/confirm_dialog.dart';

class NoteItem extends StatelessWidget {
  const NoteItem({super.key, required this.note});

  final NoteModel note;

  Future<void> deleteNote(BuildContext context) async {
    final notesCubit = BlocProvider.of<NotesCubit>(context);
    final messenger = ScaffoldMessenger.of(context);
    final isConfirmed = await showConfirmDialog(
      context,
      title: 'Delete note?',
      message: 'This note will be deleted forever.',
      confirmText: 'Delete',
    );
    if (!isConfirmed) return;

    final isDeleted = await notesCubit.deleteNote(note);
    if (!isDeleted) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not delete the note')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) {
            return NoteEditorView(
              note: note,
            );
          }),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: kNoteColor,
          borderRadius: BorderRadius.circular(16),
        ),
        padding: const EdgeInsets.only(left: 16, top: 24, bottom: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            ListTile(
              title: Text(
                note.title,
                style: const TextStyle(
                  fontSize: 26,
                  color: Colors.black,
                ),
              ),
              subtitle: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  note.subTitle,
                  style: TextStyle(
                    fontSize: 18,
                    color: Colors.black.withValues(alpha: .4),
                  ),
                ),
              ),
              trailing: IconButton(
                onPressed: () => deleteNote(context),
                icon: const Icon(
                  Icons.delete,
                  color: Colors.black,
                  size: 30,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                note.date,
                style: TextStyle(
                  color: Colors.black.withValues(alpha: .4),
                ),
              ),
            )
          ],
        ),
      ),
    );
  }
}
