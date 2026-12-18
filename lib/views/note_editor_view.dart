import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:notes_app/cubits/notes_cubit/notes_cubit.dart';
import 'package:notes_app/helpers/text_direction.dart';
import 'package:notes_app/models/note_model.dart';
import 'package:notes_app/models/note_theme.dart';
import 'package:notes_app/views/widgets/confirm_dialog.dart';
import 'package:notes_app/views/widgets/note_theme_background.dart';
import 'package:notes_app/views/widgets/theme_picker.dart';

class NoteEditorView extends StatefulWidget {
  const NoteEditorView({super.key, this.note});

  /// The note to edit, or null to add a new note.
  final NoteModel? note;

  @override
  State<NoteEditorView> createState() => _NoteEditorViewState();
}

class _NoteEditorViewState extends State<NoteEditorView> {
  late final TextEditingController titleController;
  late final TextEditingController contentController;
  final FocusNode contentFocusNode = FocusNode();

  late final String date;
  late NoteTheme theme;
  bool isPickerOpen = false;
  bool isSaving = false;

  bool get isEditing => widget.note != null;

  bool get isEmpty =>
      titleController.text.trim().isEmpty &&
      contentController.text.trim().isEmpty;

  bool get hasChanges {
    final note = widget.note;
    // An empty new note has nothing to lose, even if its theme changed.
    if (note == null) return !isEmpty;

    return titleController.text != note.title ||
        contentController.text != note.subTitle ||
        theme.id != getNoteTheme(note.themeId).id;
  }

  @override
  void initState() {
    super.initState();
    final note = widget.note;
    titleController = TextEditingController(text: note?.title);
    contentController = TextEditingController(text: note?.subTitle);
    theme = getNoteTheme(note?.themeId ?? kDefaultThemeId);
    date = note?.date ?? BlocProvider.of<NotesCubit>(context).todayDate();
  }

  @override
  void dispose() {
    titleController.dispose();
    contentController.dispose();
    contentFocusNode.dispose();
    super.dispose();
  }

  Future<void> saveNote() async {
    if (isSaving) return;
    if (isEmpty) {
      isEditing ? showMessage('Note is empty') : Navigator.pop(context);
      return;
    }

    isSaving = true;
    final notesCubit = BlocProvider.of<NotesCubit>(context);
    final note = widget.note;
    final bool isSaved;
    if (note == null) {
      isSaved = await notesCubit.addNote(
        title: titleController.text,
        subTitle: contentController.text,
        themeId: theme.id,
      );
    } else {
      isSaved = await notesCubit.updateNote(
        note,
        title: titleController.text,
        subTitle: contentController.text,
        themeId: theme.id,
      );
    }
    isSaving = false;

    if (!mounted) return;
    isSaved ? Navigator.pop(context) : showMessage('Could not save the note');
  }

  Future<void> deleteNote() async {
    final notesCubit = BlocProvider.of<NotesCubit>(context);
    final isConfirmed = await showConfirmDialog(
      context,
      title: 'Delete note?',
      message: 'This note will be deleted forever.',
      confirmText: 'Delete',
    );
    if (!isConfirmed) return;

    final isDeleted = await notesCubit.deleteNote(widget.note!);
    if (!mounted) return;
    isDeleted
        ? Navigator.pop(context)
        : showMessage('Could not delete the note');
  }

  Future<void> confirmExit() async {
    final isConfirmed = await showConfirmDialog(
      context,
      title: 'Discard changes?',
      message: 'Your changes are not saved.',
      confirmText: 'Discard',
    );
    if (isConfirmed && mounted) Navigator.pop(context);
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void togglePicker() {
    // Close the keyboard first, so the strip has enough space.
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => isPickerOpen = !isPickerOpen);
  }

