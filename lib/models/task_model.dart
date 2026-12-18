import 'package:hive/hive.dart';
import 'package:notes_app/models/sub_task_model.dart';

part 'task_model.g.dart';

@HiveType(typeId: 1)
class TaskModel extends HiveObject {
  @HiveField(0)
  String title;
  @HiveField(1)
  bool isDone;
  @HiveField(2)
  List<SubTaskModel> subTasks;
  // null means no reminder. Tasks saved before this field also get null.
  @HiveField(3)
  DateTime? reminder;

  TaskModel({
    required this.title,
    this.isDone = false,
    required this.subTasks,
    this.reminder,
  });
}
