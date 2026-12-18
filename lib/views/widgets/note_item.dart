import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:notes_app/cubits/notes_cubit/notes_cubit.dart';
import 'package:notes_app/helpers/text_direction.dart';
import 'package:notes_app/models/note_model.dart';
import 'package:notes_app/models/note_theme.dart';
import 'package:notes_app/views/note_editor_view.dart';
import 'package:notes_app/views/widgets/confirm_dialog.dart';
import 'package:notes_app/views/widgets/note_theme_background.dart';

class NoteItem extends StatelessWidget {
  const NoteItem({super.key, required this.note});

  final NoteModel note;

  void openNote(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => NoteEditorView(note: note)),
    );
  }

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
    final theme = getNoteTheme(note.themeId);

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Stack(
        fit: StackFit.expand,
        children: [
          NoteThemeBackground(
            theme: theme,
            // The trees, waves and clouds are at the bottom of the images.
            imageAlignment: Alignment.bottomCenter,
          ),
          Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: () => openNote(context),
              onLongPress: () => deleteNote(context),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: buildTexts(theme),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildTexts(NoteTheme theme) {
    final title = note.title.trim();
    final content = note.subTitle.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title.isNotEmpty) ...[
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textDirection: getTextDirection(title),
            style: TextStyle(fontSize: 18, color: theme.textColor),
          ),
          const SizedBox(height: 4),
        ],
        Expanded(
          child: Text(
            content.isEmpty ? 'No text' : content,
            maxLines: title.isEmpty ? 3 : 2,
            overflow: TextOverflow.ellipsis,
            textDirection: getTextDirection(content),
            style: TextStyle(fontSize: 14, color: theme.fadedTextColor),
          ),
        ),
        Text(
          note.date,
          maxLines: 1,
          style: TextStyle(fontSize: 12, color: theme.fadedTextColor),
        ),
      ],
    );
  }
}
