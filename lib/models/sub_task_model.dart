import 'package:hive/hive.dart';

part 'sub_task_model.g.dart';

/// Saved inside its TaskModel, so it is not a HiveObject with its own key.
@HiveType(typeId: 2)
class SubTaskModel {
  @HiveField(0)
  String title;
  @HiveField(1)
  bool isDone;

  SubTaskModel({required this.title, this.isDone = false});
}
