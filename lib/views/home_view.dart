import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:notes_app/constants.dart';
import 'package:notes_app/cubits/tasks_cubit/tasks_cubit.dart';
import 'package:notes_app/views/note_editor_view.dart';
import 'package:notes_app/views/widgets/notes_view_body.dart';
import 'package:notes_app/views/widgets/task_sheet.dart';
import 'package:notes_app/views/widgets/tasks_view_body.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  // 0 is Notes, 1 is Tasks.
  int currentIndex = 0;

  void changeScreen(int index) {
    // The keyboard must not stay open for a field on the hidden screen.
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => currentIndex = index);
  }

  void openNoteEditor() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const NoteEditorView()),
    );
  }

  /// The sheet closes after saving, so the message is not hidden behind it.
  void showReminderProblem(BuildContext context, TasksState state) {
    if (state is! TasksReminderProblem) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(state.message)));
  }

  @override
  Widget build(BuildContext context) {
    // Light status bar icons again, after a theme that uses dark ones.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light
          .copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        floatingActionButton: FloatingActionButton(
          backgroundColor: kPrimaryColor,
          foregroundColor: Colors.black,
          onPressed:
              currentIndex == 0 ? openNoteEditor : () => showTaskSheet(context),
          child: const Icon(Icons.add),
        ),
        body: BlocListener<TasksCubit, TasksState>(
          listener: showReminderProblem,
          // Builds both screens and shows one, so the hidden one keeps its
          // state.
          child: IndexedStack(
            index: currentIndex,
            children: const [
              NotesViewBody(),
              TasksViewBody(),
            ],
          ),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: currentIndex,
          onDestinationSelected: changeScreen,
          backgroundColor: kSurfaceColor,
          indicatorColor: kPrimaryColor,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.description_outlined),
              selectedIcon: Icon(Icons.description, color: Colors.black),
              label: 'Notes',
            ),
            NavigationDestination(
              icon: Icon(Icons.check_box_outlined),
              selectedIcon: Icon(Icons.check_box, color: Colors.black),
              label: 'Tasks',
            ),
          ],
        ),
      ),
    );
  }
}
