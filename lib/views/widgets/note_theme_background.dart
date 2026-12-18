import 'package:flutter/material.dart';
import 'package:notes_app/models/note_theme.dart';

/// The real width of the images in assets/themes/.
const _imageWidth = 1080;

/// Fills its parent with the background of [theme].
class NoteThemeBackground extends StatelessWidget {
  const NoteThemeBackground({
    super.key,
    required this.theme,
    this.imageAlignment = Alignment.center,
  });

  final NoteTheme theme;

  /// Which part of the image stays visible when it does not fit.
  final Alignment imageAlignment;

  @override
  Widget build(BuildContext context) {
    final imagePath = theme.imagePath;

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          // The same color twice looks like one solid color.
          colors: [theme.color, theme.bottomColor ?? theme.color],
        ),
      ),
      child: imagePath == null
          ? const SizedBox.expand()
          : Stack(
              fit: StackFit.expand,
              children: [
                buildImage(imagePath),
                ColoredBox(
                  color: Colors.black.withValues(alpha: theme.overlayOpacity),
                ),
              ],
            ),
    );
  }

  Widget buildImage(String imagePath) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Small cards load a small image, which uses less memory.
        final width =
            constraints.maxWidth * MediaQuery.devicePixelRatioOf(context);

        return Image.asset(
          imagePath,
          fit: BoxFit.cover,
          alignment: imageAlignment,
          cacheWidth: width.round().clamp(1, _imageWidth),
          // Keeps the old image until the new one is ready.
          gaplessPlayback: true,
          excludeFromSemantics: true,
          errorBuilder: (context, error, stackTrace) {
            return const SizedBox.shrink();
          },
        );
      },
    );
  }
}
