import 'package:flutter/material.dart';

const kDefaultThemeId = 'default';

const _darkText = Color(0xff1F1B18);

/// How a note looks: its background and its text color.
/// Notes save only the [id], and [getNoteTheme] finds the rest.
class NoteTheme {
  const NoteTheme({
    required this.id,
    required this.name,
    required this.color,
    this.bottomColor,
    this.imagePath,
    this.textColor = Colors.white,
    this.overlayOpacity = 0,
    this.fadedOpacity = .7,
  });

  final String id;
  final String name;

  /// The background color. For images, it is shown if the image is missing.
  final Color color;

  /// Only for gradients, which go from [color] down to this color.
  final Color? bottomColor;

  /// Only for image themes.
  final String? imagePath;

  final Color textColor;

  /// A black layer over the image that keeps the text readable.
  final double overlayOpacity;

  /// The opacity of hints, dates and other faded text.
  final double fadedOpacity;

  Color get fadedTextColor => textColor.withValues(alpha: fadedOpacity);
}

const List<NoteTheme> kNoteThemes = [
  NoteTheme(
    id: kDefaultThemeId,
    name: 'Default',
    color: Color(0xff2A2A2E),
  ),

  // Images
  NoteTheme(
    id: 'sky',
    name: 'Sky',
    color: Color(0xffB1DEF5),
    imagePath: 'assets/themes/sky.jpg',
    textColor: _darkText,
  ),
  NoteTheme(
    id: 'night',
    name: 'Night',
    color: Color(0xff1F2354),
    imagePath: 'assets/themes/night.jpg',
    overlayOpacity: .2,
    fadedOpacity: .9,
  ),
  NoteTheme(
    id: 'flowers',
    name: 'Sakura',
    color: Color(0xffFBECEA),
    imagePath: 'assets/themes/flowers.jpg',
    textColor: _darkText,
  ),
  NoteTheme(
    id: 'sea',
    name: 'Sea',
    color: Color(0xff125064),
    imagePath: 'assets/themes/sea.jpg',
    overlayOpacity: .1,
    fadedOpacity: .85,
  ),
  NoteTheme(
    id: 'forest',
    name: 'Forest',
    color: Color(0xff25483E),
    imagePath: 'assets/themes/forest.jpg',
    fadedOpacity: .85,
  ),
  NoteTheme(
    id: 'old_paper',
    name: 'Old paper',
    color: Color(0xffE3D0AC),
    imagePath: 'assets/themes/old_paper.jpg',
    textColor: _darkText,
    fadedOpacity: .85,
  ),

  // Gradients
  NoteTheme(
    id: 'rose',
    name: 'Rose',
    color: Color(0xff5E3D49),
    bottomColor: Color(0xff472D37),
  ),
  NoteTheme(
    id: 'clay',
    name: 'Clay',
    color: Color(0xff604737),
    bottomColor: Color(0xff49352A),
  ),
  NoteTheme(
    id: 'olive',
    name: 'Olive',
    color: Color(0xff4C5540),
    bottomColor: Color(0xff394030),
  ),
  NoteTheme(
    id: 'teal',
    name: 'Teal',
    color: Color(0xff31544F),
    bottomColor: Color(0xff243F3C),
  ),
  NoteTheme(
    id: 'slate',
    name: 'Slate',
    color: Color(0xff364B64),
    bottomColor: Color(0xff28394D),
  ),
  NoteTheme(
    id: 'lavender',
    name: 'Lavender',
    color: Color(0xff4E4468),
    bottomColor: Color(0xff3A324F),
  ),
];

/// Returns the default theme if [id] is unknown.
NoteTheme getNoteTheme(String id) {
  return kNoteThemes.firstWhere(
    (theme) => theme.id == id,
    orElse: () => kNoteThemes.first,
  );
}
