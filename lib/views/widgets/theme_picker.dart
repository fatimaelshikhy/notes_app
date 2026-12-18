import 'package:flutter/material.dart';
import 'package:notes_app/constants.dart';
import 'package:notes_app/models/note_theme.dart';
import 'package:notes_app/views/widgets/note_theme_background.dart';

/// A darker shade of [theme], for the background of the strip.
Color getPickerColor(NoteTheme theme) {
  return Color.lerp(theme.color, Colors.black, .55)!;
}

class ThemePicker extends StatelessWidget {
  const ThemePicker({
    super.key,
    required this.selectedTheme,
    required this.onSelected,
  });

  final NoteTheme selectedTheme;
  final void Function(NoteTheme) onSelected;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: getPickerColor(selectedTheme),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 152,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(16),
            itemCount: kNoteThemes.length,
            separatorBuilder: (context, index) => const SizedBox(width: 8),
            itemBuilder: (context, index) => buildCard(kNoteThemes[index]),
          ),
        ),
      ),
    );
  }

  Widget buildCard(NoteTheme theme) {
    final isSelected = theme.id == selectedTheme.id;

    return Semantics(
      label: theme.name,
      button: true,
      selected: isSelected,
      child: GestureDetector(
        key: ValueKey(theme.id),
        onTap: () => onSelected(theme),
        child: Container(
          width: 84,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isSelected ? kPrimaryColor : Colors.transparent,
              width: 3,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: NoteThemeBackground(theme: theme),
          ),
        ),
      ),
    );
  }
}
