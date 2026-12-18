import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart' as intl;
import 'package:notes_app/constants.dart';
import 'package:notes_app/cubits/notes_cubit/notes_cubit.dart';

class NotesSearchField extends StatefulWidget {
  const NotesSearchField({super.key});

  @override
  State<NotesSearchField> createState() => _NotesSearchFieldState();
}

class _NotesSearchFieldState extends State<NotesSearchField> {
  final TextEditingController controller = TextEditingController();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void clearSearch() {
    // clear() does not call onChanged, so we tell the cubit ourselves.
    controller.clear();
    BlocProvider.of<NotesCubit>(context).searchNotes('');
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<NotesCubit, NotesState>(
      builder: (context, state) {
        final notesCubit = BlocProvider.of<NotesCubit>(context);
        final searchText = notesCubit.searchText;

        return TextField(
          controller: controller,
          onChanged: notesCubit.searchNotes,
          onTapOutside: (event) => FocusScope.of(context).unfocus(),
          textInputAction: TextInputAction.search,
          // Arabic text is written from right to left.
          textDirection: intl.Bidi.detectRtlDirectionality(searchText)
              ? TextDirection.rtl
              : TextDirection.ltr,
          cursorColor: kPrimaryColor,
          decoration: InputDecoration(
            hintText: 'Search notes',
            filled: true,
            fillColor: Colors.white.withValues(alpha: .05),
            prefixIcon: const Icon(Icons.search),
            suffixIcon: searchText.isEmpty
                ? null
                : IconButton(
                    onPressed: clearSearch,
                    tooltip: 'Clear search',
                    icon: const Icon(Icons.close),
                  ),
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
            border: buildBorder(),
            enabledBorder: buildBorder(),
            focusedBorder: buildBorder(kPrimaryColor),
          ),
        );
      },
    );
  }

  OutlineInputBorder buildBorder([Color? color]) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(24),
      borderSide:
          color == null ? BorderSide.none : BorderSide(color: color),
    );
  }
}
