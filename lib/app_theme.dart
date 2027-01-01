import 'package:material_color_utilities/material_color_utilities.dart';
import 'package:material_ui/material_ui.dart';

/// The color of the icon, which all others are based on.
const seedColor = Color(0xFF6A5CE0);
const _surfaceChroma = 20.0;

/// Creates a Material theme with surfaces in shades of the app's color.
ThemeData createAppTheme(Brightness brightness) {
  final colors = ColorScheme.fromSeed(
    seedColor: seedColor,
    brightness: brightness,
  );

  return ThemeData(
    colorScheme: colors.copyWith(
      surface: _tint(colors.surface),
      surfaceDim: _tint(colors.surfaceDim),
      surfaceBright: _tint(colors.surfaceBright),
      surfaceContainerLowest: _tint(colors.surfaceContainerLowest),
      surfaceContainerLow: _tint(colors.surfaceContainerLow),
      surfaceContainer: _tint(colors.surfaceContainer),
      surfaceContainerHigh: _tint(colors.surfaceContainerHigh),
      surfaceContainerHighest: _tint(colors.surfaceContainerHighest),
      outline: _tint(colors.outline),
      outlineVariant: _tint(colors.outlineVariant),
    ),
  );
}

/// Gives a color the hue of the app, but doesn't make it lighter or darker, so
/// that text on it stays as readable.
Color _tint(Color color) {
  final hue = Hct.fromInt(seedColor.toARGB32()).hue;
  final tone = Hct.fromInt(color.toARGB32()).tone;
  return Color(Hct.from(hue, _surfaceChroma, tone).toInt());
}