  void closePicker() {
    if (isPickerOpen) setState(() => isPickerOpen = false);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !hasChanges,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) confirmExit();
      },
      // The background is outside the Scaffold, so the keyboard does not
      // resize it.
      child: Stack(
        children: [
          Positioned.fill(child: NoteThemeBackground(theme: theme)),
          Scaffold(
            backgroundColor: Colors.transparent,
            resizeToAvoidBottomInset: !isPickerOpen,
            appBar: buildAppBar(),
            body: Column(
              children: [
                Expanded(
                  // kPrimaryColor is too faint on the light themes.
                  child: TextSelectionTheme(
                    data: TextSelectionThemeData(
                      selectionColor: theme.textColor.withValues(alpha: .25),
                      selectionHandleColor: theme.textColor,
                    ),
                    child: buildWritingArea(),
                  ),
                ),
                if (isPickerOpen)
                  ThemePicker(
                    selectedTheme: theme,
                    onSelected: (newTheme) {
                      setState(() => theme = newTheme);
                    },
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  AppBar buildAppBar() {
    final isLightText = theme.textColor.computeLuminance() > .5;
    // The system bar at the bottom continues the strip, or the background.
    final bottomBarColor = isPickerOpen
        ? getPickerColor(theme)
        : Color.alphaBlend(
            Colors.black.withValues(alpha: theme.overlayOpacity),
            theme.bottomColor ?? theme.color,
          );

    return AppBar(
      backgroundColor: Colors.transparent,
      foregroundColor: theme.textColor,
      scrolledUnderElevation: 0,
      systemOverlayStyle: (isLightText
              ? SystemUiOverlayStyle.light
              : SystemUiOverlayStyle.dark)
          .copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: bottomBarColor,
        systemNavigationBarIconBrightness:
            isLightText || isPickerOpen ? Brightness.light : Brightness.dark,
      ),
      actions: [
        IconButton(
          onPressed: togglePicker,
          tooltip: 'Change theme',
          icon: const Icon(Icons.palette_outlined),
        ),
        if (isEditing)
          IconButton(
            onPressed: deleteNote,
            tooltip: 'Delete note',
            icon: const Icon(Icons.delete_outline),
          ),
        IconButton(
          onPressed: saveNote,
          tooltip: 'Save note',
          icon: const Icon(Icons.check),
        ),
      ],
    );
  }

  Widget buildWritingArea() {
    final length = contentController.text.characters.length;

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                buildTitleField(),
                const SizedBox(height: 8),
                Text(
                  '$date | $length characters',
                  style: TextStyle(fontSize: 13, color: theme.fadedTextColor),
                ),
              ],
            ),
          ),
        ),
        // Fills the rest of the screen, and grows when the text is longer.
        SliverFillRemaining(
          hasScrollBody: false,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              closePicker();
              contentFocusNode.requestFocus();
            },
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: Align(
                alignment: Alignment.topCenter,
                child: buildContentField(),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget buildTitleField() {
    return TextField(
      controller: titleController,
      onChanged: (text) => setState(() {}),
      onTap: closePicker,
      onEditingComplete: contentFocusNode.requestFocus,
      textInputAction: TextInputAction.next,
      keyboardType: TextInputType.text,
      maxLines: null,
      textDirection: getTextDirection(titleController.text),
      cursorColor: theme.textColor,
      style: TextStyle(fontSize: 28, color: theme.textColor),
      decoration: buildDecoration('Title'),
    );
  }

  Widget buildContentField() {
    return TextField(
      controller: contentController,
      focusNode: contentFocusNode,
      onChanged: (text) => setState(() {}),
      onTap: closePicker,
      maxLines: null,
      textDirection: getTextDirection(contentController.text),
      cursorColor: theme.textColor,
      style: TextStyle(fontSize: 18, height: 1.5, color: theme.textColor),
      decoration: buildDecoration('Start typing'),
    );
  }

  InputDecoration buildDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: theme.fadedTextColor),
      border: InputBorder.none,
      isCollapsed: true,
    );
  }
}
