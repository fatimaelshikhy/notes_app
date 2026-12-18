import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive_flutter/adapters.dart';
import 'package:notes_app/constants.dart';
import 'package:notes_app/cubits/notes_cubit/notes_cubit.dart';
import 'package:notes_app/cubits/tasks_cubit/tasks_cubit.dart';
import 'package:notes_app/models/note_model.dart';
import 'package:notes_app/models/sub_task_model.dart';
import 'package:notes_app/models/task_model.dart';
import 'package:notes_app/services/notification_service.dart';
import 'package:notes_app/simple_bloc_observer.dart';
import 'package:notes_app/views/home_view.dart';

void main() async {
  await Hive.initFlutter();

  Bloc.observer = SimpleBlocObserver();
  Hive.registerAdapter(NoteModelAdapter());
  Hive.registerAdapter(TaskModelAdapter());
  Hive.registerAdapter(SubTaskModelAdapter());
  await Hive.openBox<NoteModel>(kNotesBox);
  await Hive.openBox<TaskModel>(kTasksBox);

  final notificationService = NotificationService();
  await notificationService.init();

  runApp(NotesApp(notificationService: notificationService));
}

class NotesApp extends StatelessWidget {
  const NotesApp({super.key, required this.notificationService});

  final NotificationService notificationService;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (context) => NotesCubit()),
        BlocProvider(
          create: (context) =>
              TasksCubit(notificationService)..rescheduleReminders(),
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const HomeView(),
      ),
    );
  }

  ThemeData buildTheme() {
    return ThemeData(
      fontFamily: 'Poppins',
      // The default dark colors of Flutter are slightly purple.
      colorScheme: const ColorScheme.dark(
        primary: kPrimaryColor,
        secondary: kPrimaryColor,
        surface: kBackgroundColor,
        surfaceContainerHigh: kSurfaceColor,
        onSurface: Color(0xffE6E6E6),
        onSurfaceVariant: Color(0xffC8C8C8),
        // The default red is too dark to read on the task cards.
        error: Color(0xffFF8A80),
      ),
    );
  }
}
