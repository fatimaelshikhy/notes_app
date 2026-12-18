import 'package:hive/hive.dart';
import 'package:notes_app/models/note_theme.dart';

part 'note_model.g.dart';

@HiveType(typeId: 0)
class NoteModel extends HiveObject {
  @HiveField(0)
  String title;
  // The content of the note.
  @HiveField(1)
  String subTitle;
  @HiveField(2)
  final String date;
  // Index 3 was used by an earlier version of this model. Do not use it again.
  @HiveField(4, defaultValue: kDefaultThemeId)
  String themeId;

  NoteModel({
    required this.title,
    required this.subTitle,
    required this.date,
    this.themeId = kDefaultThemeId,
  });
}
