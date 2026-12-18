import 'package:flutter/material.dart';
import 'package:notes_app/constants.dart';

/// The colors and the font of the whole app.
ThemeData buildAppTheme() {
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
